import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/data/datasources/hive_cache_service.dart';
import 'package:flutter_application_2/data/models/tutor_model.dart';
import 'package:flutter_application_2/data/models/availability_model.dart';
import 'package:flutter_application_2/data/models/session_model.dart';
import 'package:flutter_application_2/data/models/booking_model.dart';
import 'package:flutter_application_2/data/repositories/booking_repository.dart';
import 'package:flutter_application_2/data/repositories/tutor_repository.dart';
import 'package:flutter_application_2/presentation/controllers/tutor_controller.dart';

class FakeHiveCacheService extends HiveCacheService {
  List<TutorModel> _tutors = [];
  List<TutorModel> lastSaved = [];

  @override
  List<TutorModel> loadTutors() => _tutors;

  @override
  Future<void> saveTutors(List<TutorModel> tutors) async {
    lastSaved = List<TutorModel>.from(tutors);
    _tutors = List<TutorModel>.from(tutors);
  }
}

class TestTutorRepository implements TutorRepository {
  final StreamController<List<TutorModel>> _ctrl = StreamController.broadcast();

  void emit(List<TutorModel> tutors) => _ctrl.add(tutors);

  @override
  Stream<List<TutorModel>> streamTutors({String? search}) => _ctrl.stream;

  // Unused in these tests
  @override
  Stream<List<AvailabilityWindow>> streamAvailability(String tutorId, {bool onlyOpen = true}) => throw UnimplementedError();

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
  Stream<List<SessionModel>> streamTutorSessions(String tutorId) => throw UnimplementedError();

  @override
  Future<void> cancelSession(String sessionId) => throw UnimplementedError();
}

class TestBookingRepository implements BookingRepository {
  // Unused in these tests
  @override
  Future<void> cancelBooking({required String bookingId, required String sessionId, required String tutorId, String? availabilityWindowId}) => throw UnimplementedError();

  @override
  Future<void> cancelBookingsBySession(String sessionId) => throw UnimplementedError();

  @override
  Future<String> createBooking({required String tutorId, required String parentId, required String studentName, required DateTime startUTC, required DateTime endUTC, required String availabilityWindowId, String? clientRequestId}) => throw UnimplementedError();

  @override
  Future<void> completeSession(String sessionId) => throw UnimplementedError();

  @override
  Future<void> markBookingsAttendedBySession(String sessionId) => throw UnimplementedError();

  @override
  Stream<List<BookingModel>> streamParentBookings(String parentId) => const Stream.empty();
}

void main() {
  group('TutorController - caching and streaming', () {
    late FakeHiveCacheService cache;
  late TestTutorRepository repo;
  late TestBookingRepository bookingRepo;

    setUp(() {
      cache = FakeHiveCacheService();
  repo = TestTutorRepository();
  bookingRepo = TestBookingRepository();
    });

    tearDown(() async {
      await Future.delayed(Duration(milliseconds: 10));
    });

    test('preloads tutors from cache on init', () async {
      cache._tutors = [
        TutorModel(id: 't1', userId: 'u1', name: 'Ani', subject: 'Math', timezone: 'UTC'),
        TutorModel(id: 't2', userId: 'u2', name: 'Budi', subject: 'Science', timezone: 'Asia/Jakarta'),
      ];

      final c = TutorController(repo, bookingRepo, cache);
      c.onInit();

      expect(c.tutors.length, 2);
      expect(c.tutors.first.name, 'Ani');
    });

    test('updates tutors from stream and saves to cache', () async {
      final c = TutorController(repo, bookingRepo, cache);
      c.onInit();

      final emitted = [
        TutorModel(id: 't3', userId: 'u3', name: 'Citra', subject: 'History', timezone: 'UTC'),
      ];
      repo.emit(emitted);

      await Future.delayed(Duration(milliseconds: 20));

      expect(c.tutors.length, 1);
      expect(c.tutors.first.name, 'Citra');
      expect(cache.lastSaved.length, 1);
      expect(cache.lastSaved.first.id, 't3');
    });
  });
}
