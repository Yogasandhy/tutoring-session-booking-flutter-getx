import 'package:cloud_firestore/cloud_firestore.dart';

import '../datasources/firestore_service.dart';
import '../models/booking_model.dart';

class BookingRepository {
  final FirestoreService _fs;
  BookingRepository(this._fs);

  Stream<List<BookingModel>> streamParentBookings(String parentId) {
    return _fs
        .col('bookings')
        .where('parentId', isEqualTo: parentId)
        .snapshots()
        .map((s) {
          final list = s.docs.map((d) {
            final data = d.data();
            final startTs = data['startUTC'] as Timestamp?;
            final endTs = data['endUTC'] as Timestamp?;
            final createdTs = data['createdAt'] as Timestamp?;
            return BookingModel(
              id: d.id,
              sessionId: data['sessionId'] ?? '',
              tutorId: data['tutorId'] ?? '',
              tutorName: data['tutorName'] as String?,
              parentId: data['parentId'] ?? parentId,
              studentName: data['studentName'] ?? '',
              startUTC: (startTs ?? Timestamp.now()).toDate().toUtc(),
              endUTC: (endTs ?? Timestamp.now()).toDate().toUtc(),
              status: data['status'] ?? 'confirmed',
              createdAt: (createdTs ?? Timestamp.now()).toDate().toUtc(),
              clientRequestId: data['clientRequestId'],
              availabilityWindowId: data['availabilityWindowId'] as String?,
            );
          }).toList();
          // Sort client-side by start time ascending
          list.sort((a, b) => a.startUTC.compareTo(b.startUTC));
          return list;
        });
  }

  Future<String> createBooking({
    required String tutorId,
    required String parentId,
    required String studentName,
    required DateTime startUTC,
    required DateTime endUTC,
    required String availabilityWindowId,
    String? clientRequestId,
  }) async {
    // Optionally fetch tutorName for nicer UI (outside transaction)
    String? tutorName;
    try {
      final tDoc = await _fs.doc('tutors/$tutorId').get();
      tutorName = tDoc.data()?['name'] as String?;
    } catch (_) {}

    final availRef = _fs.doc('tutors/$tutorId/availability/$availabilityWindowId');
    final sessionRef = _fs.col('sessions').doc();
    final bookingRef = _fs.col('bookings').doc();

    await _fs.db.runTransaction((txn) async {
      // Re-check availability still open
      final availSnap = await txn.get(availRef);
      if (!availSnap.exists) {
        throw Exception('Slot no longer exists');
      }
      final availData = availSnap.data() as Map<String, dynamic>;
      if ((availData['status'] as String?) != 'open') {
        throw Exception('Slot is no longer available');
      }

      // Create session (include attendee hints for tutor UI)
      txn.set(sessionRef, {
        'tutorId': tutorId,
        'startUTC': Timestamp.fromDate(startUTC.toUtc()),
        'endUTC': Timestamp.fromDate(endUTC.toUtc()),
        'status': 'scheduled',
        'capacity': 1,
        'parentId': parentId,
        'studentName': studentName,
      });

      // Create booking
      txn.set(bookingRef, {
        'sessionId': sessionRef.id,
        'tutorId': tutorId,
        if (tutorName != null) 'tutorName': tutorName,
        'parentId': parentId,
        'studentName': studentName,
        'startUTC': Timestamp.fromDate(startUTC.toUtc()),
        'endUTC': Timestamp.fromDate(endUTC.toUtc()),
        'status': 'confirmed',
        'createdAt': Timestamp.now(),
        if (clientRequestId != null) 'clientRequestId': clientRequestId,
        'availabilityWindowId': availabilityWindowId,
      });

      // Close availability
      txn.update(availRef, {'status': 'closed'});
    });

    return bookingRef.id;
  }

  Future<void> cancelBooking({
    required String bookingId,
    required String sessionId,
    required String tutorId,
    String? availabilityWindowId,
  }) async {
    await _fs.update('bookings/$bookingId', {'status': 'cancelled'});
    await _fs.update('sessions/$sessionId', {'status': 'cancelled'});
    if (availabilityWindowId != null) {
      await _fs.update('tutors/$tutorId/availability/$availabilityWindowId', {'status': 'open'});
    }
  }

  // Cancel all bookings for a given session and optionally reopen related availability
  Future<void> cancelBookingsBySession(String sessionId) async {
    final snaps = await _fs
        .col('bookings')
        .where('sessionId', isEqualTo: sessionId)
        .get();
    for (final d in snaps.docs) {
      final data = d.data();
      final tutorId = data['tutorId'] as String?;
      final availabilityWindowId = data['availabilityWindowId'] as String?;
      await _fs.update('bookings/${d.id}', {'status': 'cancelled'});
      if (tutorId != null && availabilityWindowId != null) {
        await _fs.update('tutors/$tutorId/availability/$availabilityWindowId', {'status': 'open'});
      }
    }
  }

  // Mark a session as completed
  Future<void> completeSession(String sessionId) async {
    await _fs.update('sessions/$sessionId', {'status': 'completed'});
  }

  // Mark all bookings for a session as attended
  Future<void> markBookingsAttendedBySession(String sessionId) async {
    final snaps = await _fs
        .col('bookings')
        .where('sessionId', isEqualTo: sessionId)
        .get();
    for (final d in snaps.docs) {
      await _fs.update('bookings/${d.id}', {'status': 'attended'});
    }
  }
}
