import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';

import '../../core/app_routes.dart';
import '../controllers/auth_controller.dart';
import '../controllers/booking_controller.dart';
import '../../utils/time_utils.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _gradCtrl;
  @override
  void initState() {
    super.initState();
    // Bind bookings to show upcoming count
    Get.find<BookingController>().bindMyBookings();
    _gradCtrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _gradCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Get.find<AuthController>();
    final bookings = Get.find<BookingController>();
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          HapticFeedback.lightImpact();
          Get.toNamed(AppRoutes.tutors);
        },
        icon: const Icon(Icons.add_circle_outline),
        label: const Text('Book'),
      ),
      body: Obx(() {
        final name = auth.profile.value?.name ?? auth.firebaseUser.value?.email ?? 'Parent';
        final list = bookings.myBookings;
        final now = DateTime.now().toUtc();
        final upcoming = list.where((b) => b.status == 'confirmed' && b.startUTC.isAfter(now)).toList();
        upcoming.sort((a, b) => a.startUTC.compareTo(b.startUTC));
  // Stats removed from UI; keep counts derivable if needed later.

        return SafeArea(
          child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: AnimatedBuilder(
                    animation: _gradCtrl,
                    builder: (context, _) {
                      final t = _gradCtrl.value;
                      final angle = 2 * math.pi * t;
                      final begin = Alignment(math.cos(angle) * 0.8, math.sin(angle) * 0.8);
                      final end = Alignment(-math.cos(angle) * 0.8, -math.sin(angle) * 0.8);
                      return Container(
                        margin: const EdgeInsets.fromLTRB(16, 16, 16, 12),
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(20),
                          gradient: LinearGradient(
                            colors: [
                              Theme.of(context).colorScheme.primary,
                              Theme.of(context).colorScheme.secondary,
                            ],
                            begin: begin,
                            end: end,
                          ),
                        ),
                        child: _SlideFadeIn(
                          delay: const Duration(milliseconds: 80),
                          child: Row(
                            children: [
                              const Icon(Icons.waving_hand_outlined, size: 36, color: Colors.white),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Hello, $name',
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleLarge
                                            ?.copyWith(color: Colors.white, fontWeight: FontWeight.w600)),
                                    const SizedBox(height: 6),
                                    Wrap(
                                      crossAxisAlignment: WrapCrossAlignment.center,
                                      spacing: 6,
                                      runSpacing: 4,
                                      children: [
                                        const Icon(Icons.event_available, size: 18, color: Colors.white70),
                                        _AnimatedCounter(value: upcoming.length, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70)),
                                        Text('upcoming session(s)', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white70)),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  Get.toNamed(AppRoutes.profile);
                                },
                                icon: const Icon(Icons.person_outline, color: Colors.white),
                                tooltip: 'Profile',
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SliverToBoxAdapter(child: SizedBox(height: 12)),
            SliverToBoxAdapter(
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 960),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _SlideFadeIn(
                      delay: const Duration(milliseconds: 160),
                      child: GridView.count(
                        physics: const NeverScrollableScrollPhysics(),
                        shrinkWrap: true,
                        crossAxisCount: MediaQuery.of(context).size.width > 900
                            ? 3
                            : (MediaQuery.of(context).size.width > 600 ? 2 : 1),
                        mainAxisSpacing: 16,
                        crossAxisSpacing: 16,
                        childAspectRatio: 16 / 5,
                        children: [
                          _CardButton(
                            color: const Color(0xFF4CAF50),
                            icon: Icons.add_circle_outline,
                            title: 'Book a Session',
                            subtitle: 'Find a tutor and schedule',
                            onTap: () => Get.toNamed(AppRoutes.tutors),
                          ),
                          _CardButton(
                            color: const Color(0xFF2196F3),
                            icon: Icons.event_available_outlined,
                            title: 'My Bookings',
                            subtitle: 'View and manage sessions',
                            onTap: () => Get.toNamed(AppRoutes.bookings),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (upcoming.isNotEmpty) ...[
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: _SlideFadeIn(
                        delay: const Duration(milliseconds: 180),
                        child: Text('Next session', style: Theme.of(context).textTheme.titleMedium),
                      ),
                    ),
                  ),
                ),
              ),
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: _SlideFadeIn(
                        delay: const Duration(milliseconds: 220),
                        child: _UpcomingCard(
                          title: upcoming.first.tutorName ?? 'Tutor',
                          dateTime: '${TimeUtils.formatLocal(upcoming.first.startUTC)} - ${TimeUtils.formatLocal(upcoming.first.endUTC)}',
                          onOpen: () => Get.toNamed(AppRoutes.bookings),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ] else ...[
              const SliverToBoxAdapter(child: SizedBox(height: 12)),
              SliverToBoxAdapter(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                      child: _SlideFadeIn(
                        delay: const Duration(milliseconds: 180),
                        child: _EmptyState(
                          title: 'No upcoming sessions',
                          subtitle: 'Find a tutor and book your first 1-on-1 session.',
                          cta: 'Find Tutors',
                          onTap: () {
                            HapticFeedback.selectionClick();
                            Get.toNamed(AppRoutes.tutors);
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
          ],
        ));
      }),
    );
  }
}

class _CardButton extends StatelessWidget {
  final String title;
  final String? subtitle;
  final IconData icon;
  final VoidCallback onTap;
  final Color color;
  const _CardButton({required this.title, this.subtitle, required this.icon, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: InkWell(
        onTap: () {
          HapticFeedback.selectionClick();
          onTap();
        },
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Row(
            children: [
              CircleAvatar(backgroundColor: color, radius: 26, child: Icon(icon, color: Colors.white)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: Theme.of(context).textTheme.titleMedium),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                    ]
                  ],
                ),
              ),
              const Icon(Icons.chevron_right),
            ],
          ),
        ),
      ),
    );
  }
}

