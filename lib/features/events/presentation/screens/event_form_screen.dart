import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/event_model.dart';
import '../providers/event_provider.dart';

class EventFormScreen extends ConsumerStatefulWidget {
  final EventEntry? existing;
  final int? index;

  const EventFormScreen({super.key, this.existing, this.index});

  @override
  ConsumerState<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends ConsumerState<EventFormScreen> {
  final titleController = TextEditingController();
  final descriptionController = TextEditingController();
  final venueController = TextEditingController();

  DateTime? selectedDate;
  TimeOfDay? selectedTime;

  @override
  void initState() {
    super.initState();

    final existing = widget.existing;
    if (existing == null) {
      return;
    }

    titleController.text = existing.title;
    descriptionController.text = existing.description;
    venueController.text = existing.venue;
    selectedDate = existing.dateTime;
    selectedTime = TimeOfDay(
      hour: existing.dateTime.hour,
      minute: existing.dateTime.minute,
    );
  }

  @override
  void dispose() {
    titleController.dispose();
    descriptionController.dispose();
    venueController.dispose();
    super.dispose();
  }

  Future<void> pickDate() async {
    final picked = await showDatePicker(
      context: context,
      firstDate: DateTime.now(),
      lastDate: DateTime(2100),
      initialDate: selectedDate ?? DateTime.now(),
    );

    if (picked != null) {
      setState(() => selectedDate = picked);
    }
  }

  Future<void> pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: selectedTime ?? TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() => selectedTime = picked);
    }
  }

  Future<void> save() async {
    if (titleController.text.trim().isEmpty ||
        descriptionController.text.trim().isEmpty ||
        venueController.text.trim().isEmpty ||
        selectedDate == null ||
        selectedTime == null) {
      _error('Please fill all fields');
      return;
    }

    final dateTime = DateTime(
      selectedDate!.year,
      selectedDate!.month,
      selectedDate!.day,
      selectedTime!.hour,
      selectedTime!.minute,
    );

    if (dateTime.isBefore(DateTime.now())) {
      _error('Event cannot be in the past');
      return;
    }

    final event = EventEntry(
      id: widget.existing?.id,
      title: titleController.text.trim(),
      dateTime: dateTime,
      description: descriptionController.text.trim(),
      venue: venueController.text.trim(),
    );

    try {
      if (widget.index != null) {
        await ref
            .read(eventProvider.notifier)
            .updateEvent(widget.index!, event);
      } else {
        await ref.read(eventProvider.notifier).addEvent(event);
      }

      if (!mounted) {
        return;
      }

      Navigator.pop(context);
    } catch (_) {
      _error('Failed to save event');
    }
  }

  void _error(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  String formatDate(DateTime? value) {
    if (value == null) {
      return 'Select Date';
    }

    return '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';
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

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Event' : 'Add Event'),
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
                ' Add important events to your calendar so you never miss out on what matters to you',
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
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: titleController,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _inputDecoration('Event Title'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: descriptionController,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      maxLines: 4,
                      decoration: _inputDecoration('Description'),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: venueController,
                      style: TextStyle(color: Theme.of(context).colorScheme.onSurface),
                      decoration: _inputDecoration('Venue'),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: pickDate,
                            icon: const Icon(Icons.calendar_today_outlined),
                            label: Text(formatDate(selectedDate)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: pickTime,
                            icon: const Icon(Icons.access_time_outlined),
                            label: Text(
                              selectedTime == null
                                  ? 'Select Time'
                                  : selectedTime!.format(context),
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
                        label: Text(isEditing ? 'Save Changes' : 'Save Event'),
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
