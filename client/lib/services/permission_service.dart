import 'package:permission_handler/permission_handler.dart';
import 'package:get/get.dart';

class PermissionService extends GetxService {
  Future<bool> handlePermissions(bool isVideo) async {
    // Microphone permission is always required
    final micStatus = await Permission.microphone.request();
    
    if (micStatus.isDenied) {
      Get.snackbar('Permission Denied', 'Microphone access is required for calls');
      return false;
    }

    if (isVideo) {
      // Camera permission for video calls
      final cameraStatus = await Permission.camera.request();
      if (cameraStatus.isDenied) {
        Get.snackbar('Permission Denied', 'Camera access is required for video calls');
        return false;
      }
    }

    // Storage/Screen sharing permissions (optional depending on OS)
    // Permission.manageExternalStorage.request();
    
    return true;
  }
}
