import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../core/app_routes.dart';
import '../../data/models/tutor_model.dart';
import '../controllers/tutor_controller.dart';
import '../widgets/page_header.dart';

class TutorListPage extends StatefulWidget {
  const TutorListPage({super.key});

  @override
  State<TutorListPage> createState() => _TutorListPageState();
}

class _TutorListPageState extends State<TutorListPage> {
  final _searchCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    final t = Get.find<TutorController>();
    t.bindTutors();
  }

  @override
  Widget build(BuildContext context) {
    final t = Get.find<TutorController>();
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            const PageHeader(title: 'Tutors', showBack: true),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: 'Search tutors (name or subject)',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _searchCtrl.text.isEmpty
                            ? null
                            : IconButton(
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  _searchCtrl.clear();
                                  t.search.value = '';
                                  setState(() {});
                                },
                              ),
                        filled: true,
                        fillColor: Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.4),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(28),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                      ),
                      onChanged: (v) {
                        t.search.value = v;
                        setState(() {}); // update clear button visibility
                      },
                      onSubmitted: (v) => t.search.value = v.trim(),
                      textInputAction: TextInputAction.search,
                    ),
                  ),
                  // Filters temporarily removed until we add more useful criteria (e.g., subject, availability)
                ],
              ),
            ),
            Expanded(
              child: Obx(() {
                final list = t.tutors;
                return AnimatedSwitcher(
                  duration: const Duration(milliseconds: 250),
                  child: ListView.separated(
                    key: ValueKey(list.length),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 2),
                    itemBuilder: (context, index) {
                      final TutorModel tutor = list[index];
                      return Card(
                        elevation: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          leading: CircleAvatar(
                            backgroundColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                            child: Icon(Icons.person_outline, color: Theme.of(context).colorScheme.primary),
                          ),
                          title: Text(tutor.name, maxLines: 1, overflow: TextOverflow.ellipsis),
                          subtitle: Text('${tutor.subject} • ${tutor.timezone}', maxLines: 1, overflow: TextOverflow.ellipsis),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () => Get.toNamed('${AppRoutes.tutors}/${tutor.id}'),
                        ),
                      );
                    },
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }
}
