import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/platform/device_actions.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class LinkCodeScreen extends StatefulWidget {
  const LinkCodeScreen({super.key});
  @override
  State<LinkCodeScreen> createState() => _LinkCodeScreenState();
}

class _LinkCodeScreenState extends State<LinkCodeScreen> {
  LinkCode? _code;
  Timer? _timer;
  bool _saving = false;
  String? _error;
  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _issue() async {
    final care = CareScope.of(context);
    _timer?.cancel();
    setState(() {
      _saving = true;
      _error = null;
      _code = null;
    });
    try {
      final code = await care.issueLinkCode();
      if (mounted) {
        setState(() {
          _code = code;
          _saving = false;
        });
        _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
          if (!mounted) {
            timer.cancel();
            return;
          }
          setState(() {});
          if (!code.expiresAt.isAfter(DateTime.now())) timer.cancel();
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = trf(
            'تعذّر إنشاء الرمز. حاول مرة أخرى.',
            'Could not create a code. Please try again.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final code = _code;
    final remaining = code?.expiresAt.difference(DateTime.now()).inSeconds ?? 0;
    final valid = code != null && remaining > 0;
    return ElderContentPage(
      title: trf('رمز ربط مقدم الرعاية', 'Caregiver link code'),
      loading: _saving,
      children: [
        Text(
          trf(
            'أنشئ رمزًا وشاركه مع شخص تثق به. يستطيع استخدامه مرة واحدة لعرض بيانات رعايتك. يمكنك إلغاء الربط من قائمة مقدمي الرعاية.',
            'Create a code and share it with someone you trust. It can be used once to access your care data. You can revoke access from linked caregivers.',
          ),
        ),
        if (code != null)
          ElderCard(
            child: Column(
              children: [
                SelectableText(
                  code.code,
                  textDirection: TextDirection.ltr,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineLarge
                      ?.copyWith(fontSize: 20),
                ),
                Text(
                  valid
                      ? trf(
                          'ينتهي خلال ${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}',
                          'Expires in ${remaining ~/ 60}:${(remaining % 60).toString().padLeft(2, '0')}',
                        )
                      : trf('انتهت صلاحية الرمز', 'Code expired'),
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    TextButton.icon(
                      onPressed: valid
                          ? () => runElderAction(
                              context,
                              () => Clipboard.setData(
                                ClipboardData(text: code.code),
                              ),
                              success: trf('تم نسخ الرمز', 'Code copied'),
                            )
                          : null,
                      icon: const Icon(Icons.copy),
                      label: Text(trf('نسخ', 'Copy')),
                    ),
                    TextButton.icon(
                      onPressed: valid
                          ? () => runElderAction(
                              context,
                              () => DeviceActions.shareText(code.code),
                            )
                          : null,
                      icon: const Icon(Icons.share),
                      label: Text(trf('مشاركة', 'Share')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        if (_error != null) Text(_error!),
        ElderActionButton(
          label: code == null
              ? trf('إنشاء رمز جديد', 'Create a new code')
              : trf('استبدال الرمز برمز جديد', 'Replace with a new code'),
          icon: Icons.refresh,
          onPressed: _saving ? null : _issue,
        ),
      ],
    );
  }
}
