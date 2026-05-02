import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../../features/timetable/providers/timetable_provider.dart';
// Removed unused AppTheme import
import '../../../events/presentation/screens/event_form_screen.dart';
import '../../../timetable/data/models/timetable_model.dart';
import '../widgets/app_drawer.dart';
import '../widgets/header_section.dart';
import '../widgets/next_class_card.dart';
import '../widgets/today_schedule.dart';
import '../widgets/upcoming_events.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  bool _showQuickActions = false;

  @override
  void initState() {
    super.initState();
  }

  void openEvent(BuildContext context) {
    Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => const EventFormScreen()));
  }

  String getToday() {
    return [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][DateTime.now().weekday - 1];
  }

  int timeToMinutes(String time) {
    final parts = time.split(':');
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    return hour * 60 + minute;
  }

  TimetableEntry? getNextClass(List<TimetableEntry> entries) {
    final now = DateTime.now();
    final nowMinutes = now.hour * 60 + now.minute;
    final today = getToday();

    final todayEntries = entries.where((entry) => entry.day == today).toList()
      ..sort(
        (a, b) =>
            timeToMinutes(a.startTime).compareTo(timeToMinutes(b.startTime)),
      );

    for (final entry in todayEntries) {
      if (timeToMinutes(entry.startTime) > nowMinutes) {
        return entry;
      }
    }

    return null;
  }

  @override
  Widget build(BuildContext context) {
    final timetable = ref.watch(timetableProvider);
    final nextClass = getNextClass(timetable);
    return Scaffold(
      extendBodyBehindAppBar: false,
      drawer: const AppDrawer(),
      appBar: AppBar(title: const Text('Home'), centerTitle: true),
        body: Container(
          color: Theme.of(context).scaffoldBackgroundColor,
          child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
            child: ListView(
              physics: const BouncingScrollPhysics(),
              children: [
                const HeaderSection(),
                const SizedBox(height: 20),
                NextClassCard(nextClass: nextClass),
                const SizedBox(height: 20),
                const TodaySchedule(),
                const SizedBox(height: 20),
                const UpcomingEvents(),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (_showQuickActions) ...[
            _QuickActionButton(
              label: 'General Timetable',
              icon: Icons.schedule,
              onPressed: () {
                setState(() => _showQuickActions = false);
                context.push('/timetable');
              },
            ),
            const SizedBox(height: 12),
            _QuickActionButton(
              label: 'Add Event',
              icon: Icons.event,
              onPressed: () {
                setState(() => _showQuickActions = false);
                openEvent(context);
              },
            ),
            const SizedBox(height: 12),
          ],
          FloatingActionButton(
            backgroundColor:
                Theme.of(context).appBarTheme.backgroundColor ??
                Theme.of(context).floatingActionButtonTheme.backgroundColor,
            foregroundColor:
                Theme.of(context).appBarTheme.foregroundColor ??
                Theme.of(context).floatingActionButtonTheme.foregroundColor,
            elevation: 0,
            onPressed: () {
              setState(() => _showQuickActions = !_showQuickActions);
            },
            child: Icon(_showQuickActions ? Icons.close : Icons.add),
          ),
        ],
      ),
    );
  }
}

class _QuickActionButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final VoidCallback onPressed;

  const _QuickActionButton({
    required this.label,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
                  color: Theme.of(
                    context,
                  ).colorScheme.onSurface.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            label,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Theme.of(context).colorScheme.onSurface, fontSize: 12),
          ),
        ),
        const SizedBox(width: 8),
        FloatingActionButton.small(
          backgroundColor:
              Theme.of(context).appBarTheme.backgroundColor ??
              Theme.of(context).floatingActionButtonTheme.backgroundColor,
          foregroundColor:
              Theme.of(context).appBarTheme.foregroundColor ??
              Theme.of(context).floatingActionButtonTheme.foregroundColor,
          elevation: 2,
          onPressed: onPressed,
          child: Icon(icon),
        ),
      ],
    );
  }
}
