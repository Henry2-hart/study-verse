import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:smooth_page_indicator/smooth_page_indicator.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../events/data/models/event_model.dart';
import '../../../events/presentation/providers/event_provider.dart';

class UpcomingEvents extends ConsumerStatefulWidget {
  const UpcomingEvents({super.key});

  @override
  ConsumerState<UpcomingEvents> createState() => _UpcomingEventsState();
}

class _UpcomingEventsState extends ConsumerState<UpcomingEvents> {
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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final now = DateTime.now();
    final upcoming = ref
        .watch(eventProvider)
        .where((event) => event.dateTime.isAfter(now))
        .toList()
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));

    final section = Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? Colors.white.withValues(alpha: 0.04) : const Color(0xFFF7F8FC),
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
          Center(
            child: Text(
              'Ahead of You',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge?.copyWith(
                color: AppTheme.accent,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.4,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: Text(
              'Upcoming Events',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w800,
                letterSpacing: -0.3,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Text(
              upcoming.isEmpty
                  ? 'No future events have been added yet.'
                  : '${upcoming.length} event${upcoming.length == 1 ? '' : 's'} coming up. Stay ahead of the calendar.',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurface.withValues(alpha: 0.68),
                height: 1.35,
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (upcoming.isEmpty)
            const _UpcomingEventsEmptyState()
          else ...[
            SizedBox(
              height: 236,
              child: PageView.builder(
                controller: _pageController,
                itemCount: upcoming.length,
                itemBuilder: (context, index) {
                  final event = upcoming[index];
                  return Padding(
                    padding: EdgeInsets.only(right: index == upcoming.length - 1 ? 0 : 12),
                    child: _EventSlide(
                      event: event,
                      paletteIndex: index,
                    ),
                  );
                },
              ),
            ),
            if (upcoming.length > 1) ...[
              const SizedBox(height: 16),
              Center(
                child: SmoothPageIndicator(
                  controller: _pageController,
                  count: upcoming.length,
                  effect: ExpandingDotsEffect(
                    dotHeight: 8,
                    dotWidth: 8,
                    expansionFactor: 3,
                    spacing: 8,
                    dotColor: theme.colorScheme.onSurface.withValues(alpha: 0.18),
                    activeDotColor: AppTheme.accent,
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
        .fade(duration: 420.ms, delay: 140.ms)
        .slideY(begin: 0.06, duration: 420.ms, curve: Curves.easeOutCubic);
  }
}

class _EventSlide extends StatelessWidget {
  const _EventSlide({
    required this.event,
    required this.paletteIndex,
  });

  final EventEntry event;
  final int paletteIndex;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _eventPalette(paletteIndex, theme.brightness == Brightness.dark);

    return Container(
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
            blurRadius: 24,
            offset: const Offset(0, 14),
          ),
        ],
      ),
      child: Stack(
        children: [
          const Positioned(
            top: -42,
            right: -8,
            child: _EventOrb(size: 126, color: Color(0x1FFFFFFF)),
          ),
          const Positioned(
            bottom: -46,
            left: -8,
            child: _EventOrb(size: 112, color: Color(0x18FFFFFF)),
          ),
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _EventPill(
                            icon: Icons.auto_awesome_rounded,
                            label: _relativeLabel(event.dateTime),
                          ),
                          _EventPill(
                            icon: Icons.timelapse_rounded,
                            label: _countdownLabel(event.dateTime),
                            subdued: true,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            DateFormat('d').format(event.dateTime),
                            style: theme.textTheme.headlineSmall?.copyWith(
                                  color: Colors.white,
                                  fontWeight: FontWeight.w800,
                                  height: 1,
                                ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            DateFormat('MMM').format(event.dateTime).toUpperCase(),
                            style: theme.textTheme.labelSmall?.copyWith(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w700,
                                  letterSpacing: 0.8,
                                ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  event.title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.headlineSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        height: 1.08,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  _eventDescription(event),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                        color: Colors.white70,
                        height: 1.45,
                      ),
                ),
                const Spacer(),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    _EventMetaChip(
                      icon: Icons.schedule_rounded,
                      label:
                          '${DateFormat('EEE, MMM d').format(event.dateTime)} | ${DateFormat('h:mm a').format(event.dateTime)}',
                    ),
                    _EventMetaChip(
                      icon: Icons.place_rounded,
                      label:
                          event.venue.trim().isEmpty ? 'Venue TBA' : event.venue,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _UpcomingEventsEmptyState extends StatelessWidget {
  const _UpcomingEventsEmptyState();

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
              ? const [Color(0xFF132334), Color(0xFF0A0F2C)]
              : const [Color(0xFFEAFBF6), Color(0xFFF8FFFC)],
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
              Icons.event_available_rounded,
              color: isDark ? AppTheme.accent : AppTheme.primary,
            ),
          ),
          const SizedBox(height: 16),
          Text(
            'No upcoming events yet',
            style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
          ),
          const SizedBox(height: 8),
          Text(
            'Once you add deadlines, meetups, or personal milestones, they will appear here in a swipeable spotlight.',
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

class _EventPill extends StatelessWidget {
  const _EventPill({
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

class _EventMetaChip extends StatelessWidget {
  const _EventMetaChip({required this.icon, required this.label});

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
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: Text(
              label,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w600,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}

class _EventOrb extends StatelessWidget {
  const _EventOrb({required this.size, required this.color});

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

List<Color> _eventPalette(int index, bool isDark) {
  final palettes = isDark
      ? <List<Color>>[
          const [Color(0xFF173B73), Color(0xFF10254B), Color(0xFF0A0F2C)],
          const [Color(0xFF6A3E00), Color(0xFF4A2A08), Color(0xFF2A1A08)],
          const [Color(0xFF0D5D58), Color(0xFF0A3F42), Color(0xFF09252A)],
        ]
      : <List<Color>>[
          const [Color(0xFF335CAA), Color(0xFF203F7B), Color(0xFF132A55)],
          const [Color(0xFFFFB020), Color(0xFFFF8F00), Color(0xFFCD6C00)],
          const [Color(0xFF00B59C), Color(0xFF008E7A), Color(0xFF006A63)],
        ];
  return palettes[index % palettes.length];
}

String _relativeLabel(DateTime eventTime) {
  final now = DateTime.now();
  final today = DateUtils.dateOnly(now);
  final tomorrow = today.add(const Duration(days: 1));
  final eventDate = DateUtils.dateOnly(eventTime);

  if (eventDate == today) {
    return 'Today';
  }
  if (eventDate == tomorrow) {
    return 'Tomorrow';
  }

  final days = eventDate.difference(today).inDays;
  if (days < 7) {
    return 'In $days days';
  }

  return DateFormat('EEE').format(eventTime);
}

String _countdownLabel(DateTime eventTime) {
  final diff = eventTime.difference(DateTime.now());
  if (diff.inDays >= 1) {
    final days = diff.inDays;
    return days == 1 ? '1 day left' : '$days days left';
  }
  if (diff.inHours >= 1) {
    final hours = diff.inHours;
    return hours == 1 ? '1 hour left' : '$hours hours left';
  }
  final minutes = diff.inMinutes.clamp(0, 59);
  return minutes == 1 ? '1 min left' : '$minutes min left';
}

String _eventDescription(EventEntry event) {
  final description = event.description.trim();
  if (description.isNotEmpty) {
    return description;
  }

  final venue = event.venue.trim();
  if (venue.isNotEmpty) {
    return 'Scheduled at $venue. Keep the slot protected so you can show up prepared.';
  }

  return 'Keep this event on your radar and plan your day so it lands smoothly.';
}
