import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_application_2/data/datasources/hive_cache_service.dart';
import 'package:flutter_application_2/data/models/booking_model.dart';
import 'package:flutter_application_2/data/models/tutor_model.dart';
import 'package:flutter_application_2/data/models/user_model.dart';
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:plugin_platform_interface/plugin_platform_interface.dart';

class FakePathProviderPlatform extends PathProviderPlatform
    with MockPlatformInterfaceMixin {
  Directory? _dir;

  Directory get _tmpDir => _dir ??= Directory.systemTemp.createTempSync('hive_test_');

  @override
  Future<String?> getApplicationDocumentsPath() async => _tmpDir.path;

  @override
  Future<String?> getApplicationSupportPath() async => _tmpDir.path;

  @override
  Future<String?> getTemporaryPath() async => Directory.systemTemp.path;
}

void main() {
  late HiveCacheService cache;

  setUpAll(() async {
    // Provide a fake path provider so Hive.initFlutter can resolve directories in tests
    PathProviderPlatform.instance = FakePathProviderPlatform();
    cache = HiveCacheService();
    await cache.init();
  });

  tearDown(() async {
    await cache.clearAll();
  });

  group('HiveCacheService - User cache', () {
    test('saveUser & loadUser roundtrip', () async {
      final user = UserModel(
        uid: 'u1',
        role: 'parent',
        name: 'Alice',
        email: 'alice@example.com',
        timezone: 'Asia/Jakarta',
      );

      await cache.saveUser(user);
      final loaded = cache.loadUser();

      expect(loaded, isNotNull);
      expect(loaded!.uid, 'u1');
      expect(loaded.name, 'Alice');
      expect(loaded.role, 'parent');
      expect(loaded.email, 'alice@example.com');
      expect(loaded.timezone, 'Asia/Jakarta');
    });

    test('clearUser removes cached user', () async {
      final user = UserModel(
        uid: 'u2',
        role: 'tutor',
        name: 'Bob',
        email: 'bob@example.com',
        timezone: 'UTC',
      );
      await cache.saveUser(user);
      await cache.clearUser();
      final loaded = cache.loadUser();
      expect(loaded, isNull);
    });
  });

  group('HiveCacheService - Tutors cache', () {
    test('saveTutors & loadTutors roundtrip', () async {
      final tutors = [
        TutorModel(id: 't1', userId: 'u10', name: 'Tina', subject: 'Math', timezone: 'UTC', rating: 4.5),
        TutorModel(id: 't2', userId: 'u11', name: 'Tom', subject: 'Science', timezone: 'Asia/Jakarta'),
      ];

      await cache.saveTutors(tutors);
      final loaded = cache.loadTutors();

      expect(loaded.length, 2);
      expect(loaded.first.id, 't1');
      expect(loaded.first.name, 'Tina');
      expect(loaded.last.subject, 'Science');
    });
  });

  group('HiveCacheService - Bookings cache', () {
    test('saveBookings respects limit and loadBookings roundtrip', () async {
      final parentId = 'p1';
      final bookings = List.generate(30, (i) {
        return BookingModel(
          id: 'b$i',
          sessionId: 's$i',
          tutorId: 't1',
          tutorName: 'Tina',
          parentId: parentId,
          studentName: 'Student $i',
          startUTC: DateTime.utc(2025, 10, 1, 8).add(Duration(hours: i)),
          endUTC: DateTime.utc(2025, 10, 1, 9).add(Duration(hours: i)),
          status: 'confirmed',
          createdAt: DateTime.utc(2025, 9, 30),
          availabilityWindowId: 'aw$i',
        );
      });

      await cache.saveBookings(parentId, bookings, limit: 20);
      final loaded = cache.loadBookings(parentId);

      expect(loaded.length, 20);
      expect(loaded.first.parentId, parentId);
      expect(loaded.first.tutorId, 't1');
      expect(loaded.first.status, 'confirmed');
    });

    test('clearBookings removes cached list for a parent', () async {
      final parentId = 'p2';
      final booking = BookingModel(
        id: 'b1',
        sessionId: 's1',
        tutorId: 't1',
        tutorName: 'Tina',
        parentId: parentId,
        studentName: 'Student A',
        startUTC: DateTime.utc(2025, 10, 1, 8),
        endUTC: DateTime.utc(2025, 10, 1, 9),
        status: 'confirmed',
        createdAt: DateTime.utc(2025, 9, 30),
        availabilityWindowId: 'aw1',
      );

      await cache.saveBookings(parentId, [booking]);
      await cache.clearBookings(parentId);
      final loaded = cache.loadBookings(parentId);
      expect(loaded, isEmpty);
    });
  });
}
