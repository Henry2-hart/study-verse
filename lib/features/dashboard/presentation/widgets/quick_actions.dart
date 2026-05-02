import 'package:flutter/material.dart';
import 'glass_card.dart';

class QuickActions extends StatelessWidget {
  final VoidCallback onAdd;
  final VoidCallback onOpenTimetable; // ✅ ADD THIS

  const QuickActions({
    super.key,
    required this.onAdd,
    required this.onOpenTimetable,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        /// ADD CLASS
        Expanded(
          child: GlassCard(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onAdd,
              child: Column(
                children: const [
                  Icon(Icons.add_circle, size: 30),
                  SizedBox(height: 8),
                  Text("Quick Event"),
                ],
              ),
            ),
          ),
        ),

        const SizedBox(width: 10),

        /// TIMETABLE (NOW CLICKABLE)
        Expanded(
          child: GlassCard(
            child: InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: onOpenTimetable,
              child: Column(
                children: const [
                  Icon(Icons.calendar_month, size: 30),
                  SizedBox(height: 8),
                  Text("Timetable"),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}