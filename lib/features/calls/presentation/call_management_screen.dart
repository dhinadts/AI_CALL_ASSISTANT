import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../application/call_status_provider.dart';

class CallManagementScreen extends ConsumerWidget {
  const CallManagementScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(callStatusRepositoryProvider).getStatus();
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      children: [
        const _PageHeader(title: 'Call management', eyebrow: 'ANDROID TELECOM'),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFEEE8),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.info_outline_rounded, color: Color(0xFFB6402D)),
              const SizedBox(width: 12),
              Expanded(child: Text(status.message)),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          'Answering preferences',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        const SizedBox(height: 8),
        const ListTile(
          contentPadding: EdgeInsets.zero,
          leading: Icon(Icons.timer_outlined, color: Color(0xFFB6402D)),
          title: Text('Auto-answer after five rings'),
          subtitle: Text(
            'Unavailable until Android Telecom support is implemented.',
          ),
          trailing: Switch(value: false, onChanged: null),
        ),
        const Divider(height: 28),
        Text(
          'Planned integration',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'The native Android module will evaluate default-dialer eligibility and InCallService requirements. Ring timing varies by carrier, so five rings cannot be guaranteed as a precise timer.',
        ),
        const SizedBox(height: 18),
        OutlinedButton.icon(
          onPressed: null,
          icon: const Icon(Icons.settings_phone_outlined),
          label: const Text('Android integration not configured'),
        ),
        const Divider(height: 32),
        Text(
          'Call audio recording',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        const SizedBox(height: 8),
        const Text(
          'Unavailable. Voice chat only listens when you tap dictation; this app does not record or transcribe cellular calls. Any future recording feature would require explicit consent and separate device, legal, and policy review.',
        ),
      ],
    );
  }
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
