import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../data/models/availability_model.dart';
import '../../data/models/tutor_model.dart';
import '../../utils/time_utils.dart';
import '../controllers/booking_controller.dart';
import '../widgets/page_header.dart';
import '../widgets/slot_tile.dart';

class TutorDetailPage extends StatefulWidget {
  const TutorDetailPage({super.key});

  @override
  State<TutorDetailPage> createState() => _TutorDetailPageState();
}

class _TutorDetailPageState extends State<TutorDetailPage> {
  final _studentNameCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final rawId = Get.parameters['id'];
    final id = (rawId == null || rawId.isEmpty || rawId == ':id') ? '' : rawId;
    if (id.isNotEmpty) {
      Get.find<BookingController>().loadTutorSlots(id);
    }
  }

  @override
  Widget build(BuildContext context) {
  final c = Get.find<BookingController>();
  final rawId = Get.parameters['id'];
  final tutorId = (rawId == null || rawId.isEmpty || rawId == ':id') ? c.selectedTutorId.value : rawId;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const PageHeader(title: 'Tutor Details', showBack: true),
              Obx(() {
                final TutorModel? t = c.selectedTutor.value as TutorModel?;
                return Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Row(
                      children: [
                        const CircleAvatar(
                          radius: 26,
                          child: Icon(Icons.person_outline),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                t?.name ?? 'Tutor',
                                style: Theme.of(context).textTheme.titleMedium,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                '${t?.subject ?? 'Subject'} • ${t?.timezone ?? ''}',
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const SizedBox(height: 12),
              Text(
                'Available slots',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Obx(() {
                  final slots = c.selectedTutorSlots;
                  if (slots.isEmpty) {
                    return const Center(child: Text('No open slots'));
                  }
                  // Group by local date (yyyy-MM-dd)
                  final map = <String, List<AvailabilityWindow>>{};
                  for (final s in slots) {
                    final d = s.startUTC.toLocal();
                    final key = '${d.year}-${d.month}-${d.day}';
                    (map[key] ??= []).add(s);
                  }
                  final keys = map.keys.toList()
                    ..sort((a, b) {
                      DateTime parse(String k) {
                        final p = k.split('-').map(int.parse).toList();
                        return DateTime(p[0], p[1], p[2]);
                      }
                      return parse(a).compareTo(parse(b));
                    });
                  return ListView.builder(
                    itemCount: keys.length,
                    itemBuilder: (context, i) {
                      final k = keys[i];
                      final day = map[k]!;
                      final header = TimeUtils.formatLocal(day.first.startUTC).split('•').first.trim();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                            child: Text(header, style: Theme.of(context).textTheme.titleMedium),
                          ),
                          ...day.map((slot) => SlotTile(
                                slot: slot,
                                onTap: () => _confirmAndBook(context, tutorId, slot),
                              )),
                        ],
                      );
                    },
                  );
                }),
              ),
              Obx(
                () => c.loading.value
                    ? const LinearProgressIndicator()
                    : const SizedBox.shrink(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _confirmAndBook(
    BuildContext context,
    String tutorId,
    AvailabilityWindow slot,
  ) async {
    final c = Get.find<BookingController>();
  // Prefill from route param if provided (rebook flow)
  final prefill = Get.parameters['studentName'];
  _studentNameCtrl.text = (prefill?.isNotEmpty == true)
    ? prefill!
    : (_studentNameCtrl.text.isEmpty ? 'Student' : _studentNameCtrl.text);
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      builder: (context) => Padding(
        padding: EdgeInsets.only(
          left: 16,
          right: 16,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 16,
        ),
        child: StatefulBuilder(
          builder: (context, setState) {
            String value = _studentNameCtrl.text.trim();
            bool isDefault = value.toLowerCase() == 'student';
            bool isValid = value.isNotEmpty && !isDefault;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Confirm booking',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  '${TimeUtils.formatLocal(slot.startUTC)} - ${TimeUtils.formatLocal(slot.endUTC)}',
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _studentNameCtrl,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(
                    labelText: 'Student name',
                    helperText: 'Please enter the student\'s name',
                    errorText: (!isValid)
                        ? (value.isEmpty
                            ? 'Student name is required'
                            : "Please change the default 'Student' name")
                        : null,
                  ),
                  textInputAction: TextInputAction.done,
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    TextButton(
                      onPressed: () => Navigator.pop(context, false),
                      child: const Text('Cancel'),
                    ),
                    const SizedBox(width: 8),
                    ElevatedButton(
                      onPressed: isValid ? () => Navigator.pop(context, true) : null,
                      child: const Text('Confirm'),
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
    if (!mounted) return;
    if (ok == true) {
      final success = await c.createBooking(
        tutorId: tutorId,
        studentName: _studentNameCtrl.text.trim(),
        slot: slot,
      );
      if (!mounted) return;
      if (success) {
        messenger.showSnackBar(
          const SnackBar(
            content: Text('Booking created. Add to Calendar (mock).'),
          ),
        );
      } else {
        final msg = c.error.value.isNotEmpty ? c.error.value : 'Failed to create booking. Slot may no longer be available.';
        messenger.showSnackBar(
          SnackBar(content: Text(msg)),
        );
      }
    }
  }
}
