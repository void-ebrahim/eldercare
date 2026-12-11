import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../../../core/theme/app_colors.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class SosCountdownScreen extends StatefulWidget {
  const SosCountdownScreen({super.key});
  @override
  State<SosCountdownScreen> createState() => _SosCountdownScreenState();
}

class _SosCountdownScreenState extends State<SosCountdownScreen> {
  int _left = 3;
  Timer? _timer;
  bool _sending = false, _saved = false;
  String? _error;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _left--);
      if (_left == 0) {
        timer.cancel();
        _send();
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _cancel() {
    _timer?.cancel();
    elderBack(context);
  }

  Future<void> _send() async {
    if (_sending || _saved) return;
    final care = CareScope.of(context);
    setState(() {
      _sending = true;
      _error = null;
    });
    try {
      await care.sendSos(
        message: trf('أحتاج إلى المساعدة', 'I need help'),
        location: care.snapshot.latestLocation,
      );
      if (mounted) {
        setState(() {
          _sending = false;
          _saved = true;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _sending = false;
          _error = trf(
            'لم يتم تسجيل الطلب. راجع اتصال الإنترنت وأعد المحاولة أو اتصل بشخص مباشرةً.',
            'The request was not saved. Check your internet connection and retry, or call someone directly.',
          );
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    return PopScope(
      canPop: !_sending,
      child: Scaffold(
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              ElderTopBar(
                title: trf('طلب المساعدة', 'Request help'),
                onBack: _sending ? () {} : _cancel,
              ),
              const SizedBox(height: 40),
              Center(
                child: CircleAvatar(
                  radius: 90,
                  backgroundColor: _saved
                      ? AppColors.primary
                      : AppColors.danger,
                  child: _sending
                      ? const CircularProgressIndicator(color: Colors.white)
                      : _saved
                      ? const Icon(Icons.check, size: 80, color: Colors.white)
                      : Text(
                          _left > 0 ? '$_left' : '!',
                          style: const TextStyle(
                            fontSize: 72,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 24),
              Text(
                _saved
                    ? trf('تم تسجيل طلب المساعدة', 'Help request saved')
                    : _sending
                    ? trf('جارٍ تسجيل الطلب...', 'Saving request...')
                    : _left > 0
                    ? trf(
                        'سيُسجل الطلب بعد $_left ثوانٍ',
                        'The request will be saved in $_left seconds',
                      )
                    : trf('تعذّر تسجيل الطلب', 'Could not save request'),
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              if (_saved)
                Text(
                  care.snapshot.peers.isEmpty
                      ? trf(
                          'تم الحفظ، لكن لا يوجد مقدم رعاية مرتبط لعرض الطلب.',
                          'Saved, but no caregiver is linked to see this request.',
                        )
                      : trf(
                          'يستطيع مقدمو الرعاية المرتبطون رؤيته عند فتح التطبيق أو تحديثه. لم يُرسل إشعار هاتف ولم تبدأ مكالمة.',
                          'Linked caregivers can see it when they open or refresh the app. No phone notification was sent and no call was started.',
                        ),
                  textAlign: TextAlign.center,
                ),
              if (!_saved)
                Text(
                  care.snapshot.latestLocation == null
                      ? trf(
                          'لا يوجد موقع محفوظ؛ سيُسجل الطلب بدون موقع.',
                          'No saved location is available; the request will be saved without one.',
                        )
                      : trf(
                          'يُرفق آخر موقع محفوظ بتاريخ ${elderDateTime(care.snapshot.latestLocation!.capturedAt)}.',
                          'The last saved location from ${elderDateTime(care.snapshot.latestLocation!.capturedAt)} will be attached.',
                        ),
                  textAlign: TextAlign.center,
                ),
              if (_error != null) ...[
                const SizedBox(height: 16),
                Text(_error!, style: const TextStyle(color: AppColors.danger)),
                const SizedBox(height: 16),
                ElderActionButton(
                  label: trf('إعادة المحاولة', 'Retry'),
                  onPressed: _sending ? null : _send,
                ),
                const SizedBox(height: 12),
                ElderActionButton(
                  label: trf('جهات الاتصال', 'Contacts'),
                  outlined: true,
                  onPressed: () => context.go(Routes.elderQuickCall),
                ),
              ],
              const SizedBox(height: 24),
              ElderActionButton(
                label: _saved
                    ? trf('العودة للرئيسية', 'Back to home')
                    : trf('إلغاء', 'Cancel'),
                outlined: true,
                onPressed: _sending
                    ? null
                    : _saved
                    ? () => context.go(Routes.elderHome)
                    : _cancel,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
