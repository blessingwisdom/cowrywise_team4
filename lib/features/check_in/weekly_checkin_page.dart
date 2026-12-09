import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cowrywise_team4/app/router.dart';
import 'package:cowrywise_team4/app/theme.dart';
import 'package:cowrywise_team4/shared/widgets/common.dart';
import 'package:cowrywise_team4/features/check_in/check_in_providers.dart';
import 'package:cowrywise_team4/features/check_in/models/check_in.dart';

class WeeklyCheckInPage extends ConsumerStatefulWidget {
  const WeeklyCheckInPage({super.key});

  @override
  ConsumerState<WeeklyCheckInPage> createState() => _WeeklyCheckInPageState();
}

class _WeeklyCheckInPageState extends ConsumerState<WeeklyCheckInPage> {
  final _winController = TextEditingController();

  @override
  void dispose() {
    _winController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    try {
      await ref.read(checkInFormProvider.notifier).submit();
    } catch (_) {
      if (mounted) {
        showSnack(context, "Couldn't save your check-in. Try again.");
      }
      return;
    }
    if (!mounted) return;
    _winController.clear();
    showSnack(context, 'Check-in saved. Next week is planned.');
    context.go(AppRoutes.today);
  }

  @override
  Widget build(BuildContext context) {
    final form = ref.watch(checkInFormProvider);
    final notifier = ref.read(checkInFormProvider.notifier);
    final textTheme = Theme.of(context).textTheme;

    return PageBody(
      bottom: FilledButton(
        onPressed: form.isSubmitting ? null : _submit,
        child: form.isSubmitting
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Text('Plan next week'),
      ),
      children: [
        Text('Weekly check-in', style: textTheme.headlineSmall),
        const SizedBox(height: 6),
        Text('Takes about 60 seconds', style: textTheme.bodySmall),
        const SizedBox(height: 20),
        Text('What was your win this week?', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        TextField(
          controller: _winController,
          onChanged: notifier.setWin,
          minLines: 2,
          maxLines: 4,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            hintText: 'Finished two modules and…',
          ),
        ),
        const SizedBox(height: 24),
        Text('What got in the way?', style: textTheme.titleMedium),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final blocker in Blocker.values)
              _BlockerChip(
                label: blocker.label,
                selected: form.blockers.contains(blocker),
                onSelected: () => notifier.toggleBlocker(blocker),
              ),
          ],
        ),
        const SizedBox(height: 20),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          value: form.shareWithPartner,
          onChanged: notifier.setShareWithPartner,
          title: Text(
            'Share with my accountability partner',
            style: textTheme.titleMedium?.copyWith(fontSize: 14),
          ),
        ),
      ],
    );
  }
}

class _BlockerChip extends StatelessWidget {
  const _BlockerChip({
    required this.label,
    required this.selected,
    required this.onSelected,
  });

  final String label;
  final bool selected;
  final VoidCallback onSelected;

  @override
  Widget build(BuildContext context) {
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => onSelected(),
      showCheckmark: false,
      selectedColor: AppColors.primary,
      backgroundColor: Colors.white,
      labelStyle: TextStyle(
        fontSize: 13,
        color: selected ? Colors.white : AppColors.navy,
      ),
      shape: StadiumBorder(
        side: BorderSide(
          color: selected ? AppColors.primary : AppColors.border,
        ),
      ),
    );
  }
}
