import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../widgets/care_data_widgets.dart';

class ElderLinkedScreen extends StatelessWidget {
  const ElderLinkedScreen({super.key});
  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    final care = CareScope.of(context);
    final person = extra is CarePerson ? extra : care.selectedPerson;
    final linked =
        person != null && care.snapshot.peers.any((p) => p.id == person.id);
    return Scaffold(
      appBar: AppBar(title: Text(trf('ربط الحساب', 'Account link'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (linked) ...[
                const Icon(Icons.check_circle_outline, size: 64),
                const SizedBox(height: 16),
                Text(
                  trf('تم الربط بنجاح', 'Account linked'),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 12),
                Text(person.fullName, textAlign: TextAlign.center),
              ] else
                CareEmpty(
                  message: trf(
                    'لم يتم العثور على حساب مرتبط. حدّث القائمة.',
                    'No linked account found. Refresh your list.',
                  ),
                ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => context.go(Routes.caregiverHome),
                child: Text(trf('الرئيسية', 'Go home')),
              ),
              TextButton(
                onPressed: () => context.go(Routes.caregiverLinkElder),
                child: Text(trf('ربط حساب آخر', 'Link another elder')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
