import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cowrywise_team4/features/partner/partner_provider.dart';
import 'package:cowrywise_team4/shared/data/accountabilty_repository.dart';
import 'package:cowrywise_team4/shared/widgets/common.dart';

import 'models/partner.dart';

class PartnerPage extends ConsumerWidget {
  const PartnerPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref
        .watch(partnerProvider)
        .when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (_, _) => ErrorRetry(
            message: "Couldn't load your partner.",
            onRetry: () => ref.invalidate(partnerProvider),
          ),
          data: (partner) => partner == null
              ? const _NoPartner()
              : _PartnerContent(partner: partner),
        );
  }
}

class _PartnerContent extends ConsumerWidget {
  const _PartnerContent({required this.partner});

  final Partner partner;

  Future<void> _sendEncouragement(BuildContext context, WidgetRef ref) async {
    final message = await showDialog<String>(
      context: context,
      builder: (_) => _EncouragementDialog(partnerName: partner.name),
    );
    if (message == null || message.trim().isEmpty) return;

    try {
      await ref
          .read(accountabilityRepositoryProvider)
          .sendEncouragement(message.trim());
      if (context.mounted) showSnack(context, 'Sent to ${partner.name}!');
    } catch (_) {
      if (context.mounted) showSnack(context, "Couldn't send. Try again.");
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final textTheme = Theme.of(context).textTheme;
    final summary = ref.watch(partnerSummaryProvider);

    return PageBody(
      bottom: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          FilledButton(
            onPressed: () => _sendEncouragement(context, ref),
            child: const Text('Send encouragement'),
          ),
          const SizedBox(height: 12),
          OutlinedButton(
            // TODO: privacy settings screen (what you share with your partner).
            onPressed: () =>
                showSnack(context, 'Privacy settings are coming soon.'),
            child: const Text('Privacy settings'),
          ),
        ],
      ),
      children: [
        Text('Your partner', style: textTheme.headlineSmall),
        const SizedBox(height: 16),
        AppCard(
          child: Row(
            children: [
              InitialAvatar(initial: partner.initial),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(partner.name, style: textTheme.titleMedium),
                    Text(
                      'Working toward: ${partner.goalTitle}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        ...summary.when(
          loading: () => const [
            Padding(
              padding: EdgeInsets.all(24),
              child: Center(child: CircularProgressIndicator()),
            ),
          ],
          error: (_, _) => [
            ErrorRetry(
              message: "Couldn't load ${partner.name}'s week.",
              onRetry: () => ref.invalidate(partnerSummaryProvider),
            ),
          ],
          data: (s) => [
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "${partner.name}'s progress this week",
                    style: textTheme.bodySmall,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${s.tasksDone} of ${s.tasksTotal} tasks',
                    style: textTheme.titleLarge,
                  ),
                  if (s.latestWin != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Latest win: ${s.latestWin}',
                      style: textTheme.bodySmall,
                    ),
                  ],
                ],
              ),
            ),
            if (s.sharedChallenge != null) ...[
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Shared with you', style: textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text('Challenge: ${s.sharedChallenge}'),
                  ],
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _EncouragementDialog extends StatefulWidget {
  const _EncouragementDialog({required this.partnerName});

  final String partnerName;

  @override
  State<_EncouragementDialog> createState() => _EncouragementDialogState();
}

class _EncouragementDialogState extends State<_EncouragementDialog> {
  final _controller = TextEditingController(text: 'Keep going, you got this!');

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Encourage ${widget.partnerName}'),
      content: TextField(
        controller: _controller,
        autofocus: true,
        maxLines: 3,
        minLines: 1,
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, _controller.text),
          child: const Text('Send'),
        ),
      ],
    );
  }
}

class _NoPartner extends StatelessWidget {
  const _NoPartner();

  @override
  Widget build(BuildContext context) {
    return PageBody(
      children: [
        Text('Your partner', style: Theme.of(context).textTheme.headlineSmall),
        const SizedBox(height: 8),
        // TODO: invite flow.
        const Text('You have no accountability partner yet.'),
      ],
    );
  }
}
