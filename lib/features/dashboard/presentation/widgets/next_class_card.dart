import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:intl/intl.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../timetable/data/models/timetable_model.dart';

class NextClassCard extends StatelessWidget {
  const NextClassCard({super.key, required this.nextClass});

  final TimetableEntry? nextClass;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final card = SizedBox(
      width: double.infinity,
      height: 268,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(30),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: isDark
                ? const [
                    Color(0xFF11214D),
                    Color(0xFF0A0F2C),
                    Color(0xFF0C5961),
                  ]
                : const [
                    Color(0xFF0A0F2C),
                    Color(0xFF214E94),
                    Color(0xFFFF8F00),
                  ],
          ),
          boxShadow: [
            BoxShadow(
              color: (isDark ? Colors.black : AppTheme.primary).withValues(
                alpha: isDark ? 0.28 : 0.18,
              ),
              blurRadius: 28,
              offset: const Offset(0, 18),
            ),
          ],
        ),
        child: Stack(
          children: [
            const Positioned(
              top: -48,
              right: -10,
              child: _GlowOrb(
                size: 150,
                color: Color(0x33FFFFFF),
              ),
            ),
            const Positioned(
              bottom: -54,
              left: -24,
              child: _GlowOrb(
                size: 128,
                color: Color(0x1FFFFFFF),
              ),
            ),
            Positioned(
              right: 22,
              bottom: 22,
              child: Container(
                width: 74,
                height: 74,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(22),
                  color: Colors.white.withValues(alpha: 0.08),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                child: const Icon(
                  Icons.school_rounded,
                  color: Colors.white70,
                  size: 32,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(22),
              child: nextClass == null
                  ? const _EmptyNextClassState()
                  : _NextClassContent(entry: nextClass!),
            ),
          ],
        ),
      ),
    );

    return card
        .animate()
        .fade(duration: 420.ms)
        .slideY(begin: 0.08, duration: 420.ms, curve: Curves.easeOutCubic);
  }
}

class _NextClassContent extends StatelessWidget {
  const _NextClassContent({required this.entry});

  final TimetableEntry entry;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final start = _dateTimeForToday(entry.startTime);
    final end = _dateTimeForToday(entry.endTime);
    final minutesUntilStart = start.difference(now).inMinutes;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const _HeroPill(
              icon: Icons.bolt_rounded,
              label: 'Today\'s Next Session',
            ),
            const Spacer(),
            _HeroPill(
              icon: Icons.calendar_today_rounded,
              label: DateFormat('EEE').format(start),
              subdued: true,
            ),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          entry.subject,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.05,
              ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [
            _MetaChip(
              icon: Icons.schedule_rounded,
              label:
                  '${_formatTime(entry.startTime)} - ${_formatTime(entry.endTime)}',
            ),
            _MetaChip(
              icon: Icons.place_rounded,
              label: entry.venue.trim().isEmpty ? 'Venue TBA' : entry.venue,
            ),
            _MetaChip(
              icon: Icons.timelapse_rounded,
              label: _formatDuration(end.difference(start)),
            ),
          ],
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.notifications_active_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _countdownLabel(minutesUntilStart),
                      style: Theme.of(context).textTheme.titleSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      'Stay ready for ${entry.subject} and head to class on time.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Colors.white70,
                            height: 1.35,
                          ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _EmptyNextClassState extends StatelessWidget {
  const _EmptyNextClassState();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const _HeroPill(
          icon: Icons.class_,
          label: 'Next Class',
        ),
        const SizedBox(height: 18),
        Text(
          'You are free for the rest of today.',
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.5,
                height: 1.05,
              ),
        ),
        const SizedBox(height: 10),
        Text(
          'Use this breathing room to review your notes, catch up on reading, or add tomorrow\'s priorities.',
          style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: Colors.white70,
                height: 1.45,
              ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: const Icon(
                  Icons.auto_awesome_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  'A quiet schedule can be a strength. Plan ahead while you have the space.',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Colors.white70,
                        height: 1.4,
                      ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({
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
        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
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
                  letterSpacing: 0.1,
                ),
          ),
        ],
      ),
    );
  }
}

class _MetaChip extends StatelessWidget {
  const _MetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: Colors.white70),
          const SizedBox(width: 8),
          Text(
            label,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
          ),
        ],
      ),
    );
  }
}

class _GlowOrb extends StatelessWidget {
  const _GlowOrb({required this.size, required this.color});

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

DateTime _dateTimeForToday(String time) {
  final now = DateTime.now();
  final parts = time.split(':');
  final hour = parts.isNotEmpty ? int.tryParse(parts[0]) ?? 0 : 0;
  final minute = parts.length > 1 ? int.tryParse(parts[1]) ?? 0 : 0;
  return DateTime(now.year, now.month, now.day, hour, minute);
}

String _formatTime(String time) {
  return DateFormat('h:mm a').format(_dateTimeForToday(time));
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

String _countdownLabel(int minutesUntilStart) {
  if (minutesUntilStart <= 0) {
    return 'Starting now';
  }
  if (minutesUntilStart < 60) {
    return 'Starts in $minutesUntilStart min';
  }
  final hours = minutesUntilStart ~/ 60;
  final minutes = minutesUntilStart % 60;
  if (minutes == 0) {
    return 'Starts in ${hours}h';
  }
  return 'Starts in ${hours}h ${minutes}m';
}
