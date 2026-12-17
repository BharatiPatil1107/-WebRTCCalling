// ignore_for_file: avoid_print

import 'package:socket_io_client/socket_io_client.dart' as io_client;
import 'package:get/get.dart';

class SignalingService extends GetxService {
  late io_client.Socket _socket;
  final String serverUrl =
      'http://192.168.1.100:5000'; // Replace with your Node.js signaling server IP

  // Observables for state management
  final onlineUsers = <int>[].obs;
  final incomingCallData = <String, dynamic>{}.obs;
  final isIncomingCall = false.obs;

  // Event streams
  final callAccepted = Rxn<Map<String, dynamic>>();
  final callRejected = Rx<bool>(false);
  final callEnded = Rx<bool>(false);
  final iceCandidate = Rxn<Map<String, dynamic>>();

  @override
  void onInit() {
    super.onInit();
    _initSocket();
  }

  void _initSocket() {
    _socket = io_client.io(
      serverUrl,
      io_client.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .build(),
    );

    _socket.onConnect((_) => print('Connected to signaling server'));
    _socket.onDisconnect((_) => print('Disconnected from signaling server'));

    _socket.on('online_users', (data) {
      onlineUsers.assignAll(List<int>.from(data));
    });

    _socket.on('incoming_call', (data) {
      incomingCallData.value = data;
      isIncomingCall.value = true;
    });

    _socket.on('call_accepted', (data) {
      callAccepted.value = data;
    });

    _socket.on('call_rejected', (_) {
      callRejected.value = true;
      callRejected.value = false; // Reset
    });

    _socket.on('call_ended', (_) {
      callEnded.value = true;
      callEnded.value = false; // Reset
    });

    _socket.on('ice_candidate', (data) {
      iceCandidate.value = data;
    });

    _socket.connect();
  }

  void registerUser(int userId) {
    _socket.emit('register', userId);
  }

  void startCall({
    required int toUserId,
    required dynamic offer,
    required String callerName,
    required int fromUserId,
    required String callType,
  }) {
    _socket.emit('call_user', {
      'to': toUserId,
      'offer': offer,
      'from': fromUserId,
      'callerName': callerName,
      'callType': callType,
    });
  }

  void acceptCall(int toUserId, dynamic answer) {
    _socket.emit('accept_call', {'to': toUserId, 'answer': answer});
    isIncomingCall.value = false;
  }

  void rejectCall(int toUserId) {
    _socket.emit('reject_call', {'to': toUserId});
    isIncomingCall.value = false;
  }

  void endCall(int toUserId) {
    _socket.emit('end_call', {'to': toUserId});
  }

  void sendIceCandidate(int toUserId, dynamic candidate) {
    _socket.emit('ice_candidate', {'to': toUserId, 'candidate': candidate});
  }

  @override
  void onClose() {
    _socket.dispose();
    super.onClose();
  }
}
