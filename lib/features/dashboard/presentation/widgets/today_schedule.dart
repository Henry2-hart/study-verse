import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../timetable/data/models/timetable_model.dart';
import '../../../timetable/providers/timetable_provider.dart';

class TodaySchedule extends ConsumerStatefulWidget {
  const TodaySchedule({super.key});

  @override
  ConsumerState<TodaySchedule> createState() => _TodayScheduleState();
}

class _TodayScheduleState extends ConsumerState<TodaySchedule> {
  late final PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(viewportFraction: 0.92);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  String getToday() {
    return const [
      'Monday',
      'Tuesday',
      'Wednesday',
      'Thursday',
      'Friday',
      'Saturday',
      'Sunday',
    ][DateTime.now().weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final timetable = ref.watch(timetableProvider);
    final now = DateTime.now();
    final todayEntries = timetable.where((entry) => entry.day == getToday()).toList()
      ..sort(
        (a, b) => _timeForToday(a.startTime).compareTo(_timeForToday(b.startTime)),
      );
    final firstUpcomingIndex = todayEntries.indexWhere(
      (entry) => _timeForToday(entry.endTime).isAfter(now),
    );

    final section = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF6F8FC),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.14 : 0.08),
        ),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.06),
                  blurRadius: 26,
                  offset: const Offset(0, 12),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Stack(
            alignment: Alignment.topCenter,
            children: [
              Column(
                children: [
                  Text(
                    'Today',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: AppTheme.appBarBackground,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.4,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Class Lineup',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 36),
                    child: Text(
                      todayEntries.isEmpty
                          ? 'Nothing is scheduled for today.'
                          : '${todayEntries.length} session${todayEntries.length == 1 ? '' : 's'} on your agenda.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
              Align(
                alignment: Alignment.topRight,
                child: TextButton.icon(
                  onPressed: () => context.push('/timetable'),
                  icon: const Icon(Icons.north_east_rounded, size: 18),
                  label: const Text('Open'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (todayEntries.isEmpty)
            const _ScheduleEmptyState()
          else ...[
            SizedBox(
              height: 214,
              child: PageView.builder(
                controller: _pageController,
                itemCount: todayEntries.length,
                itemBuilder: (context, index) {
                  final entry = todayEntries[index];
                  final tone = _toneForEntry(
                    entry: entry,
                    now: now,
                    firstUpcomingIndex: firstUpcomingIndex,
                    index: index,
                  );
                  return Padding(
                    padding: EdgeInsets.only(right: index == todayEntries.length - 1 ? 0 : 12),
                    child: _ScheduleSlide(
                      entry: entry,
                      tone: tone,
                      onTap: () => context.push('/timetable'),
                    ),
                  );
                },
              ),
            ),
            if (todayEntries.length > 1) ...[
              const SizedBox(height: 16),
              Center(
                child: SmoothPageIndicator(
                  controller: _pageController,
                  count: todayEntries.length,
                  effect: ExpandingDotsEffect(
                    dotHeight: 8,
                    dotWidth: 8,
                    expansionFactor: 3,
                    spacing: 8,
                    dotColor: theme.colorScheme.onSurface.withValues(alpha: 0.18),
                    activeDotColor: AppTheme.appBarBackground,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );

    return section
        .animate()
        .fade(duration: 420.ms, delay: 80.ms)
        .slideY(begin: 0.06, duration: 420.ms, curve: Curves.easeOutCubic);
  }
}

class _ScheduleSlide extends StatelessWidget {
  const _ScheduleSlide({
    required this.entry,
    required this.tone,
    required this.onTap,
  });

  final TimetableEntry entry;
  final _SessionTone tone;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final duration = _timeForToday(entry.endTime).difference(_timeForToday(entry.startTime));
    final colors = _gradientForTone(tone, theme.brightness == Brightness.dark);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(28),
        onTap: onTap,
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(28),
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: colors,
            ),
            boxShadow: [
              BoxShadow(
                color: colors.last.withValues(alpha: 0.24),
                blurRadius: 22,
                offset: const Offset(0, 14),
              ),
            ],
          ),
          child: Stack(
            children: [
              const Positioned(
                top: -44,
                right: -4,
                child: _DecorOrb(size: 120, color: Color(0x22FFFFFF)),
              ),
              const Positioned(
                bottom: -38,
                left: -10,
                child: _DecorOrb(size: 104, color: Color(0x18FFFFFF)),
              ),
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        _SlidePill(
                          icon: _iconForTone(tone),
                          label: _labelForTone(tone),
                        ),
                        const Spacer(),
                        _SlidePill(
                          icon: Icons.timelapse_rounded,
                          label: _formatDuration(duration),
                          subdued: true,
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      entry.subject,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            height: 1.08,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${_formatTime(entry.startTime)} - ${_formatTime(entry.endTime)}',
                      style: theme.textTheme.titleSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      entry.venue.trim().isEmpty ? 'Venue TBA' : entry.venue,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyMedium?.copyWith(
                            color: Colors.white70,
                          ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            tone == _SessionTone.completed
                                ? Icons.check_circle_rounded
                                : Icons.location_on_rounded,
                            color: Colors.white,
                            size: 18,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              tone == _SessionTone.completed
                                  ? 'Completed earlier today'
                                  : 'Tap to view your full timetable and stay oriented.',
                              style: theme.textTheme.bodySmall?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w600,
                                  ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Icon(
                            Icons.arrow_forward_rounded,
                            color: Colors.white70,
                            size: 18,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScheduleEmptyState extends StatelessWidget {
  const _ScheduleEmptyState();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(26),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isDark
              ? const [Color(0xFF131D42), Color(0xFF0A0F2C)]
              : const [Color(0xFFEEF3FF), Color(0xFFF8FBFF)],
        ),
        border: Border.all(
          color: theme.colorScheme.onSurface.withValues(alpha: isDark ? 0.10 : 0.06),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppTheme.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(
              Icons.auto_awesome_rounded,
              color: isDark ? AppTheme.accent : AppTheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No classes today',
            style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'A blank schedule can be useful. Recharge, review, or map out the rest of the week.',
            style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                  height: 1.45,
                ),
          ),
        ],
      ),
    );
  }
}

class _SlidePill extends StatelessWidget {
  const _SlidePill({
    required this.icon,
    required this.label,
    this.subdued = false,
  });

  final IconData icon;
  final String label;
  final bool subdued;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: subdued ? 0.10 : 0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: Colors.white),
          const SizedBox(width: 6),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _DecorOrb extends StatelessWidget {
  const _DecorOrb({required this.size, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: color,
      ),
    );
  }
}

enum _SessionTone { live, next, later, completed }

_SessionTone _toneForEntry({
  required TimetableEntry entry,
  required DateTime now,
  required int firstUpcomingIndex,
  required int index,
}) {
  final start = _timeForToday(entry.startTime);
  final end = _timeForToday(entry.endTime);

  if (now.isAfter(end)) {
    return _SessionTone.completed;
  }
  if ((now.isAtSameMomentAs(start) || now.isAfter(start)) && now.isBefore(end)) {
    return _SessionTone.live;
  }
  if (firstUpcomingIndex == index) {
    return _SessionTone.next;
  }
  return _SessionTone.later;
}

List<Color> _gradientForTone(_SessionTone tone, bool isDark) {
  switch (tone) {
    case _SessionTone.live:
      return isDark
          ? const [Color(0xFF057A73), Color(0xFF0C4A49), Color(0xFF082C2F)]
          : const [Color(0xFF00B59C), Color(0xFF008E7A), Color(0xFF006A63)];
    case _SessionTone.next:
      return isDark
          ? const [Color(0xFF8D5C00), Color(0xFF5E3D0A), Color(0xFF33230C)]
          : const [Color(0xFFFFB020), Color(0xFFFF8F00), Color(0xFFCD6C00)];
    case _SessionTone.later:
      return isDark
          ? const [Color(0xFF18295A), Color(0xFF0D1840), Color(0xFF0A102A)]
          : const [Color(0xFF335CAA), Color(0xFF203F7B), Color(0xFF132A55)];
    case _SessionTone.completed:
      return isDark
          ? const [Color(0xFF273041), Color(0xFF171E2D), Color(0xFF111827)]
          : const [Color(0xFF93A1B8), Color(0xFF6F7D94), Color(0xFF4B5A72)];
  }
}

IconData _iconForTone(_SessionTone tone) {
  switch (tone) {
    case _SessionTone.live:
      return Icons.play_circle_fill_rounded;
    case _SessionTone.next:
      return Icons.flash_on_rounded;
    case _SessionTone.later:
      return Icons.schedule_rounded;
    case _SessionTone.completed:
      return Icons.check_circle_rounded;
  }
}

String _labelForTone(_SessionTone tone) {
  switch (tone) {
    case _SessionTone.live:
      return 'Live now';
    case _SessionTone.next:
      return 'Up next';
    case _SessionTone.later:
      return 'Later today';
    case _SessionTone.completed:
      return 'Done';
  }
}

DateTime _timeForToday(String time) {
  final now = DateTime.now();
  final parts = time.split(':');
  final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return DateTime(now.year, now.month, now.day, hour, minute);
}

String _formatTime(String time) {
  return DateFormat('h:mm a').format(_timeForToday(time));
}

String _formatDuration(Duration duration) {
  final hours = duration.inHours;
  final minutes = duration.inMinutes.remainder(60);
  if (hours <= 0) {
    return '$minutes min';
  }
  if (minutes == 0) {
    return '${hours}h';
  }
  return '${hours}h ${minutes}m';
}
