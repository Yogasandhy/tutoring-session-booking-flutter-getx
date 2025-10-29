import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:mocktail/mocktail.dart';

import 'package:flutter_application_2/data/datasources/hive_cache_service.dart';
import 'package:flutter_application_2/data/models/booking_model.dart';
import 'package:flutter_application_2/data/models/tutor_model.dart';
import 'package:flutter_application_2/data/models/availability_model.dart';
import 'package:flutter_application_2/data/models/session_model.dart';
import 'package:flutter_application_2/data/repositories/booking_repository.dart';
import 'package:flutter_application_2/data/repositories/tutor_repository.dart';
import 'package:flutter_application_2/presentation/controllers/booking_controller.dart';
import 'package:flutter_application_2/presentation/controllers/auth_controller.dart';

class FakeHiveCacheService extends HiveCacheService {
  final Map<String, List<BookingModel>> store = {};

  @override
  List<BookingModel> loadBookings(String parentId) {
    return List<BookingModel>.from(store[parentId] ?? const []);
  }

  @override
  Future<void> saveBookings(String parentId, List<BookingModel> bookings, {int limit = 20}) async {
    store[parentId] = bookings.take(limit).toList();
  }

  @override
  Future<void> clearBookings(String parentId) async {
    store.remove(parentId);
  }
}

class TestBookingRepository implements BookingRepository {
  final StreamController<List<BookingModel>> _ctrl = StreamController.broadcast();

  void emit(List<BookingModel> bookings) => _ctrl.add(bookings);

  @override
  Stream<List<BookingModel>> streamParentBookings(String parentId) => _ctrl.stream;

  // Unused in these tests
  @override
  Future<String> createBooking({required String tutorId, required String parentId, required String studentName, required DateTime startUTC, required DateTime endUTC, required String availabilityWindowId, String? clientRequestId}) => throw UnimplementedError();

  @override
  Future<void> cancelBooking({required String bookingId, required String sessionId, required String tutorId, String? availabilityWindowId}) => throw UnimplementedError();

  @override
  Future<void> cancelBookingsBySession(String sessionId) => throw UnimplementedError();

  @override
  Future<void> completeSession(String sessionId) => throw UnimplementedError();

  @override
  Future<void> markBookingsAttendedBySession(String sessionId) => throw UnimplementedError();
}

class TestTutorRepository implements TutorRepository {
  @override
  Stream<List<TutorModel>> streamTutors({String? search}) => const Stream.empty();

  // Unused in these tests
  @override
  Stream<List<AvailabilityWindow>> streamAvailability(String tutorId, {bool onlyOpen = true}) => const Stream.empty();

  @override
  Future<TutorModel?> getTutor(String tutorId) => throw UnimplementedError();

  @override
  Future<void> publishAvailability({required String tutorId, required DateTime startUTC, required DateTime endUTC, int capacity = 1}) => throw UnimplementedError();

  @override
  Future<void> closeAvailability({required String tutorId, required String windowId}) => throw UnimplementedError();

  @override
  Future<void> reopenAvailability({required String tutorId, required String windowId}) => throw UnimplementedError();

  @override
  Future<void> deleteAvailability({required String tutorId, required String windowId}) => throw UnimplementedError();

  @override
  Future<void> updateAvailability({required String tutorId, required String windowId, DateTime? startUTC, DateTime? endUTC, int? capacity, String? status}) => throw UnimplementedError();

  @override
  Stream<List<SessionModel>> streamTutorSessions(String tutorId) => const Stream.empty();

  @override
  Future<void> cancelSession(String sessionId) => throw UnimplementedError();
}

class MockAuthController extends Mock implements AuthController {}

void main() {
  group('BookingController - cache-first and persist', () {
    late FakeHiveCacheService cache;
    late TestBookingRepository bookingRepo;
    late TestTutorRepository tutorRepo;
  late MockAuthController auth;

    setUp(() async {
      Get.reset();
      cache = FakeHiveCacheService();
      // Register fake cache for Get.find()
      Get.put<HiveCacheService>(cache, permanent: true);
      bookingRepo = TestBookingRepository();
      tutorRepo = TestTutorRepository();
  auth = MockAuthController();
  final rxUser = Rxn(MockUser(uid: 'p1'));
  when(() => auth.firebaseUser).thenReturn(rxUser);
    });

    test('bindMyBookings loads cached bookings first', () async {
      final cached = [
        BookingModel(
          id: 'b1',
          sessionId: 's1',
          tutorId: 't1',
          tutorName: 'Tutor A',
          parentId: 'p1',
          studentName: 'Siswa 1',
          startUTC: DateTime.utc(2025, 10, 1, 8),
          endUTC: DateTime.utc(2025, 10, 1, 9),
          status: 'confirmed',
          createdAt: DateTime.utc(2025, 9, 30),
          availabilityWindowId: 'aw1',
        ),
      ];
      cache.store['p1'] = cached;

  final c = BookingController(bookingRepo, tutorRepo, auth);
      c.bindMyBookings();

      expect(c.myBookings.length, 1);
      expect(c.myBookings.first.id, 'b1');
    });

    test('bindMyBookings saves stream updates to cache and updates list', () async {
      final c = BookingController(bookingRepo, tutorRepo, auth);
      c.bindMyBookings();

      final fresh = [
        BookingModel(
          id: 'b2',
          sessionId: 's2',
          tutorId: 't2',
          tutorName: 'Tutor B',
          parentId: 'p1',
          studentName: 'Siswa 2',
          startUTC: DateTime.utc(2025, 10, 2, 10),
          endUTC: DateTime.utc(2025, 10, 2, 11),
          status: 'confirmed',
          createdAt: DateTime.utc(2025, 10, 1),
          availabilityWindowId: 'aw2',
        ),
      ];

      bookingRepo.emit(fresh);
      await Future.delayed(const Duration(milliseconds: 20));

      expect(c.myBookings.length, 1);
      expect(c.myBookings.first.id, 'b2');
      expect(cache.store['p1']?.length, 1);
      expect(cache.store['p1']?.first.id, 'b2');
    });
  });
}
