import 'package:cowrywise_team4/app/config.dart';
import 'package:cowrywise_team4/features/auth/login_providers.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:cowrywise_team4/features/goal/models/goal.dart';
import 'package:cowrywise_team4/features/goal/goal_provider.dart';
import 'package:cowrywise_team4/shared/widgets/common.dart';
import 'package:cowrywise_team4/app/router.dart';
import 'package:cowrywise_team4/app/theme.dart';

class GoalSetupPage extends ConsumerStatefulWidget {
  const GoalSetupPage({super.key});

  @override
  ConsumerState<GoalSetupPage> createState() => _GoalSetupPageState();
}

class _GoalSetupPageState extends ConsumerState<GoalSetupPage> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _hoursController = TextEditingController();
  DateTime? _deadline;
  String? _deadlineError;
  bool _prefilled = false;

  @override
  void initState() {
    super.initState();
    ref.listenManual(goalProvider, (_, next) {
      final goal = next.value;
      if (_prefilled || goal == null) return;
      _prefilled = true;
      _titleController.text = goal.title;
      _hoursController.text = '${goal.hoursPerWeek}';
      setState(() => _deadline = goal.deadline);
    }, fireImmediately: true);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _hoursController.dispose();
    super.dispose();
  }

  Future<void> _pickDeadline() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final current = _deadline;
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? today.add(const Duration(days: 30)),
      firstDate: current != null && current.isBefore(today) ? current : today,
      lastDate: today.add(const Duration(days: 365 * 5)),
    );
    if (picked != null) {
      setState(() {
        _deadline = picked;
        _deadlineError = null;
      });
    }
  }

  Future<void> _submit() async {
    final fieldsValid = _formKey.currentState!.validate();
    setState(() {
      _deadlineError = _deadline == null ? 'Pick a deadline' : null;
    });
    final deadline = _deadline;
    if (!fieldsValid || deadline == null) return;

    try {
      await ref
          .read(goalProvider.notifier)
          .buildPlan(
            Goal(
              title: _titleController.text.trim(),
              deadline: deadline,
              hoursPerWeek: int.parse(_hoursController.text),
            ),
          );
    } catch (e) {
      if (!mounted) {
        showSnack(context, errorMessage(e, "Couldn't build your plan."));
      }
      return;
    }

    if (mounted) context.go(AppRoutes.today);
  }

  @override
  Widget build(BuildContext context) {
    final isBusy = ref.watch(goalProvider).isLoading;
    final isFakeBackend = ref.watch(useFakeBackendProvider);
    final textTheme = Theme.of(context).textTheme;

    return Form(
      key: _formKey,
      child: PageBody(
        bottom: FilledButton(
          onPressed: isBusy ? null : _submit,
          child: isBusy
              ? const SizedBox.square(
                  dimension: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Text('Build my plan'),
        ),
        children: [
          if (!isFakeBackend)
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () =>
                    ref.read(authControllerProvider.notifier).logout(),
                child: const Text('Log out'),
              ),
            ),
          Text('What do you want to get done?', style: textTheme.headlineSmall),
          const SizedBox(height: 20),
          TextFormField(
            controller: _titleController,
            textCapitalization: TextCapitalization.sentences,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(
              hintText: 'e.g. Finish my certification course',
            ),
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Tell us your goal' : null,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: _DeadlineField(
                  value: _deadline,
                  errorText: _deadlineError,
                  onTap: _pickDeadline,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: TextFormField(
                  controller: _hoursController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  decoration: const InputDecoration(hintText: 'Hours / week'),
                  validator: (v) {
                    final hours = int.tryParse(v ?? '');
                    if (hours == null || hours < 1) return 'At least 1';
                    if (hours > 80) return 'Max 80';
                    return null;
                  },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _DeadlineField extends StatelessWidget {
  const _DeadlineField({
    required this.value,
    required this.errorText,
    required this.onTap,
  });

  final DateTime? value;
  final String? errorText;
  final VoidCallback onTap;

  static String _format(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}/'
      '${d.day.toString().padLeft(2, '0')}/${d.year}';

  @override
  Widget build(BuildContext context) {
    final date = value;
    return Semantics(
      button: true,
      label: 'Deadline',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadii.control),
        child: InputDecorator(
          isEmpty: date == null,
          decoration: InputDecoration(
            hintText: 'mm/dd/yyyy',
            errorText: errorText,
            suffixIcon: const Icon(Icons.calendar_today_outlined, size: 18),
          ),
          child: date == null ? null : Text(_format(date)),
        ),
      ),
    );
  }
}
