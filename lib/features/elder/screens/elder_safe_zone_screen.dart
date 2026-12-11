import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/platform/device_actions.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class ElderSafeZoneScreen extends StatefulWidget {
  const ElderSafeZoneScreen({super.key});
  @override
  State<ElderSafeZoneScreen> createState() => _ElderSafeZoneScreenState();
}

class _ElderSafeZoneScreenState extends State<ElderSafeZoneScreen> {
  bool _busy = false;
  Future<void> _edit([CareZone? zone]) async {
    final care = CareScope.of(context);
    final accountId = care.selfId;
    if (accountId == null) return;
    var accountChanged = false;
    void watchAccount() {
      if (care.selfId != accountId) accountChanged = true;
    }

    care.addListener(watchAccount);
    try {
      CareLocation? center;
      if (zone == null) {
        setState(() => _busy = true);
        final ok = await runElderAction(context, () async {
          center = await DeviceActions.captureLocation();
        });
        if (!mounted) return;
        setState(() => _busy = false);
        if (!ok || accountChanged || care.selfId != accountId) return;
      }
      if (!mounted || accountChanged || care.selfId != accountId) return;
      String? coordinate(String v, double maximum) {
        final n = double.tryParse(v);
        return n == null || !n.isFinite || n.abs() > maximum
            ? trf('إحداثيات غير صحيحة', 'Invalid coordinate')
            : null;
      }

      await showElderEditor(
        context,
        title: trf('المنطقة الآمنة', 'Safe zone'),
        fields: [
          ElderField(
            'name',
            trf('اسم المنطقة', 'Zone name'),
            initial: zone?.name ?? '',
            required: true,
          ),
          ElderField(
            'lat',
            trf('خط العرض', 'Latitude'),
            initial: (zone?.latitude ?? center!.latitude).toString(),
            required: true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            validate: (v) => coordinate(v, 90),
          ),
          ElderField(
            'lng',
            trf('خط الطول', 'Longitude'),
            initial: (zone?.longitude ?? center!.longitude).toString(),
            required: true,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            validate: (v) => coordinate(v, 180),
          ),
          ElderField(
            'radius',
            trf('نصف القطر بالمتر (50–100000)', 'Radius in meters (50–100000)'),
            initial: zone?.radiusMeters.toString() ?? '',
            required: true,
            keyboardType: TextInputType.number,
            validate: (v) {
              final n = double.tryParse(v);
              return n == null || !n.isFinite || n < 50 || n > 100000
                  ? trf(
                      'أدخل نصف قطر من 50 إلى 100000 متر',
                      'Enter a radius from 50 to 100000 meters',
                    )
                  : null;
            },
          ),
        ],
        onSave: (v) async {
          if (!mounted || accountChanged || care.selfId != accountId) {
            throw StateError(
              trf(
                'تغيّر الحساب. أعد فتح المنطقة الآمنة.',
                'Account changed. Reopen the safe zone.',
              ),
            );
          }
          await care.saveZone(
            CareZone(
              id: zone?.id ?? '',
              elderId: accountId,
              name: v['name']!,
              latitude: double.parse(v['lat']!),
              longitude: double.parse(v['lng']!),
              radiusMeters: double.parse(v['radius']!),
              enabled: zone?.enabled ?? true,
            ),
          );
        },
      );
    } finally {
      care.removeListener(watchAccount);
    }
  }

  double _distance(CareLocation p, CareZone z) {
    double rad(double n) => n * math.pi / 180;
    final a =
        math.pow(math.sin(rad(z.latitude - p.latitude) / 2), 2) +
        math.cos(rad(p.latitude)) *
            math.cos(rad(z.latitude)) *
            math.pow(math.sin(rad(z.longitude - p.longitude) / 2), 2);
    final bounded = a.clamp(0, 1);
    return 6371000 * 2 * math.atan2(math.sqrt(bounded), math.sqrt(1 - bounded));
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context),
        location = CareScope.of(context).snapshot.latestLocation;
    return ElderContentPage(
      title: trf('المناطق الآمنة', 'Safe zones'),
      loading: care.loading || _busy,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        ElderActionButton(
          label: trf(
            'إضافة منطقة حول موقعي الحالي',
            'Add a zone around my current location',
          ),
          icon: Icons.add_location_alt_outlined,
          onPressed: _busy ? null : () => _edit(),
        ),
        Text(
          trf(
            'تتم المقارنة عند تحديث الموقع. يظهر تنبيه داخل التطبيق إذا كان الموقع المحدث خارج المنطقة المفعلة. لا توجد مراقبة مستمرة في الخلفية.',
            'A shared location update is checked against enabled zones and creates an in-app alert when outside. There is no continuous background monitoring.',
          ),
        ),
        if (care.snapshot.zones.isEmpty)
          ElderEmpty(
            trf(
              'لم تُسجل أي منطقة آمنة بعد.',
              'No safe zones have been saved yet.',
            ),
          ),
        for (final zone in care.snapshot.zones)
          ElderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(zone.name, style: Theme.of(context).textTheme.titleLarge),
                Text(
                  trf(
                    'نصف القطر: ${zone.radiusMeters.round()} متر',
                    'Radius: ${zone.radiusMeters.round()} m',
                  ),
                ),
                Text(
                  '${zone.latitude.toStringAsFixed(6)}, ${zone.longitude.toStringAsFixed(6)}',
                  textDirection: TextDirection.ltr,
                ),
                if (location == null)
                  Text(
                    trf(
                      'الموقع غير متاح للمقارنة.',
                      'No saved location to compare.',
                    ),
                  )
                else
                  Text(
                    trf(
                      'المسافة من آخر موقع محفوظ: ${_distance(location, zone).round()} متر — ${elderDateTime(location.capturedAt)}',
                      'Distance from last saved location: ${_distance(location, zone).round()} m — ${elderDateTime(location.capturedAt)}',
                    ),
                  ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(trf('مفعلة', 'Enabled')),
                  value: zone.enabled,
                  onChanged: _busy
                      ? null
                      : (enabled) async {
                          setState(() => _busy = true);
                          await runElderAction(
                            context,
                            () => care.saveZone(
                              CareZone(
                                id: zone.id,
                                elderId: zone.elderId,
                                name: zone.name,
                                latitude: zone.latitude,
                                longitude: zone.longitude,
                                radiusMeters: zone.radiusMeters,
                                enabled: enabled,
                              ),
                            ),
                          );
                          if (mounted) setState(() => _busy = false);
                        },
                ),
                Wrap(
                  children: [
                    TextButton(
                      onPressed: _busy ? null : () => _edit(zone),
                      child: Text(trf('تعديل', 'Edit')),
                    ),
                    TextButton(
                      onPressed: () => runElderAction(
                        context,
                        () => DeviceActions.openMap(
                          zone.latitude,
                          zone.longitude,
                        ),
                      ),
                      child: Text(trf('الخريطة', 'Map')),
                    ),
                    TextButton(
                      onPressed: _busy
                          ? null
                          : () async {
                              if (await confirmElderAction(
                                    context,
                                    trf('حذف المنطقة', 'Delete zone'),
                                    zone.name,
                                  ) &&
                                  context.mounted) {
                                setState(() => _busy = true);
                                await runElderAction(
                                  context,
                                  () => care.deleteZone(zone.id),
                                );
                                if (mounted) setState(() => _busy = false);
                              }
                            },
                      child: Text(trf('حذف', 'Delete')),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
    );
  }
}
