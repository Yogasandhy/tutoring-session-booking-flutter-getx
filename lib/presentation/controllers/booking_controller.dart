import 'package:get/get.dart';

import '../../data/models/availability_model.dart';
import '../../data/models/booking_model.dart';
import '../../data/repositories/booking_repository.dart';
import '../../data/repositories/tutor_repository.dart';
import 'auth_controller.dart';
import '../../data/datasources/hive_cache_service.dart';

class BookingController extends GetxController {
  final BookingRepository _bookingRepo;
  final TutorRepository _tutorRepo;
  final AuthController _auth;
  final HiveCacheService _cache = Get.find();

  BookingController(this._bookingRepo, this._tutorRepo, this._auth);

  RxList<BookingModel> myBookings = <BookingModel>[].obs;
  RxList<AvailabilityWindow> selectedTutorSlots = <AvailabilityWindow>[].obs;
  RxString selectedTutorId = ''.obs;
  Rxn<dynamic> selectedTutor = Rxn();
  RxBool loading = false.obs;
  RxString error = ''.obs;

  void bindMyBookings() {
    final uid = _auth.firebaseUser.value?.uid;
    if (uid == null) return;
    // Load cached bookings first for fast-first-paint/offline
    try {
      final cached = _cache.loadBookings(uid);
      if (cached.isNotEmpty) myBookings.assignAll(cached);
    } catch (_) {}

    _bookingRepo.streamParentBookings(uid).listen((list) async {
      myBookings.assignAll(list);
      // Save a small slice for offline use
      try {
        await _cache.saveBookings(uid, list, limit: 20);
      } catch (_) {}
    });
  }

  void loadTutorSlots(String tutorId) {
    selectedTutorId.value = tutorId;
    _tutorRepo.streamAvailability(tutorId).listen((list) => selectedTutorSlots.assignAll(list));
    // Load tutor profile for header display
    _tutorRepo.getTutor(tutorId).then((t) => selectedTutor.value = t);
  }

  Future<bool> createBooking({
    required String tutorId,
    required String studentName,
    required AvailabilityWindow slot,
  }) async {
    try {
      loading.value = true;
      final parentId = _auth.firebaseUser.value!.uid;
      await _bookingRepo.createBooking(
        tutorId: tutorId,
        parentId: parentId,
        studentName: studentName,
        startUTC: slot.startUTC,
        endUTC: slot.endUTC,
        availabilityWindowId: slot.id,
      );
      return true;
    } catch (e) {
      error.value = e.toString();
      return false;
    } finally {
      loading.value = false;
    }
  }

  Future<void> cancelBooking({
    required BookingModel booking,
    String? availabilityWindowId,
  }) async {
    await _bookingRepo.cancelBooking(
      bookingId: booking.id,
      sessionId: booking.sessionId,
      tutorId: booking.tutorId,
      availabilityWindowId: availabilityWindowId ?? booking.availabilityWindowId,
    );
  }
}
