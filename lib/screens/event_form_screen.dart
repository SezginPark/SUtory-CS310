import 'package:flutter/material.dart';

import '../models/community.dart';
import '../state/app_state.dart';
import '../state/app_state_scope.dart';
import '../theme/app_spacing.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';
import '../utils/validators.dart';
import '../widgets/app_buttons.dart';
import '../widgets/labeled_text_field.dart';
import '../widgets/responsive_center.dart';

/// Form where a club admin adds an event: title, place, date and time.
/// Opened with the "+" button on the Events tab of an official club.
class EventFormScreen extends StatefulWidget {
  const EventFormScreen({super.key, required this.communityId});

  final String communityId;

  @override
  State<EventFormScreen> createState() => _EventFormScreenState();
}

class _EventFormScreenState extends State<EventFormScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _placeController = TextEditingController();
  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  DateTime? _date;
  TimeOfDay? _time;

  /// Date and time together, or null until both are picked.
  DateTime? get _startsAt {
    if (_date == null || _time == null) return null;
    return DateTime(
      _date!.year,
      _date!.month,
      _date!.day,
      _time!.hour,
      _time!.minute,
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _placeController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final DateTime today = DateUtils.dateOnly(DateTime.now());
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _date ?? today.add(const Duration(days: 1)),
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _pickTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _time ?? const TimeOfDay(hour: 18, minute: 0),
    );
    if (picked != null) setState(() => _time = picked);
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }
    final AppState state = AppStateScope.read(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    state.addEvent(
      communityId: widget.communityId,
      title: _titleController.text,
      place: _placeController.text,
      startsAt: _startsAt!,
    );
    Navigator.of(context).pop();
    messenger.showSnackBar(const SnackBar(content: Text('Event created')));
  }

  @override
  Widget build(BuildContext context) {
    final Community? community = AppStateScope.of(
      context,
    ).communityById(widget.communityId);

    return Scaffold(
      appBar: AppBar(title: const Text('New Event')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: AppSpacing.screen,
          child: ResponsiveCenter(
            child: Form(
              key: _formKey,
              autovalidateMode: _autovalidateMode,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  if (community != null) ...<Widget>[
                    Text(
                      'Members of ${community.displayName} will see it in '
                      'the Events tab.',
                      style: context.text.bodyMuted,
                    ),
                    const SizedBox(height: AppSpacing.lg),
                  ],
                  LabeledTextField(
                    label: 'Title',
                    controller: _titleController,
                    hintText: 'e.g. Intro to Arduino workshop',
                    textInputAction: TextInputAction.next,
                    validator: Validators.eventTitle,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  LabeledTextField(
                    label: 'Place',
                    controller: _placeController,
                    hintText: 'e.g. FENS L062',
                    textInputAction: TextInputAction.done,
                    validator: Validators.eventPlace,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  Text('When', style: context.text.label),
                  const SizedBox(height: AppSpacing.xs),
                  FormField<DateTime>(
                    validator: (_) => Validators.eventTime(_startsAt),
                    builder: (FormFieldState<DateTime> field) {
                      return _WhenPicker(
                        date: _date,
                        time: _time,
                        errorText: field.errorText,
                        onPickDate: () async {
                          await _pickDate();
                          field.didChange(_startsAt);
                        },
                        onPickTime: () async {
                          await _pickTime();
                          field.didChange(_startsAt);
                        },
                      );
                    },
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  PrimaryButton(label: 'Create event', onPressed: _submit),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Date and time buttons side by side, with the error under them.
class _WhenPicker extends StatelessWidget {
  const _WhenPicker({
    required this.date,
    required this.time,
    required this.errorText,
    required this.onPickDate,
    required this.onPickTime,
  });

  final DateTime? date;
  final TimeOfDay? time;
  final String? errorText;
  final VoidCallback onPickDate;
  final VoidCallback onPickTime;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: _PickerTile(
                icon: Icons.calendar_today_outlined,
                text: date == null
                    ? 'Pick a date'
                    : Formatters.weekdayDate(date!),
                isEmpty: date == null,
                onTap: onPickDate,
              ),
            ),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: _PickerTile(
                icon: Icons.schedule_rounded,
                text: time == null
                    ? 'Pick a time'
                    : MaterialLocalizations.of(
                        context,
                      ).formatTimeOfDay(time!, alwaysUse24HourFormat: true),
                isEmpty: time == null,
                onTap: onPickTime,
              ),
            ),
          ],
        ),
        if (errorText != null) ...<Widget>[
          const SizedBox(height: 6),
          // Same inset as the error text of the text fields above.
          Padding(
            padding: const EdgeInsets.only(left: AppSpacing.lg + 4),
            child: Text(errorText!, style: context.text.error),
          ),
        ],
      ],
    );
  }
}

/// Filled box that looks like the text fields and opens a picker.
class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.text,
    required this.isEmpty,
    required this.onTap,
  });

  final IconData icon;
  final String text;
  final bool isEmpty;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final AppPalette p = context.palette;
    return Material(
      color: p.surfaceMuted,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        borderRadius: BorderRadius.circular(AppRadius.md),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 14,
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 18, color: p.textSecondary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  text,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: isEmpty ? context.text.bodyMuted : context.text.body,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