// _StatChip removed from UI to simplify dashboard and avoid redundancy with header counters.

class _AnimatedCounter extends StatelessWidget {
  final int value;
  final TextStyle? style;
  const _AnimatedCounter({required this.value, this.style});

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      key: ValueKey(value),
      tween: Tween<double>(begin: 0, end: value.toDouble()),
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      builder: (_, v, __) => Text(v.round().toString(), style: style),
    );
  }
}

class _SlideFadeIn extends StatefulWidget {
  final Widget child;
  final Duration delay;
  const _SlideFadeIn({required this.child, this.delay = const Duration(milliseconds: 0)});

  @override
  State<_SlideFadeIn> createState() => _SlideFadeInState();
}

class _SlideFadeInState extends State<_SlideFadeIn> {
  bool _visible = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(widget.delay, () {
      if (mounted) setState(() => _visible = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedOpacity(
      opacity: _visible ? 1 : 0,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeOutCubic,
      child: AnimatedSlide(
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
        offset: _visible ? Offset.zero : const Offset(0, 0.06),
        child: widget.child,
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final String cta;
  final VoidCallback onTap;
  const _EmptyState({required this.title, required this.subtitle, required this.cta, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Icon(Icons.calendar_today_outlined, size: 56, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 12),
            Text(title, style: Theme.of(context).textTheme.titleMedium, textAlign: TextAlign.center),
            const SizedBox(height: 6),
            Text(subtitle, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Theme.of(context).textTheme.bodySmall?.color), textAlign: TextAlign.center),
            const SizedBox(height: 14),
            ElevatedButton.icon(
              onPressed: () {
                HapticFeedback.lightImpact();
                onTap();
              },
              icon: const Icon(Icons.search),
              label: Text(cta),
            ),
          ],
        ),
      ),
    );
  }
}

class _UpcomingCard extends StatelessWidget {
  final String title;
  final String dateTime;
  final VoidCallback onOpen;
  const _UpcomingCard({required this.title, required this.dateTime, required this.onOpen});

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            const CircleAvatar(radius: 26, child: Icon(Icons.person_outline)),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(dateTime, style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
            ),
            TextButton.icon(onPressed: onOpen, icon: const Icon(Icons.open_in_new), label: const Text('Open')),
          ],
        ),
      ),
    );
  }
}
