import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/visit.dart';
import '../../visits_dependencies.dart';
import '../cubit/log_visit_cubit.dart';

class LogVisitScreen extends StatelessWidget {
  const LogVisitScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute(builder: (_) => const LogVisitScreen());

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => createLogVisitCubit(),
      child: BlocListener<LogVisitCubit, LogVisitState>(
        listenWhen: (a, b) => a.status != b.status,
        listener: (context, state) {
          final messenger = ScaffoldMessenger.of(context);
          switch (state.status) {
            case LogVisitStatus.success:
              messenger.showSnackBar(
                const SnackBar(content: Text('Visit saved on this phone')),
              );
              Navigator.of(context).pop();
            case LogVisitStatus.failure:
              messenger.showSnackBar(
                SnackBar(
                  content: Text(state.errorMessage ?? 'Could not save visit'),
                ),
              );
            case LogVisitStatus.initial || LogVisitStatus.saving:
              break;
          }
        },
        child: Scaffold(
          appBar: AppBar(title: const Text('Log a visit')),
          body: const _LogVisitForm(),
        ),
      ),
    );
  }
}

class _LogVisitForm extends StatelessWidget {
  const _LogVisitForm();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<LogVisitCubit>();
    final state = context.watch<LogVisitCubit>().state;
    final saving = state.status == LogVisitStatus.saving;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        TextField(
          key: const Key('shopNameField'),
          decoration: InputDecoration(
            labelText: 'Shop name',
            border: const OutlineInputBorder(),
            errorText: state.shopNameError,
          ),
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          onChanged: cubit.shopNameChanged,
        ),
        const SizedBox(height: 16),
        DropdownButtonFormField<VisitOutcome>(
          key: const Key('outcomeField'),
          initialValue: state.outcome,
          decoration: InputDecoration(
            labelText: 'Outcome',
            border: const OutlineInputBorder(),
            errorText: state.outcomeError,
          ),
          items: [
            for (final o in VisitOutcome.values)
              DropdownMenuItem(value: o, child: Text(o.label)),
          ],
          onChanged: (o) {
            if (o != null) cubit.outcomeChanged(o);
          },
        ),
        const SizedBox(height: 16),
        TextField(
          key: const Key('noteField'),
          decoration: const InputDecoration(
            labelText: 'Note (optional)',
            border: OutlineInputBorder(),
            alignLabelWithHint: true,
          ),
          minLines: 3,
          maxLines: 6,
          textCapitalization: TextCapitalization.sentences,
          onChanged: cubit.noteChanged,
        ),
        const SizedBox(height: 24),
        FilledButton.icon(
          key: const Key('saveButton'),
          onPressed: saving ? null : cubit.save,
          icon: saving
              ? const SizedBox.square(
                  dimension: 18,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
              : const Icon(Icons.save),
          label: const Text('Save visit'),
        ),
      ],
    );
  }
}
