import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/reminders_controller.dart';
import '../domain/assistant_reminder.dart';
import '../domain/reminder_proposal.dart';

class RemindersScreen extends ConsumerStatefulWidget {
  const RemindersScreen({super.key});

  @override
  ConsumerState<RemindersScreen> createState() => _RemindersScreenState();
}

class _RemindersScreenState extends ConsumerState<RemindersScreen> {
  final _controller = TextEditingController();
  DateTime? _selectedDueAt;
  bool _isSaving = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reminders = ref.watch(remindersProvider);
    return Column(
      children: [
        const _PageHeader(title: 'Smart reminders', eyebrow: 'FOLLOW-THROUGH'),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 12),
          child: Align(
            alignment: Alignment.centerRight,
            child: OutlinedButton.icon(
              onPressed: _isSaving ? null : _extractFromTranscript,
              icon: const Icon(Icons.auto_awesome_outlined),
              label: const Text('Extract from text'),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 4, 18, 4),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _add(),
                  enabled: !_isSaving,
                  decoration: InputDecoration(
                    hintText: 'Add a reminder',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 13,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 4),
              IconButton(
                tooltip: 'Set due date',
                onPressed: _isSaving ? null : _pickDueDate,
                icon: Icon(
                  _selectedDueAt == null
                      ? Icons.event_outlined
                      : Icons.event_available_outlined,
                ),
              ),
              IconButton.filled(
                tooltip: 'Add reminder',
                onPressed: _isSaving ? null : _add,
                style: IconButton.styleFrom(
                  backgroundColor: const Color(0xFF47765E),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(Icons.add_rounded),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  _selectedDueAt == null
                      ? 'Due date is optional'
                      : 'Due ${_formatDueAt(context, _selectedDueAt)}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ),
              if (_selectedDueAt != null)
                IconButton(
                  tooltip: 'Clear due date',
                  visualDensity: VisualDensity.compact,
                  onPressed: () => setState(() => _selectedDueAt = null),
                  icon: const Icon(Icons.close_rounded, size: 18),
                ),
            ],
          ),
        ),
        Expanded(
          child: reminders.when(
            data: (items) => items.isEmpty
                ? const Center(child: Text('Nothing on your list yet.'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final reminder = items[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        onTap: () => _edit(reminder),
                        leading: Checkbox(
                          value: reminder.done,
                          onChanged: (_) => _toggle(reminder),
                          activeColor: const Color(0xFF47765E),
                        ),
                        title: Text(
                          reminder.title,
                          style: TextStyle(
                            decoration: reminder.done
                                ? TextDecoration.lineThrough
                                : null,
                            color: reminder.done
                                ? const Color(0xFF7E8985)
                                : const Color(0xFF182A2A),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(_formatDueAt(context, reminder.dueAt)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              tooltip: 'Edit reminder',
                              onPressed: () => _edit(reminder),
                              icon: const Icon(Icons.edit_outlined),
                            ),
                            IconButton(
                              tooltip: 'Delete reminder',
                              onPressed: () => _delete(reminder),
                              icon: const Icon(Icons.delete_outline_rounded),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
            error: (error, stackTrace) => Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('Reminders could not be loaded.'),
                  TextButton(
                    onPressed: () => ref.invalidate(remindersProvider),
                    child: const Text('Try again'),
                  ),
                ],
              ),
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
          ),
        ),
      ],
    );
  }

  Future<void> _add() async {
    final title = _controller.text.trim();
    if (title.isEmpty || _isSaving) return;
    final dueAt = _selectedDueAt;
    setState(() => _isSaving = true);
    try {
      final notificationsEnabled = await ref
          .read(remindersProvider.notifier)
          .add(title, dueAt: dueAt);
      if (!mounted) return;
      _controller.clear();
      setState(() => _selectedDueAt = null);
      if (dueAt != null && !notificationsEnabled) {
        _showNotificationUnavailable();
      }
    } on Exception {
      if (mounted) {
        _showMessage('Could not save this reminder. Please try again.');
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _pickDueDate() async {
    final dueAt = await _pickDateTime(
      context,
      _selectedDueAt,
      allowPast: false,
    );
    if (dueAt != null && mounted) setState(() => _selectedDueAt = dueAt);
  }

  Future<void> _extractFromTranscript() async {
    final proposals = await showDialog<List<ReminderProposal>>(
      context: context,
      builder: (context) => const _TranscriptReminderDialog(),
    );
    if (proposals == null || proposals.isEmpty || !mounted) return;

    setState(() => _isSaving = true);
    try {
      final notificationsEnabled = await ref
          .read(remindersProvider.notifier)
          .addProposals(proposals);
      if (!mounted) return;
      if (!notificationsEnabled &&
          proposals.any(
            (proposal) =>
                proposal.dueAt != null &&
                proposal.dueAt!.isAfter(DateTime.now()),
          )) {
        _showNotificationUnavailable();
      }
    } on Exception {
      if (mounted) {
        _showMessage(
          'Could not save the selected reminders. Please try again.',
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _edit(AssistantReminder reminder) async {
    final edited = await showDialog<AssistantReminder>(
      context: context,
      builder: (context) => _ReminderEditorDialog(reminder: reminder),
    );
    if (edited == null || !mounted) return;

    try {
      final notificationsEnabled = await ref
          .read(remindersProvider.notifier)
          .editReminder(edited);
      if (!notificationsEnabled && edited.dueAt != null && !edited.done) {
        _showNotificationUnavailable();
      }
    } on Exception {
      if (mounted) {
        _showMessage('Could not update this reminder. Please try again.');
      }
    }
  }

  Future<void> _toggle(AssistantReminder reminder) async {
    try {
      final notificationsEnabled = await ref
          .read(remindersProvider.notifier)
          .toggle(reminder);
      if (!notificationsEnabled && reminder.done && reminder.dueAt != null) {
        _showNotificationUnavailable();
      }
    } on Exception {
      if (mounted) {
        _showMessage('Could not update this reminder. Please try again.');
      }
    }
  }

  Future<void> _delete(AssistantReminder reminder) async {
    try {
      await ref.read(remindersProvider.notifier).delete(reminder.id);
    } on Exception {
      if (mounted) {
        _showMessage('Could not delete this reminder. Please try again.');
      }
    }
  }

  void _showNotificationUnavailable() {
    _showMessage(
      'Reminder saved, but notifications are off. Enable them in system settings to receive alerts.',
    );
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }
}

class _TranscriptReminderDialog extends ConsumerStatefulWidget {
  const _TranscriptReminderDialog();

  @override
  ConsumerState<_TranscriptReminderDialog> createState() =>
      _TranscriptReminderDialogState();
}

class _TranscriptReminderDialogState
    extends ConsumerState<_TranscriptReminderDialog> {
  final _transcriptController = TextEditingController();
  final List<_ReminderProposalDraft> _proposals = [];
  String _language = 'auto';
  String? _error;
  bool _isExtracting = false;

  int get _selectedCount =>
      _proposals.where((proposal) => proposal.selected).length;

  @override
  void dispose() {
    _transcriptController.dispose();
    for (final proposal in _proposals) {
      proposal.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog.fullscreen(
    child: Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: 'Close transcript review',
          onPressed: () => Navigator.pop(context),
          icon: const Icon(Icons.close_rounded),
        ),
        title: const Text('Review reminder drafts'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: const [
                    ButtonSegment(value: 'auto', label: Text('Auto')),
                    ButtonSegment(value: 'en', label: Text('English')),
                    ButtonSegment(value: 'ta', label: Text('தமிழ்')),
                  ],
                  selected: {_language},
                  onSelectionChanged: _isExtracting
                      ? null
                      : (selection) =>
                            setState(() => _language = selection.first),
                ),
                const SizedBox(height: 12),
                TextField(
                  key: const ValueKey('transcript-input'),
                  controller: _transcriptController,
                  minLines: 3,
                  maxLines: 5,
                  enabled: !_isExtracting,
                  decoration: InputDecoration(
                    hintText: 'Paste notes or a transcript here',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: _isExtracting ? null : _extract,
                    icon: _isExtracting
                        ? const SizedBox.square(
                            dimension: 16,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.auto_awesome_rounded),
                    label: Text(_isExtracting ? 'Finding…' : 'Find reminders'),
                  ),
                ),
                if (_error case final error?)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: Text(
                      error,
                      style: const TextStyle(color: Color(0xFFB6402D)),
                    ),
                  ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: _proposals.isEmpty
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(24),
                      child: Text(
                        'Extracted items appear here for review. Nothing is saved until you choose Save.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(18, 8, 18, 16),
                    itemCount: _proposals.length,
                    separatorBuilder: (_, _) => const Divider(height: 1),
                    itemBuilder: (context, index) {
                      final proposal = _proposals[index];
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: Checkbox(
                          value: proposal.selected,
                          onChanged: (selected) => setState(
                            () => proposal.selected = selected ?? false,
                          ),
                        ),
                        title: TextField(
                          key: ValueKey('proposal-title-$index'),
                          controller: proposal.titleController,
                          decoration: const InputDecoration(
                            hintText: 'Reminder title',
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                        subtitle: Text(_formatDueAt(context, proposal.dueAt)),
                        trailing: IconButton(
                          tooltip: proposal.dueAt == null
                              ? 'Add due date'
                              : 'Edit due date',
                          onPressed: () => _editDueAt(proposal),
                          icon: const Icon(Icons.event_outlined),
                        ),
                      );
                    },
                  ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 14),
              child: Row(
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Cancel'),
                  ),
                  const Spacer(),
                  FilledButton(
                    onPressed: _selectedCount == 0 ? null : _saveSelected,
                    child: Text('Save selected ($_selectedCount)'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _extract() async {
    final text = _transcriptController.text.trim();
    if (text.length < 3) {
      setState(() => _error = 'Enter a longer note or transcript first.');
      return;
    }
    setState(() {
      _isExtracting = true;
      _error = null;
    });
    try {
      final repository = ref.read(transcriptExtractionRepositoryProvider);
      final timeZone = await repository.getDeviceTimeZone();
      final proposals = await repository.extract(
        text: text,
        language: _language,
        timeZone: timeZone,
      );
      if (!mounted) return;
      for (final proposal in _proposals) {
        proposal.dispose();
      }
      setState(() {
        _proposals
          ..clear()
          ..addAll(proposals.map(_ReminderProposalDraft.new));
        if (proposals.isEmpty) {
          _error = 'No clear follow-up reminders were found in that text.';
        }
      });
    } on Exception catch (exception) {
      if (mounted) setState(() => _error = exception.toString());
    } finally {
      if (mounted) setState(() => _isExtracting = false);
    }
  }

  Future<void> _editDueAt(_ReminderProposalDraft proposal) async {
    final dueAt = await _pickDateTime(
      context,
      proposal.dueAt,
      allowPast: false,
    );
    if (dueAt != null && mounted) setState(() => proposal.dueAt = dueAt);
  }

  void _saveSelected() {
    final selected = _proposals
        .where(
          (proposal) =>
              proposal.selected &&
              proposal.titleController.text.trim().isNotEmpty,
        )
        .map(
          (proposal) => ReminderProposal(
            title: proposal.titleController.text.trim(),
            dueAt: proposal.dueAt,
          ),
        )
        .toList(growable: false);
    if (selected.isNotEmpty) Navigator.pop(context, selected);
  }
}

class _ReminderProposalDraft {
  _ReminderProposalDraft(ReminderProposal proposal)
    : titleController = TextEditingController(text: proposal.title),
      dueAt = proposal.dueAt;

  final TextEditingController titleController;
  DateTime? dueAt;
  bool selected = true;

  void dispose() => titleController.dispose();
}

class _ReminderEditorDialog extends StatefulWidget {
  const _ReminderEditorDialog({required this.reminder});

  final AssistantReminder reminder;

  @override
  State<_ReminderEditorDialog> createState() => _ReminderEditorDialogState();
}

class _ReminderEditorDialogState extends State<_ReminderEditorDialog> {
  late final TextEditingController _titleController = TextEditingController(
    text: widget.reminder.title,
  );
  late DateTime? _dueAt = widget.reminder.dueAt;

  @override
  void dispose() {
    _titleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Edit reminder'),
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _titleController,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Reminder'),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _chooseDueAt,
          icon: const Icon(Icons.event_outlined),
          label: Text(
            _dueAt == null ? 'Add due date' : _formatDueAt(context, _dueAt),
          ),
        ),
        if (_dueAt != null)
          TextButton.icon(
            onPressed: () => setState(() => _dueAt = null),
            icon: const Icon(Icons.close_rounded),
            label: const Text('Remove due date'),
          ),
      ],
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancel'),
      ),
      FilledButton(
        onPressed: () {
          final title = _titleController.text.trim();
          if (title.isEmpty) return;
          Navigator.pop(
            context,
            widget.reminder.copyWith(
              title: title,
              dueAt: _dueAt,
              clearDueAt: _dueAt == null,
            ),
          );
        },
        child: const Text('Save'),
      ),
    ],
  );

  Future<void> _chooseDueAt() async {
    final dueAt = await _pickDateTime(context, _dueAt, allowPast: true);
    if (dueAt != null && mounted) setState(() => _dueAt = dueAt);
  }
}

Future<DateTime?> _pickDateTime(
  BuildContext context,
  DateTime? current, {
  required bool allowPast,
}) async {
  final now = DateTime.now();
  final firstDate = allowPast ? DateTime(2000) : DateUtils.dateOnly(now);
  final lastDate = DateTime(now.year + 10);
  var initialDate = current ?? now;
  if (initialDate.isBefore(firstDate)) initialDate = firstDate;
  if (initialDate.isAfter(lastDate)) initialDate = lastDate;

  final date = await showDatePicker(
    context: context,
    initialDate: initialDate,
    firstDate: firstDate,
    lastDate: lastDate,
  );
  if (date == null || !context.mounted) return null;

  final time = await showTimePicker(
    context: context,
    initialTime: current == null
        ? TimeOfDay.fromDateTime(now.add(const Duration(hours: 1)))
        : TimeOfDay.fromDateTime(current),
  );
  if (time == null) return null;
  return DateTime(date.year, date.month, date.day, time.hour, time.minute);
}

String _formatDueAt(BuildContext context, DateTime? dueAt) {
  if (dueAt == null) return 'No due date';
  final localizations = MaterialLocalizations.of(context);
  return '${localizations.formatMediumDate(dueAt)} · '
      '${localizations.formatTimeOfDay(TimeOfDay.fromDateTime(dueAt))}';
}

class _PageHeader extends StatelessWidget {
  const _PageHeader({required this.title, required this.eyebrow});

  final String title;
  final String eyebrow;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 24, 20, 20),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow,
          style: const TextStyle(
            color: Color(0xFFB6402D),
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.5,
          ),
        ),
        const SizedBox(height: 7),
        Text(title, style: Theme.of(context).textTheme.headlineMedium),
      ],
    ),
  );
}
