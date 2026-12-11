import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/router/routes.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class SosScreen extends StatefulWidget {
  const SosScreen({super.key});
  @override
  State<SosScreen> createState() => _SosScreenState();
}

class _SosScreenState extends State<SosScreen> {
  bool _saving = false;
  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final active = care.snapshot.alerts.where((a) => !a.resolved).toList();
    return ElderContentPage(
      title: trf('طلب المساعدة', 'Request help'),
      loading: care.loading || _saving,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        const SizedBox(height: 10),
        Center(
          child: Semantics(
            button: true,
            label: trf('بدء طلب المساعدة', 'Start help request'),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () => context.push(Routes.elderSosCountdown),
              child: SosBadge(
                size: 220,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.sos, size: 64, color: Colors.white),
                    Text(
                      trf('طلب المساعدة', 'Request help'),
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        Text(
          trf(
            'اضغط لبدء عد تنازلي مدته 3 ثوانٍ؛ يمكنك الإلغاء قبل تسجيل الطلب.',
            'Tap to start a 3-second countdown; you can cancel before the request is saved.',
          ),
          textAlign: TextAlign.center,
        ),
        ElderCard(
          child: Text(
            trf(
              'يسجل الطلب في التطبيق ويظهر لمقدمي الرعاية المرتبطين عند فتحه أو تحديثه. لا يرسل إشعار هاتف ولا يجري اتصالًا بالطوارئ. في الطوارئ اتصل بالجهة المحلية المختصة.',
              'The request is saved in the app and is visible to linked caregivers when they open or refresh it. It does not send a phone notification or call emergency services. In an emergency, contact your local emergency service.',
            ),
          ),
        ),
        if (care.snapshot.peers.isEmpty)
          Text(
            trf(
              'لا يوجد مقدم رعاية مرتبط ليستقبل الطلب داخل التطبيق حاليًا.',
              'No caregiver is currently linked to see this request in the app.',
            ),
          ),
        if (active.isNotEmpty)
          Text(
            trf('الطلبات المفتوحة', 'Open requests'),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        for (final alert in active)
          ElderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  alert.message.isEmpty
                      ? trf('طلب مساعدة', 'Help request')
                      : alert.message,
                ),
                Text(elderDateTime(alert.createdAt)),
                TextButton(
                  onPressed: _saving
                      ? null
                      : () async {
                          if (await confirmElderAction(
                                context,
                                trf('إغلاق الطلب', 'Close request'),
                                trf(
                                  'هل انتهت حاجتك إلى المساعدة؟',
                                  'Do you no longer need help?',
                                ),
                              ) &&
                              context.mounted) {
                            setState(() => _saving = true);
                            await runElderAction(
                              context,
                              () => care.resolveAlert(alert.id),
                            );
                            if (mounted) setState(() => _saving = false);
                          }
                        },
                  child: Text(trf('إغلاق الطلب', 'Close request')),
                ),
              ],
            ),
          ),
      ],
    );
  }
}
