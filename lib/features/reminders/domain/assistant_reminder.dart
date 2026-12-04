class AssistantReminder {
  const AssistantReminder({
    required this.id,
    required this.title,
    this.dueAt,
    this.done = false,
  });

  final String id;
  final String title;
  final DateTime? dueAt;
  final bool done;

  AssistantReminder copyWith({
    String? title,
    DateTime? dueAt,
    bool clearDueAt = false,
    bool? done,
  }) => AssistantReminder(
    id: id,
    title: title ?? this.title,
    dueAt: clearDueAt ? null : dueAt ?? this.dueAt,
    done: done ?? this.done,
  );
}
