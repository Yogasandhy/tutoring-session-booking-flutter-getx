import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../controllers/auth_controller.dart';
import '../controllers/tutor_controller.dart';
import '../../utils/time_utils.dart';
import '../widgets/page_header.dart';

class AvailabilityPage extends StatefulWidget {
  const AvailabilityPage({super.key});

  @override
  State<AvailabilityPage> createState() => _AvailabilityPageState();
}

class _AvailabilityPageState extends State<AvailabilityPage> {

  @override
  void initState() {
    super.initState();
    final auth = Get.find<AuthController>();
    final tutorId = auth.profile.value?.uid ?? auth.firebaseUser.value?.uid ?? '';
    if (tutorId.isNotEmpty) {
      // Show both open and closed slots so tutor can reopen/clean up if needed
      Get.find<TutorController>().bindMyAvailability(tutorId, onlyOpen: false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = Get.find<TutorController>();
    final auth = Get.find<AuthController>();
    final tutorId = auth.profile.value?.uid ?? auth.firebaseUser.value?.uid ?? '';
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const PageHeader(title: 'Availability', showBack: true),
            const SizedBox(height: 8),
            Expanded(
              child: Obx(() {
                final list = t.myAvailability;
                if (list.isEmpty) {
                  return Padding(
                    padding: const EdgeInsets.all(16),
                    child: Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.event_busy_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
                            const SizedBox(height: 12),
                            Text('No availability yet', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 6),
                            Text(
                              'Publish your available time slots so parents can book you.',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 14),
                            FilledButton.icon(
                              onPressed: () => _openAddSlot(context, tutorId, t),
                              icon: const Icon(Icons.add),
                              label: const Text('Add Slot'),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }
                return ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 80),
                  itemCount: list.length,
                  itemBuilder: (context, index) {
                    final a = list[index];
                    final isOpen = a.status == 'open';
                    final bg = isOpen
                        ? Colors.green.withValues(alpha: 0.08)
                        : Colors.grey.withValues(alpha: 0.08);
                    final iconColor = isOpen ? Colors.green : Colors.grey;
                    return Card(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            CircleAvatar(
                              backgroundColor: bg,
                              child: Icon(isOpen ? Icons.lock_open : Icons.lock_outline, color: iconColor),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    '${TimeUtils.formatLocal(a.startUTC)} - ${TimeUtils.formatLocal(a.endUTC)}',
                                    style: Theme.of(context).textTheme.titleMedium,
                                  ),
                                  const SizedBox(height: 6),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment: WrapCrossAlignment.center,
                                    children: [
                                      Chip(
                                        label: Text(isOpen ? 'Open' : 'Closed'),
                                        side: BorderSide.none,
                                        color: WidgetStatePropertyAll(
                                          isOpen
                                              ? Colors.green.withValues(alpha: 0.1)
                                              : Colors.grey.withValues(alpha: 0.1),
                                        ),
                                        labelStyle: Theme.of(context).textTheme.bodySmall?.copyWith(color: iconColor),
                                      ),
                                    ],
                                  ),
                                  // Removed duplicated status text to avoid confusion; chip already indicates status
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                if (isOpen)
                                  IconButton(
                                    tooltip: 'Close',
                                    onPressed: () async {
                                      try {
                                        await t.closeAvailability(tutorId: tutorId, windowId: a.id);
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Slot closed')),
                                        );
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed to close: $e')),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.lock_outline),
                                  )
                                else
                                  IconButton(
                                    tooltip: 'Reopen',
                                    onPressed: () async {
                                      try {
                                        await t.reopenAvailability(tutorId: tutorId, windowId: a.id);
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Slot reopened')),
                                        );
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed to reopen: $e')),
                                        );
                                      }
                                    },
                                    icon: const Icon(Icons.lock_open),
                                  ),
                                IconButton(
                                  tooltip: 'Delete',
                                  onPressed: () async {
                                    final confirm = await showDialog<bool>(
                                      context: context,
                                      builder: (context) => AlertDialog(
                                        title: const Text('Delete slot?'),
                                        content: const Text('This action cannot be undone.'),
                                        actions: [
                                          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                                          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
                                        ],
                                      ),
                                    );
                                    if (confirm == true) {
                                      try {
                                        await t.deleteAvailability(tutorId: tutorId, windowId: a.id);
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          const SnackBar(content: Text('Slot deleted')),
                                        );
                                      } catch (e) {
                                        if (!mounted) return;
                                        ScaffoldMessenger.of(context).showSnackBar(
                                          SnackBar(content: Text('Failed to delete: $e')),
                                        );
                                      }
                                    }
                                  },
                                  icon: const Icon(Icons.delete_outline),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              }),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddSlot(context, tutorId, t),
        icon: const Icon(Icons.add),
        label: const Text('Add Slot'),
      ),
    );
  }

  Future<void> _openAddSlot(BuildContext context, String tutorId, TutorController t) async {
  DateTime? start;
  DateTime? end;
    String? sheetError;
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
        child: StatefulBuilder(builder: (context, setState) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Add Availability', style: Theme.of(context).textTheme.titleMedium),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () async {
                          final tomorrow = DateTime.now().add(const Duration(days: 1));
                          final date = await showDatePicker(
                            context: context,
                            initialDate: tomorrow,
                            firstDate: DateTime(tomorrow.year, tomorrow.month, tomorrow.day),
                            lastDate: DateTime.now().add(const Duration(days: 365)),
                          );
                          if (date == null) return;
                          final time = await showTimePicker(
                            context: context,
                            initialTime: const TimeOfDay(hour: 9, minute: 0),
                          );
                          if (time == null) return;
                          setState(() {
                            final pickedStart = DateTime(date.year, date.month, date.day, time.hour, time.minute).toUtc();
                            start = pickedStart;
                            // Auto set end to start + 1h if end is not set or invalid
                            if (end == null || !end!.isAfter(pickedStart)) {
                              end = pickedStart.add(const Duration(hours: 1));
                              sheetError = null; // clear previous errors if any
                            }
                          });
                        },
                        child: Text(start == null ? 'Pick Start' : 'Start: ${TimeUtils.formatLocal(start!)}'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: FilledButton.tonal(
                        onPressed: () async {
                          // Ensure end date can't be before start date
                          final nowLocal = DateTime.now();
                          final minEndDateLocal = start != null && start!.toLocal().isAfter(nowLocal)
                              ? start!.toLocal()
                              : nowLocal;
                          final date = await showDatePicker(
                            context: context,
                            initialDate: start?.toLocal() ?? nowLocal,
                            firstDate: minEndDateLocal,
                            lastDate: nowLocal.add(const Duration(days: 365)),
                          );
                          if (date == null) return;
                          // Default end time to start + 1h when possible
                          final defaultEndLocal = (start?.toLocal() ?? DateTime.now()).add(const Duration(hours: 1));
                          final initEndTime = TimeOfDay(hour: defaultEndLocal.hour, minute: defaultEndLocal.minute);
                          final time = await showTimePicker(
                            context: context,
                            initialTime: initEndTime,
                          );
                          if (time == null) return;
                          setState(() {
                            end = DateTime(date.year, date.month, date.day, time.hour, time.minute).toUtc();
                            // If user picked invalid end, keep error visible for Save validation
                            if (start != null && !end!.isAfter(start!)) {
                              sheetError = 'End time must be after start time.';
                            } else {
                              sheetError = null;
                            }
                          });
                        },
                        child: Text(end == null ? 'Pick End' : 'End: ${TimeUtils.formatLocal(end!)}'),
                      ),
                    ),
                  ],
                ),
                // Capacity controls removed as current system supports single booking per slot only.
                if (sheetError != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    sheetError!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error),
                  ),
                ],
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
                    const SizedBox(width: 8),
                    FilledButton(
                      onPressed: start != null && end != null
                          ? () {
                              // Validation: start must be at least 24h from now and end > start
                              final nowUtc = DateTime.now().toUtc();
                              if (start!.difference(nowUtc) < const Duration(hours: 24)) {
                                setState(() => sheetError = 'Start time must be at least 24 hours from now.');
                                return;
                              }
                              if (!end!.isAfter(start!)) {
                                setState(() => sheetError = 'End time must be after start time.');
                                return;
                              }
                              Navigator.pop(context, true);
                            }
                          : null,
                      child: const Text('Save'),
                    ),
                  ],
                )
              ],
            ),
          );
        }),
      ),
    );
    if (ok == true && start != null && end != null) {
      await t.publishAvailability(tutorId: tutorId, startUTC: start!, endUTC: end!);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Availability published')));
    }
  }
}
