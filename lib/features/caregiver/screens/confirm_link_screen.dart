import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';
import 'link_elder_screen.dart';

class ConfirmLinkScreen extends StatefulWidget {
  const ConfirmLinkScreen({super.key});
  @override
  State<ConfirmLinkScreen> createState() => _ConfirmLinkScreenState();
}

class _ConfirmLinkScreenState extends State<ConfirmLinkScreen> {
  final _relationship = TextEditingController();
  bool _busy = false;
  @override
  void dispose() {
    _relationship.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final extra = GoRouterState.of(context).extra;
    final preview = extra is CareLinkPreview ? extra : null;
    return Scaffold(
      appBar: AppBar(title: Text(trf('تأكيد الربط', 'Confirm link'))),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: preview == null
              ? CareEmpty(
                  message: trf(
                    'أدخل رمز الربط أولًا',
                    'Enter a link code first',
                  ),
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppCard(
                      child: Column(
                        children: [
                          const CircleAvatar(
                            radius: 36,
                            child: Icon(Icons.person_outline, size: 38),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            preview.person.fullName,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            trf(
                              'راجع الاسم مع كبير السن قبل تأكيد الربط.',
                              'Confirm this name with the elder before linking.',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _relationship,
                      maxLength: 60,
                      decoration: InputDecoration(
                        labelText: trf(
                          'صلة القرابة (اختياري)',
                          'Relationship (optional)',
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              final care = CareScope.of(context);
                              final accountId = care.selfId;
                              setState(() => _busy = true);
                              final ok = await careAction(
                                context,
                                () => care.redeemLink(
                                  preview.code,
                                  _relationship.text.trim(),
                                ),
                              );
                              if (context.mounted) {
                                setState(() => _busy = false);
                                if (ok && care.selfId == accountId) {
                                  context.go(
                                    Routes.caregiverLinked,
                                    extra: preview.person,
                                  );
                                }
                              }
                            },
                      child: Text(
                        _busy
                            ? trf('جارٍ الربط...', 'Linking...')
                            : trf('تأكيد الربط', 'Confirm link'),
                      ),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () => context.go(Routes.caregiverLinkElder),
                      child: Text(trf('إدخال رمز آخر', 'Enter another code')),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
