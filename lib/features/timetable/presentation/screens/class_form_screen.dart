import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/timetable_model.dart';
import '../../providers/timetable_provider.dart';

class ClassFormScreen extends ConsumerStatefulWidget {
  final TimetableEntry? existing;
  final int? index;

  const ClassFormScreen({super.key, this.existing, this.index});

  @override
  ConsumerState<ClassFormScreen> createState() => _ClassFormScreenState();
}

class _ClassFormScreenState extends ConsumerState<ClassFormScreen> {
  final subjectController = TextEditingController();
  final venueController = TextEditingController();

  String selectedDay = 'Monday';
  TimeOfDay? startTime;
  TimeOfDay? endTime;

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;
    if (existing == null) {
      return;
    }

    subjectController.text = existing.subject;
    venueController.text = existing.venue;
    selectedDay = existing.day;
    startTime = _parseTime(existing.startTime);
    endTime = _parseTime(existing.endTime);
  }

  @override
  void dispose() {
    subjectController.dispose();
    venueController.dispose();
    super.dispose();
  }

  TimeOfDay _parseTime(String value) {
    final parts = value.split(':');
    return TimeOfDay(hour: int.parse(parts[0]), minute: int.parse(parts[1]));
  }

  Future<void> pickTime(bool isStart) async {
    final picked = await showTimePicker(
      context: context,
      initialTime: isStart
          ? (startTime ?? TimeOfDay.now())
          : (endTime ?? TimeOfDay.now()),
    );

    if (picked != null) {
      setState(() {
        if (isStart) {
          startTime = picked;
        } else {
          endTime = picked;
        }
      });
    }
  }

  String format(TimeOfDay value) {
    return '${value.hour.toString().padLeft(2, '0')}:${value.minute.toString().padLeft(2, '0')}';
  }

  Future<void> save() async {
    if (subjectController.text.trim().isEmpty ||
        venueController.text.trim().isEmpty ||
        startTime == null ||
        endTime == null) {
      _error('Please fill all fields');
      return;
    }

    final start = startTime!;
    final end = endTime!;
    final startMinutes = start.hour * 60 + start.minute;
    final endMinutes = end.hour * 60 + end.minute;

    if (endMinutes <= startMinutes) {
      _error('End time must be after start time');
      return;
    }

    final entry = TimetableEntry(
      id: widget.existing?.id,
      subject: subjectController.text.trim(),
      day: selectedDay,
      startTime: format(start),
      endTime: format(end),
      venue: venueController.text.trim(),
    );

    try {
      if (widget.index != null) {
        await ref
            .read(timetableProvider.notifier)
            .updateEntry(widget.index!, entry);
      } else {
        await ref.read(timetableProvider.notifier).addEntry(entry);
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context);
    } catch (error) {
      _error('Failed to save: $error');
    }
  }

  void _error(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      filled: true,
      fillColor: Theme.of(context).colorScheme.surface,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(18),
        borderSide: BorderSide.none,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEditing = widget.existing != null;
    final topContentInset = AppTheme.contentTopInset(context);
    final days = const ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday'];

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Class' : 'Add Class'),
        centerTitle: true,
      ),
      body: Container(
        color: Theme.of(context).scaffoldBackgroundColor,
        child: SafeArea(
          top: false,
          child: ListView(
            padding: EdgeInsets.fromLTRB(16, topContentInset, 16, 24),
            children: [
              Text(
                    'Add a class to your general timetable ',
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.7),
                    ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                      color: Theme.of(
                        context,
                      ).colorScheme.onSurface.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                        color: Theme.of(
                          context,
                        ).colorScheme.onSurface.withValues(alpha: 0.16),
                  ),
                ),
                child: Column(
                  children: [
                    TextField(
                      controller: subjectController,
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _inputDecoration('Subject'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: venueController,
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _inputDecoration('Venue'),
                    ),
                    const SizedBox(height: 16),
                    DropdownButtonFormField<String>(
                      initialValue: selectedDay,
                      dropdownColor: Theme.of(context).scaffoldBackgroundColor,
                          style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _inputDecoration('Day'),
                      items: days
                          .map(
                            (day) => DropdownMenuItem<String>(
                              value: day,
                              child: Text(day),
                            ),
                          )
                          .toList(),
                      onChanged: (value) {
                        if (value == null) {
                          return;
                        }

                        setState(() => selectedDay = value);
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => pickTime(true),
                            icon: const Icon(Icons.play_arrow_outlined),
                            label: Text(
                              startTime == null
                                  ? 'Start Time'
                                  : startTime!.format(context),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: () => pickTime(false),
                            icon: const Icon(Icons.flag_outlined),
                            label: Text(
                              endTime == null
                                  ? 'End Time'
                                  : endTime!.format(context),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: save,
                        icon: const Icon(Icons.check_circle_outline),
                        label: Text(isEditing ? 'Save Changes' : 'Save Class'),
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
