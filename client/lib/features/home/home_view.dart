import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../../services/odoo_service.dart';
import '../../services/signaling_service.dart';
import '../../controllers/call_controller.dart';
import '../../core/app_colors.dart';
import '../call/call_view.dart';
import 'package:cached_network_image/cached_network_image.dart';

class HomeView extends StatefulWidget {
  const HomeView({super.key});

  @override
  State<HomeView> createState() => _HomeViewState();
}

class _HomeViewState extends State<HomeView> {
  final OdooService _odoo = Get.find<OdooService>();
  final SignalingService _signaling = Get.find<SignalingService>();
  final CallController _callController = Get.find<CallController>();
  
  List<UserModel> users = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchUsers();
    
    // Listen for incoming call
    ever(_signaling.isIncomingCall, (bool incoming) {
      if (incoming) {
        _showIncomingCallDialog();
      }
    });
    
    // Listen for call acceptance
    ever(_signaling.callAccepted, (Map<String, dynamic>? data) {
      if (data != null) {
        _callController.handleAnswer(data['answer']);
      }
    });
    
    // Listen for ice candidates
    ever(_signaling.iceCandidate, (Map<String, dynamic>? data) {
      if (data != null) {
        _callController.handleIceCandidate(data['candidate']);
      }
    });
    
    // Listen for rejection
    ever(_signaling.callRejected, (bool rejected) {
      if (rejected) {
        Get.back(); // Close calling screen
        Get.snackbar('Rejected', 'User rejected the call');
      }
    });
    
    // Listen for end
    ever(_signaling.callEnded, (bool ended) {
      if (ended) {
        Get.back(); // Close calling screen
        _callController.endCall(_signaling.incomingCallData['from'], saveLog: false);
      }
    });
  }

  void _fetchUsers() async {
    setState(() => isLoading = true);
    final fetched = await _odoo.getUsers();
    setState(() {
      users = fetched;
      isLoading = false;
    });
  }

  void _showIncomingCallDialog() {
    final data = _signaling.incomingCallData;
    String callerName = data['callerName'] ?? 'Unknown Caller';
    String callType = data['callType'] ?? 'audio';
    int callerId = data['from'];

    Get.bottomSheet(
      Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Get.isDarkMode ? AppColors.surfaceDark : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 40,
              backgroundColor: AppColors.primary,
              child: const Icon(Icons.person, size: 40, color: Colors.white),
            ),
            const SizedBox(height: 16),
            Text(
              callerName,
              style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Incoming ${callType == 'video' ? 'Video' : 'Audio'} Call...',
              style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500),
            ),
            const SizedBox(height: 32),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                _buildCallAction(
                  icon: Icons.close,
                  color: Colors.red,
                  onTap: () {
                    _signaling.rejectCall(callerId);
                    Get.back();
                  },
                ),
                _buildCallAction(
                  icon: callType == 'video' ? Icons.videocam : Icons.call,
                  color: Colors.green,
                  onTap: () async {
                    Get.back();
                    _callController.acceptIncomingCall(callerId, data['offer']);
                    Get.to(() => CallView(
                      userId: callerId, 
                      userName: callerName, 
                      isOutgoing: false, 
                      callType: callType,
                    ));
                  },
                ),
              ],
            ),
          ],
        ),
      ),
      isDismissible: false,
      enableDrag: false,
    );
  }

  Widget _buildCallAction({required IconData icon, required Color color, required VoidCallback onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
        width: 64, height: 64,
        decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        child: Icon(icon, color: Colors.white, size: 30),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    bool isDark = Get.isDarkMode;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Contacts', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(icon: const Icon(Icons.logout), onPressed: () => Get.offAllNamed('/login')),
        ],
      ),
      body: isLoading 
        ? const Center(child: CircularProgressIndicator())
        : RefreshIndicator(
            onRefresh: () async => _fetchUsers(),
            child: ListView.separated(
              itemCount: users.length,
              separatorBuilder: (_, __) => Divider(
                height: 1, 
                color: isDark ? AppColors.surfaceDark : AppColors.grey200,
                indent: 80,
              ),
              itemBuilder: (context, index) {
                final user = users[index];
                
                return Obx(() {
                  final bool isOnline = _signaling.onlineUsers.contains(user.id);
                  
                  return ListTile(
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    leading: Stack(
                      children: [
                        CircleAvatar(
                          radius: 28,
                          backgroundColor: AppColors.grey200,
                          backgroundImage: user.imageUrl != null 
                            ? CachedNetworkImageProvider('${_odoo.baseUrl}${user.imageUrl}')
                            : null,
                          child: user.imageUrl == null ? const Icon(Icons.person, color: Colors.grey) : null,
                        ),
                        if (isOnline)
                          Positioned(
                            right: 2, bottom: 2,
                            child: Container(
                              width: 14, height: 14,
                              decoration: BoxDecoration(
                                color: Colors.green,
                                shape: BoxShape.circle,
                                border: Border.all(color: isDark ? AppColors.backgroundDark : Colors.white, width: 2),
                              ),
                            ),
                          ),
                      ],
                    ),
                    title: Text(
                      user.name,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: isDark ? AppColors.textPrimaryDark : AppColors.textPrimaryLight,
                      ),
                    ),
                    subtitle: Text(
                      isOnline ? 'Available' : 'Offline',
                      style: TextStyle(
                        color: isOnline ? Colors.green : AppColors.textSecondaryLight,
                      ),
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          icon: const Icon(Icons.call_outlined, color: AppColors.primary),
                          onPressed: () {
                            _callController.startCall(user.id, user.name, 'audio');
                            Get.to(() => CallView(userId: user.id, userName: user.name, isOutgoing: true, callType: 'audio'));
                          },
                        ),
                        IconButton(
                          icon: const Icon(Icons.videocam_outlined, color: AppColors.primary),
                          onPressed: () {
                            _callController.startCall(user.id, user.name, 'video');
                            Get.to(() => CallView(userId: user.id, userName: user.name, isOutgoing: true, callType: 'video'));
                          },
                        ),
                      ],
                    ),
                  );
                });
              },
            ),
          ),
    );
  }
}
