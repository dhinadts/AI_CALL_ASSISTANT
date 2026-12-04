import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../reminders/application/reminders_controller.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final reminderCount = ref
        .watch(remindersProvider)
        .when(
          data: (reminders) =>
              '${reminders.where((item) => !item.done).length}',
          error: (_, _) => '!',
          loading: () => '…',
        );
    return ListView(
      padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'DHINADTS',
                style: TextStyle(
                  color: Color(0xFFB6402D),
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.8,
                ),
              ),
            ),
            IconButton(
              tooltip: 'Settings',
              onPressed: () => _showMessage(
                context,
                'Settings are coming in a later milestone.',
              ),
              icon: const Icon(Icons.tune_rounded),
            ),
          ],
        ),
        const SizedBox(height: 22),
        Text(
          'Your assistant,',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        Text(
          'within reach.',
          style: Theme.of(context).textTheme.headlineMedium,
        ),
        const SizedBox(height: 12),
        Text(
          'A quieter way to keep up with conversations and the things they leave behind.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 24),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFF182A2A),
            borderRadius: BorderRadius.circular(8),
          ),
          child: const Row(
            children: [
              Icon(
                Icons.graphic_eq_rounded,
                color: Color(0xFFE7A38B),
                size: 28,
              ),
              SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Assistant status',
                      style: TextStyle(color: Colors.white70, fontSize: 12),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Ready to help',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  color: Color(0xFF7CC5A1),
                  shape: BoxShape.circle,
                ),
                child: SizedBox(width: 9, height: 9),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: _Metric(value: reminderCount, label: 'Open reminders'),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: _Metric(value: 'Not linked', label: 'Phone service'),
            ),
          ],
        ),
        const SizedBox(height: 30),
        const _SectionHeading(
          title: 'Pick up where you left off',
          action: 'Explore',
        ),
        const SizedBox(height: 10),
        _ActionRow(
          icon: Icons.forum_outlined,
          tint: const Color(0xFF315F75),
          title: 'Talk it through',
          subtitle: 'Open a bilingual AI chat',
          onTap: () => context.go('/chat'),
        ),
        _ActionRow(
          icon: Icons.checklist_rounded,
          tint: const Color(0xFF47765E),
          title: 'Keep the follow-up',
          subtitle: 'Review your smart reminders',
          onTap: () => context.go('/reminders'),
        ),
        _ActionRow(
          icon: Icons.phone_in_talk_outlined,
          tint: const Color(0xFFB6402D),
          title: 'Call management',
          subtitle: 'Check Android integration readiness',
          onTap: () => context.go('/calls'),
        ),
        const SizedBox(height: 22),
        const Divider(height: 1),
        const SizedBox(height: 16),
        Text('Recent activity', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 9),
        const Text(
          'No calls or recordings connected yet.',
          style: TextStyle(color: Color(0xFF52615D)),
        ),
      ],
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 82),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: const Color(0xFFE2E8E1)),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 18),
          ),
          const SizedBox(height: 5),
          Text(
            label,
            style: const TextStyle(fontSize: 12, color: Color(0xFF52615D)),
          ),
        ],
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.title, required this.action});

  final String title;
  final String action;

  @override
  Widget build(BuildContext context) => Row(
    children: [
      Expanded(
        child: Text(title, style: Theme.of(context).textTheme.titleMedium),
      ),
      Text(
        action,
        style: const TextStyle(
          color: Color(0xFFB6402D),
          fontWeight: FontWeight.w700,
          fontSize: 12,
        ),
      ),
    ],
  );
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.icon,
    required this.tint,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final Color tint;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: tint.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: tint),
    ),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
    subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
    trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 15),
    onTap: onTap,
  );
}

void _showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
