import 'package:flutter/material.dart';
import 'package:flutter_webrtc/flutter_webrtc.dart';
import 'package:get/get.dart';
import '../../controllers/call_controller.dart';
import '../../core/app_colors.dart';
import 'dart:ui';

class CallView extends StatelessWidget {
  final int userId;
  final String userName;
  final bool isOutgoing;
  final String callType;

  const CallView({
    super.key,
    required this.userId,
    required this.userName,
    required this.isOutgoing,
    required this.callType,
  });

  @override
  Widget build(BuildContext context) {
    final CallController controller = Get.find<CallController>();
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Background (Remote Video or Placeholder)
          Obx(() {
            // Ensure we always access an observable to avoid "improper use of GetX" error
            final isVideoOff = controller.isVideoOff.value;
            if (callType == 'video' && !isVideoOff) {
              return RTCVideoView(
                controller.remoteRenderer,
                objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
              );
            }
            return _buildAudioPlaceholder(userName);
          }),

          // Local Video (Small Overlay)
          if (callType == 'video')
            Positioned(
              right: 16,
              top: 48,
              width: 120,
              height: 180,
              child: Obx(() => ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: controller.isVideoOff.value
                    ? Container(color: Colors.grey[900], child: const Icon(Icons.videocam_off, color: Colors.white24))
                    : RTCVideoView(
                        controller.localRenderer,
                        mirror: true,
                        objectFit: RTCVideoViewObjectFit.RTCVideoViewObjectFitCover,
                      ),
              )),
            ),

          // Call Info & Timer
          Positioned(
            top: 64,
            left: 24,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  userName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    shadows: [Shadow(color: Colors.black45, blurRadius: 8)],
                  ),
                ),
                const SizedBox(height: 8),
                Obx(() => Text(
                  _formatDuration(controller.callDuration.value),
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 18,
                    fontWeight: FontWeight.w500,
                  ),
                )),
              ],
            ),
          ),

          // Bottom Controls
          Positioned(
            bottom: 48,
            left: 0,
            right: 0,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Obx(() => _buildControlBtn(
                  icon: controller.isAudioMuted.value ? Icons.mic_off : Icons.mic,
                  color: controller.isAudioMuted.value ? Colors.white : Colors.white24,
                  iconColor: controller.isAudioMuted.value ? Colors.black : Colors.white,
                  onTap: controller.toggleMute,
                  label: 'Mute',
                )),
                if (callType == 'video')
                  Obx(() => _buildControlBtn(
                    icon: controller.isVideoOff.value ? Icons.videocam_off : Icons.videocam,
                    color: controller.isVideoOff.value ? Colors.white : Colors.white24,
                    iconColor: controller.isVideoOff.value ? Colors.black : Colors.white,
                    onTap: controller.toggleVideo,
                    label: 'Video',
                  )),
                if (callType == 'video')
                  Obx(() => _buildControlBtn(
                    icon: Icons.screen_share,
                    color: controller.isScreenSharing.value ? AppColors.primary : Colors.white24,
                    iconColor: Colors.white,
                    onTap: controller.toggleScreenSharing,
                    label: 'Screen',
                  )),
                _buildControlBtn(
                  icon: Icons.call_end,
                  color: Colors.red,
                  iconColor: Colors.white,
                  onTap: () {
                    controller.endCall(userId);
                    Get.back();
                  },
                  label: 'End',
                  size: 72,
                ),
                if (callType == 'video')
                  _buildControlBtn(
                    icon: Icons.switch_camera,
                    color: Colors.white24,
                    iconColor: Colors.white,
                    onTap: controller.switchCamera,
                    label: 'Switch',
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAudioPlaceholder(String name) {
    return Container(
      color: AppColors.backgroundDark,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 160, height: 160,
              decoration: BoxDecoration(
                color: AppColors.grey800,
                shape: BoxShape.circle,
                border: Border.all(color: AppColors.primary, width: 4),
              ),
              child: const Icon(Icons.person, size: 100, color: Colors.white24),
            ),
            const SizedBox(height: 32),
            const Text(
              'Ringing...',
              style: TextStyle(color: AppColors.primary, fontSize: 18, letterSpacing: 1.2),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildControlBtn({
    required IconData icon,
    required Color color,
    required Color iconColor,
    required VoidCallback onTap,
    required String label,
    double size = 56,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipOval(
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
            child: InkWell(
              onTap: onTap,
              child: Container(
                width: size, height: size,
                decoration: BoxDecoration(
                  color: color,
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, color: iconColor, size: size * 0.5),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 12)),
      ],
    );
  }

  String _formatDuration(int seconds) {
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }
}
