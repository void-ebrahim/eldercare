import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../../../core/widgets/app_card.dart';

class CareLinkPreview {
  const CareLinkPreview(this.code, this.person);
  final String code;
  final CarePerson person;
}

class LinkElderScreen extends StatefulWidget {
  const LinkElderScreen({super.key});
  @override
  State<LinkElderScreen> createState() => _LinkElderScreenState();
}

class _LinkElderScreenState extends State<LinkElderScreen> {
  final _code = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _busy = false;
  String? _error;
  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _review() async {
    if (_busy || !_form.currentState!.validate()) return;
    final care = CareScope.of(context);
    final accountId = care.selfId;
    final code = _code.text.trim().toUpperCase();
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final person = await care.previewLink(code);
      if (mounted && care.selfId == accountId) {
        context.push(
          Routes.caregiverConfirmLink,
          extra: CareLinkPreview(code, person),
        );
      }
    } catch (_) {
      if (mounted && care.selfId == accountId) {
        setState(
          () => _error = trf(
            'تعذّر التحقق من الرمز. راجعه وحاول مرة أخرى.',
            'Could not verify this code. Check it and try again.',
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(trf('ربط كبير سن', 'Link an elder'))),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Icon(Icons.link, size: 60),
              const SizedBox(height: 20),
              Text(
                trf(
                  'اطلب رمز الربط من حساب كبير السن. ستراجع اسم الحساب قبل تأكيد الوصول.',
                  'Ask the elder for the link code from their account. You will review their name before confirming access.',
                ),
              ),
              const SizedBox(height: 24),
              AppCard(
                child: TextFormField(
                  controller: _code,
                  keyboardType: TextInputType.text,
                  autocorrect: false,
                  enableSuggestions: false,
                  textCapitalization: TextCapitalization.characters,
                  textDirection: TextDirection.ltr,
                  maxLength: 18,
                  maxLengthEnforcement: MaxLengthEnforcement.none,
                  decoration: InputDecoration(
                    labelText: trf('رمز الربط', 'Link code'),
                  ),
                  validator: (v) =>
                      RegExp(r'^[0-9A-Fa-f]{18}$').hasMatch(v?.trim() ?? '')
                      ? null
                      : trf(
                          'أدخل الرمز المكوّن من 18 حرفًا (0–9، A–F)',
                          'Enter the 18-character code (0–9, A–F)',
                        ),
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _busy ? null : _review,
                child: Text(
                  _busy
                      ? trf('جارٍ التحقق...', 'Checking...')
                      : trf('مراجعة الحساب', 'Review elder'),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}
