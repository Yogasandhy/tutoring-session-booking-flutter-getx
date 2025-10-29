import 'package:hive_flutter/hive_flutter.dart';

import '../models/tutor_model.dart';
import '../models/user_model.dart';
import '../models/booking_model.dart';

class HiveCacheService {
  static const String _cacheBoxName = 'cache_box';

  late Box _box;

  Future<void> init() async {
    await Hive.initFlutter();
    _box = await Hive.openBox(_cacheBoxName);
  }

  // Tutors cache
  Future<void> saveTutors(List<TutorModel> tutors) async {
    final list = tutors
        .map((t) => {
              'id': t.id,
              ...t.toMap(),
            })
        .toList();
    await _box.put('tutors', list);
  }

  List<TutorModel> loadTutors() {
    final list = (_box.get('tutors') as List?)?.cast<dynamic>() ?? const [];
    return list
        .whereType<Map>()
        .map((m) => TutorModel.fromMap((m['id'] ?? '') as String, Map<String, dynamic>.from(m)))
        .toList();
  }

  // User cache (lightweight)
  Future<void> saveUser(UserModel user) async {
    final map = {
      'uid': user.uid,
      ...user.toMap(),
    };
    await _box.put('user', map);
  }

  UserModel? loadUser() {
    final m = _box.get('user');
    if (m is Map) {
      final map = Map<String, dynamic>.from(m);
      final uid = (map['uid'] ?? '') as String;
      return UserModel.fromMap(uid, map);
    }
    return null;
  }

  Future<void> clearUser() async {
    await _box.delete('user');
  }

  // Bookings cache (per parent id)
  Future<void> saveBookings(String parentId, List<BookingModel> bookings, {int limit = 20}) async {
    final key = 'bookings_$parentId';
    final limited = bookings.take(limit).toList();
    final list = limited
        .map((b) => {
              'id': b.id,
              'sessionId': b.sessionId,
              'tutorId': b.tutorId,
              'tutorName': b.tutorName,
              'parentId': b.parentId,
              'studentName': b.studentName,
              'startUTC': b.startUTC.toIso8601String(),
              'endUTC': b.endUTC.toIso8601String(),
              'status': b.status,
              'createdAt': b.createdAt.toIso8601String(),
              'availabilityWindowId': b.availabilityWindowId,
            })
        .toList();
    await _box.put(key, list);
  }

  List<BookingModel> loadBookings(String parentId) {
    final key = 'bookings_$parentId';
    final list = (_box.get(key) as List?)?.cast<dynamic>() ?? const [];
    return list.whereType<Map>().map((m) {
      final map = Map<String, dynamic>.from(m);
      return BookingModel(
        id: (map['id'] ?? '') as String,
        sessionId: (map['sessionId'] ?? '') as String,
        tutorId: (map['tutorId'] ?? '') as String,
        tutorName: map['tutorName'] as String?,
        parentId: (map['parentId'] ?? '') as String,
        studentName: (map['studentName'] ?? '') as String,
        startUTC: DateTime.tryParse((map['startUTC'] ?? '') as String)?.toUtc() ?? DateTime.now().toUtc(),
        endUTC: DateTime.tryParse((map['endUTC'] ?? '') as String)?.toUtc() ?? DateTime.now().toUtc(),
        status: (map['status'] ?? 'confirmed') as String,
        createdAt: DateTime.tryParse((map['createdAt'] ?? '') as String)?.toUtc() ?? DateTime.now().toUtc(),
        clientRequestId: null,
        availabilityWindowId: map['availabilityWindowId'] as String?,
      );
    }).toList();
  }

  Future<void> clearBookings(String parentId) async {
    final key = 'bookings_$parentId';
    await _box.delete(key);
  }

  Future<void> clearAll() async {
    await _box.clear();
  }
}
