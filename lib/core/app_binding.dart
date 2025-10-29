import 'package:get/get.dart';

import '../data/datasources/firestore_service.dart';
import '../data/datasources/hive_cache_service.dart';
import '../data/repositories/booking_repository.dart';
import '../data/repositories/tutor_repository.dart';
import '../presentation/controllers/auth_controller.dart';
import '../presentation/controllers/booking_controller.dart';
import '../presentation/controllers/tutor_controller.dart';

class AppBinding extends Bindings {
  @override
  void dependencies() {
    // Data layer singletons
    // Hive cache is initialized in main before runApp and injected here
    if (!Get.isRegistered<HiveCacheService>()) {
      Get.put(HiveCacheService(), permanent: true);
    }
    Get.put(FirestoreService(), permanent: true);
    Get.put(TutorRepository(Get.find()), permanent: true);
    Get.put(BookingRepository(Get.find()), permanent: true);

    // Controllers
    Get.put(AuthController(), permanent: true);
    Get.put(TutorController(Get.find(), Get.find(), Get.find()), permanent: true);
    Get.put(BookingController(Get.find(), Get.find(), Get.find()), permanent: true);
  }
}
