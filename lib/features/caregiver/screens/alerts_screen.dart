import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen({super.key});
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  bool _activeOnly = true;
  final _saving = <String>{};
  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final alerts =
        care.snapshot.alerts.where((a) => !_activeOnly || !a.resolved).toList()
          ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return CareDataPage(
      title: trf('التنبيهات', 'Alerts'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: 8,
            children: [
              ChoiceChip(
                label: Text(trf('نشطة', 'Active')),
                selected: _activeOnly,
                onSelected: (_) => setState(() => _activeOnly = true),
              ),
              ChoiceChip(
                label: Text(trf('الكل', 'All')),
                selected: !_activeOnly,
                onSelected: (_) => setState(() => _activeOnly = false),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (alerts.isEmpty)
            CareEmpty(message: trf('لا توجد تنبيهات', 'No alerts')),
          for (final alert in alerts)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        alert.kind == CareAlertKind.sos
                            ? Icons.sos
                            : Icons.notifications_outlined,
                        color: alert.resolved
                            ? AppColors.primary
                            : AppColors.danger,
                      ),
                      title: Text(alert.message),
                      subtitle: Text(careDate(alert.createdAt)),
                    ),
                    if (alert.latitude != null && alert.longitude != null)
                      Text(
                        '${alert.latitude!.toStringAsFixed(5)}, ${alert.longitude!.toStringAsFixed(5)}',
                      ),
                    if (alert.resolved)
                      Text(trf('تم التعامل معه', 'Acknowledged'))
                    else
                      Align(
                        alignment: AlignmentDirectional.centerEnd,
                        child: FilledButton(
                          onPressed: _saving.contains(alert.id)
                              ? null
                              : () async {
                                  setState(() => _saving.add(alert.id));
                                  await careAction(
                                    context,
                                    () => care.resolveAlert(alert.id),
                                  );
                                  if (mounted) {
                                    setState(() => _saving.remove(alert.id));
                                  }
                                },
                          child: Text(
                            trf('تم الاطلاع والتعامل', 'Acknowledge'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
