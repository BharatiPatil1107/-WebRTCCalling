// ignore_for_file: avoid_print

import 'dart:async';
import 'package:flutter_webrtc/flutter_webrtc.dart' as webrtc;
import 'package:get/get.dart';
import '../services/signaling_service.dart';
import '../services/odoo_service.dart';
import '../services/permission_service.dart';

class CallController extends GetxController {
  final SignalingService _signaling = Get.find<SignalingService>();
  final OdooService _odoo = Get.find<OdooService>();
  final PermissionService _permissions = Get.find<PermissionService>();

  final webrtc.RTCVideoRenderer localRenderer = webrtc.RTCVideoRenderer();
  final webrtc.RTCVideoRenderer remoteRenderer = webrtc.RTCVideoRenderer();

  webrtc.RTCPeerConnection? _peerConnection;
  webrtc.MediaStream? _localStream;

  // Observables
  final isAudioMuted = false.obs;
  final isVideoOff = false.obs;
  final isScreenSharing = false.obs;
  final callDuration = 0.obs;
  Timer? _timer;

  final iceServers = {
    'iceServers': [
      {'urls': 'stun:stun.l.google.com:19302'},
      {'urls': 'stun:stun1.l.google.com:19302'},
    ],
  };

  @override
  void onInit() {
    super.onInit();
    _initRenderers();
  }

  Future<void> _initRenderers() async {
    await localRenderer.initialize();
    await remoteRenderer.initialize();
  }

  Future<void> startCall(
    int toUserId,
    String callerName,
    String callType,
  ) async {
    try {
      bool hasPermission = await _permissions.handlePermissions(
        callType == 'video',
      );
      if (!hasPermission) return;

      _localStream = await _getUserMedia(callType == 'video');
      localRenderer.srcObject = _localStream;

      _peerConnection = await webrtc.createPeerConnection(iceServers);
      _localStream!.getTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });

      _peerConnection!.onIceCandidate = (candidate) {
        _signaling.sendIceCandidate(toUserId, candidate.toMap());
      };

      _peerConnection!.onTrack = (event) {
        if (event.streams.isNotEmpty) {
          remoteRenderer.srcObject = event.streams[0];
        }
      };

      webrtc.RTCSessionDescription offer = await _peerConnection!.createOffer();
      await _peerConnection!.setLocalDescription(offer);

      _signaling.startCall(
        toUserId: toUserId,
        offer: offer.toMap(),
        callerName: callerName,
        fromUserId: _odoo.currentUserId!,
        callType: callType,
      );

      _startTimer();
    } catch (e) {
      print('Error starting call: $e');
    }
  }

  Future<void> acceptIncomingCall(
    int callerId,
    Map<String, dynamic> offerData,
  ) async {
    try {
      String callType = _signaling.incomingCallData['callType'];
      _localStream = await _getUserMedia(callType == 'video');
      localRenderer.srcObject = _localStream;

      _peerConnection = await webrtc.createPeerConnection(iceServers);
      _localStream!.getTracks().forEach((track) {
        _peerConnection!.addTrack(track, _localStream!);
      });

      _peerConnection!.onIceCandidate = (candidate) {
        _signaling.sendIceCandidate(callerId, candidate.toMap());
      };

      _peerConnection!.onTrack = (event) {
        if (event.streams.isNotEmpty) {
          remoteRenderer.srcObject = event.streams[0];
        }
      };

      await _peerConnection!.setRemoteDescription(
        webrtc.RTCSessionDescription(offerData['sdp'], offerData['type']),
      );

      webrtc.RTCSessionDescription answer = await _peerConnection!
          .createAnswer();
      await _peerConnection!.setLocalDescription(answer);

      _signaling.acceptCall(callerId, answer.toMap());
      _startTimer();
    } catch (e) {
      print('Error accepting call: $e');
    }
  }

  void handleIceCandidate(Map<String, dynamic> candidateData) {
    if (_peerConnection != null) {
      _peerConnection!.addCandidate(
        webrtc.RTCIceCandidate(
          candidateData['candidate'],
          candidateData['sdpMid'],
          candidateData['sdpMLineIndex'],
        ),
      );
    }
  }

  void handleAnswer(Map<String, dynamic> answerData) {
    if (_peerConnection != null) {
      _peerConnection!.setRemoteDescription(
        webrtc.RTCSessionDescription(answerData['sdp'], answerData['type']),
      );
    }
  }

  Future<webrtc.MediaStream> _getUserMedia(bool isVideo) async {
    final Map<String, dynamic> constraints = {
      'audio': true,
      'video': isVideo
          ? {
              'facingMode': 'user',
              'width': {'ideal': 1280},
              'height': {'ideal': 720},
            }
          : false,
    };
    return await webrtc.navigator.mediaDevices.getUserMedia(constraints);
  }

  void toggleMute() {
    isAudioMuted.value = !isAudioMuted.value;
    _localStream?.getAudioTracks().forEach((track) {
      track.enabled = !isAudioMuted.value;
    });
  }

  void toggleVideo() {
    isVideoOff.value = !isVideoOff.value;
    _localStream?.getVideoTracks().forEach((track) {
      track.enabled = !isVideoOff.value;
    });
  }

  Future<void> toggleScreenSharing() async {
    try {
      if (isScreenSharing.value) {
        await _localStream?.dispose();
        _localStream = await _getUserMedia(true);
        localRenderer.srcObject = _localStream;

        final videoTrack = _localStream!.getVideoTracks().first;
        final sender = (await _peerConnection!.getSenders())
            .where((s) => s.track?.kind == 'video')
            .first;
        await sender.replaceTrack(videoTrack);

        isScreenSharing.value = false;
      } else {
        final webrtc.MediaStream screenStream = await webrtc
            .navigator
            .mediaDevices
            .getDisplayMedia({'video': true, 'audio': false});

        final videoTrack = screenStream.getVideoTracks().first;
        final sender = (await _peerConnection!.getSenders())
            .where((s) => s.track?.kind == 'video')
            .first;
        await sender.replaceTrack(videoTrack);

        _localStream?.getVideoTracks().forEach((track) => track.stop());
        localRenderer.srcObject = screenStream;
        isScreenSharing.value = true;
      }
    } catch (e) {
      print('Error toggling screen share: $e');
    }
  }

  void switchCamera() {
    _localStream?.getVideoTracks().forEach((track) {
      webrtc.Helper.switchCamera(track);
    });
  }

  void endCall(int toUserId, {bool saveLog = true}) {
    _stopTimer();
    _signaling.endCall(toUserId);

    if (saveLog) {
      _odoo.saveCallLog(
        receiverId: toUserId,
        type: isVideoOff.value ? 'audio' : 'video',
        duration: callDuration.value,
        status: 'completed',
      );
    }

    _disposeResources();
  }

  void _disposeResources() {
    localRenderer.srcObject = null;
    remoteRenderer.srcObject = null;
    _localStream?.dispose();
    _peerConnection?.dispose();
    _peerConnection = null;
    isAudioMuted.value = false;
    isVideoOff.value = false;
    isScreenSharing.value = false;
    callDuration.value = 0;
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      callDuration.value++;
    });
  }

  void _stopTimer() {
    _timer?.cancel();
    _timer = null;
  }

  @override
  void onClose() {
    _disposeResources();
    localRenderer.dispose();
    remoteRenderer.dispose();
    super.onClose();
  }
}
