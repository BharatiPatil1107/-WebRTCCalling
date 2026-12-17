import 'package:get/get.dart';
import '../../services/odoo_service_base.dart';
import '../../models/user_model.dart';

class HomeController extends GetxController {
  final OdooServiceBase _odoo = Get.find<OdooServiceBase>();
  
  final users = <UserModel>[].obs;
  final isLoading = true.obs;

  @override
  void onInit() {
    super.onInit();
    fetchUsers();
  }

  Future<void> fetchUsers() async {
    isLoading.value = true;
    try {
      final fetched = await _odoo.getUsers();
      users.assignAll(fetched);
    } finally {
      isLoading.value = false;
    }
  }
}
