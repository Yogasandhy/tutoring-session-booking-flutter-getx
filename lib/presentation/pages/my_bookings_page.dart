import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../utils/time_utils.dart';
import '../../core/app_routes.dart';
import '../../data/models/booking_model.dart';
import '../controllers/booking_controller.dart';
import '../widgets/page_header.dart';

class MyBookingsPage extends StatefulWidget {
  const MyBookingsPage({super.key});

  @override
  State<MyBookingsPage> createState() => _MyBookingsPageState();
}

class _MyBookingsPageState extends State<MyBookingsPage> with SingleTickerProviderStateMixin {

  @override
  void initState() {
    super.initState();
    Get.find<BookingController>().bindMyBookings();
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<BookingController>();
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(title: 'My Bookings', showBack: true),
              Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: const TabBar(
                    tabs: [
                      Tab(text: 'Upcoming'),
                      Tab(text: 'Past'),
                      Tab(text: 'Cancelled'),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Obx(() {
                      final list = c.myBookings;
                      final upcoming = list
                          .where((b) => b.status == 'confirmed' && TimeUtils.isUpcoming(b.startUTC))
                          .toList()
                        ..sort((a, b) => a.startUTC.compareTo(b.startUTC));
                      final past = list
                          .where((b) {
                            // Past includes: confirmed but time passed, or attended, or noShow
                            if (b.status == 'confirmed') {
                              return !TimeUtils.isUpcoming(b.startUTC);
                            }
                            return b.status == 'attended' || b.status == 'noShow';
                          })
                          .toList()
                        ..sort((a, b) => b.startUTC.compareTo(a.startUTC));
                      final cancelled = list
                          .where((b) => b.status == 'cancelled')
                          .toList()
                        ..sort((a, b) => b.startUTC.compareTo(a.startUTC));
                      return TabBarView(children: [
                        _buildList(upcoming, c, true),
                        _buildList(past, c, false),
                        _buildList(cancelled, c, false),
                      ]);
                    }),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildList(List bookings, BookingController c, bool allowActions) {
    if (bookings.isEmpty) return const Center(child: Text('No items'));
    return ListView.separated(
      itemCount: bookings.length,
      separatorBuilder: (_, __) => const Divider(height: 1),
      itemBuilder: (context, index) {
        final b = bookings[index];
        final messenger = ScaffoldMessenger.of(context);
        return Card(
          margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 80),
            child: ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              title: Text(
                '${TimeUtils.formatLocal(b.startUTC)} - ${TimeUtils.formatLocal(b.endUTC)}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              subtitle: Text(
                'Tutor: ${b.tutorName ?? b.tutorId} • Status: ${b.status}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              trailing: _buildActions(context, c, b, messenger, allowActions),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActions(BuildContext context, BookingController c, BookingModel b,
      ScaffoldMessengerState messenger, bool allowActions) {
    final actions = <Widget>[];
    // Cancel if upcoming confirmed and allowed
    final isUpcoming = TimeUtils.isUpcoming(b.startUTC);
    if (allowActions && b.status == 'confirmed' && isUpcoming) {
      actions.add(
        TextButton(
          onPressed: () async {
            final diff = b.startUTC.difference(DateTime.now().toUtc());
            if (diff.inHours < 24) {
              messenger.showSnackBar(const SnackBar(content: Text('Free cancellation only >=24h before')));
              return;
            }
            final confirm = await showDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: const Text('Cancel booking?'),
                content: Text('Session on ${TimeUtils.formatLocal(b.startUTC)} will be cancelled.'),
                actions: [
                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('No')),
                  ElevatedButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Yes, cancel')),
                ],
              ),
            );
            if (confirm == true) {
              await c.cancelBooking(booking: b);
              if (context.mounted) {
                messenger.showSnackBar(const SnackBar(content: Text('Booking cancelled')));
              }
            }
          },
          child: const Text('Cancel'),
        ),
      );
    }
    // Rebook for cancelled (and also available for confirmed/past as a convenience when allowActions true)
    if (b.status == 'cancelled' || allowActions) {
      actions.add(
        TextButton(
          onPressed: () => Get.toNamed(
            AppRoutes.tutorDetail,
            parameters: {
              'id': b.tutorId,
              if (b.studentName.isNotEmpty) 'studentName': b.studentName,
            },
          ),
          child: const Text('Rebook'),
        ),
      );
    }
    // View details always
    actions.add(
      TextButton(
        onPressed: () => _showBookingDetails(context, b),
        child: const Text('View'),
      ),
    );

    return Wrap(spacing: 8, children: actions);
  }

  Future<void> _showBookingDetails(BuildContext context, BookingModel b) async {
    await showModalBottomSheet(
      context: context,
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Booking Details', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text('Tutor: ${b.tutorName ?? b.tutorId}'),
            Text('Student: ${b.studentName}'),
            Text('Status: ${b.status}'),
            Text('Start: ${TimeUtils.formatLocal(b.startUTC)}'),
            Text('End: ${TimeUtils.formatLocal(b.endUTC)}'),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
