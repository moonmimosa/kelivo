import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/models/assistant.dart';
import '../../../core/services/nianlun/nianlun_client.dart';
import '../../../icons/lucide_adapter.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/ios_date_picker.dart';
import '../../../shared/widgets/ios_form_text_field.dart';
import '../../../shared/widgets/section_card.dart';
import '../services/period_estimate.dart';

class PeriodReminderPage extends StatefulWidget {
  const PeriodReminderPage({super.key, required this.assistant});

  final Assistant assistant;

  @override
  State<PeriodReminderPage> createState() => _PeriodReminderPageState();
}

class _PeriodReminderPageState extends State<PeriodReminderPage> {
  final _note = TextEditingController();
  late final _client = NianlunClient(
    baseUrl: widget.assistant.nianlunBaseUrl,
    token: widget.assistant.nianlunToken,
  );
  late DateTime _wakeAt;
  NianlunPeriodReminder? _saved;
  PeriodEstimate? _estimate;
  bool _busy = false;
  bool _loaded = false;
  String? _status;

  AppLocalizations get _l10n => AppLocalizations.of(context)!;
  String get _windowId => widget.assistant.nianlunWindowId;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _wakeAt = DateTime(now.year, now.month, now.day + 1, 19);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loaded) {
      _loaded = true;
      _note.text = _l10n.periodReminderDefaultNote;
      _run(() async {
        final reminder = await _client.fetchPeriodReminder(_windowId);
        if (!mounted || reminder == null) return;
        _saved = reminder;
        _wakeAt = reminder.wakeAt;
        _note.text = reminder.note;
      });
    }
  }

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  Future<void> _run(Future<void> Function() action, {String? failure}) async {
    if (_busy) return;
    final failureMessage = failure ?? _l10n.periodReminderRequestFailed;
    setState(() {
      _busy = true;
      _status = null;
    });
    try {
      await action();
    } on Exception {
      if (mounted) _status = failureMessage;
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _loadHealth() => _run(() async {
    final now = DateTime.now();
    final estimate = await PeriodEstimate.readFromHealth(now);
    if (!mounted) return;
    _estimate = estimate;
    final next = estimate.nextStart;
    if (next == null) return;
    final suggested = DateTime(next.year, next.month, next.day - 2, 19);
    if (suggested.isAfter(now)) _wakeAt = suggested;
  }, failure: _l10n.periodReminderHealthFailed);

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final today = DateUtils.dateOnly(now);
    final selected = DateUtils.dateOnly(_wakeAt);
    final lastDate = DateTime(now.year + 1, now.month, now.day);
    final day = await showIosDatePicker(
      context,
      firstDate: today,
      lastDate: lastDate,
      initialDate: selected.isBefore(today)
          ? today
          : (selected.isAfter(lastDate) ? lastDate : selected),
      title: _l10n.scheduledTasksDate,
    );
    if (day == null || !mounted) return;
    setState(() {
      _wakeAt = DateTime(
        day.year,
        day.month,
        day.day,
        _wakeAt.hour,
        _wakeAt.minute,
      );
    });
  }

  Future<void> _pickTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_wakeAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      _wakeAt = DateTime(
        _wakeAt.year,
        _wakeAt.month,
        _wakeAt.day,
        time.hour,
        time.minute,
      );
    });
  }

  Future<void> _save() async {
    if (!_wakeAt.isAfter(DateTime.now())) {
      setState(() => _status = _l10n.scheduledTasksFutureDate);
      return;
    }
    final note = _note.text.trim();
    if (note.isEmpty) {
      setState(() => _status = _l10n.periodReminderNoteRequired);
      return;
    }
    await _run(() async {
      final reminder = await _client.savePeriodReminder(
        _windowId,
        wakeAt: _wakeAt,
        note: note,
      );
      if (mounted) _saved = reminder;
    });
  }

  Future<void> _cancel() => _run(() async {
    await _client.cancelPeriodReminder(_windowId);
    if (mounted) _saved = null;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;
    final dates = MaterialLocalizations.of(context);
    final estimate = _estimate;
    final next = estimate?.nextStart;
    final saved = _saved;
    String formattedTime(DateTime value) => dates.formatTimeOfDay(
      TimeOfDay.fromDateTime(value),
      alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l10n.periodReminderTitle)),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SectionCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  TextButton.icon(
                    onPressed: _busy ? null : _loadHealth,
                    icon: const Icon(Lucide.Heart, size: 18),
                    label: Text(l10n.periodReminderReadHealth),
                  ),
                  if (estimate != null)
                    Text(
                      next == null
                          ? l10n.periodReminderNoEstimate
                          : l10n.periodReminderEstimate(
                              dates.formatMediumDate(next),
                            ),
                    ),
                  if (estimate != null && estimate.starts.isNotEmpty)
                    Text(
                      l10n.periodReminderRecorded(
                        estimate.starts.reversed
                            .take(4)
                            .map(dates.formatMediumDate)
                            .join(' · '),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            SectionCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (saved != null)
                    Text(
                      l10n.periodReminderScheduled(
                        dates.formatMediumDate(saved.wakeAt),
                        formattedTime(saved.wakeAt),
                      ),
                    ),
                  Wrap(
                    spacing: 12,
                    children: [
                      TextButton.icon(
                        onPressed: _busy ? null : _pickDate,
                        icon: const Icon(Lucide.Calendar, size: 18),
                        label: Text(dates.formatMediumDate(_wakeAt)),
                      ),
                      TextButton(
                        onPressed: _busy ? null : _pickTime,
                        child: Text(formattedTime(_wakeAt)),
                      ),
                    ],
                  ),
                  IosFormTextField(
                    label: l10n.periodReminderNote,
                    controller: _note,
                    enabled: !_busy,
                    maxLines: 3,
                    inputFormatters: [LengthLimitingTextInputFormatter(200)],
                  ),
                  const SizedBox(height: 12),
                  Text(l10n.periodReminderSharing),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    children: [
                      FilledButton(
                        onPressed: _busy ? null : _save,
                        child: Text(l10n.scheduledTasksSave),
                      ),
                      if (saved != null)
                        TextButton(
                          onPressed: _busy ? null : _cancel,
                          child: Text(l10n.periodReminderRemove),
                        ),
                    ],
                  ),
                  if (_busy) const LinearProgressIndicator(),
                  if (_status case final status?) Text(status),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
