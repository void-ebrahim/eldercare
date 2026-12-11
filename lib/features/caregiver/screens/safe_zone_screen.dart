import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../core/care/care_models.dart';
import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/widgets/app_card.dart';
import '../widgets/care_data_widgets.dart';

class SafeZoneScreen extends StatefulWidget {
  const SafeZoneScreen({super.key});
  @override
  State<SafeZoneScreen> createState() => _SafeZoneScreenState();
}

class _SafeZoneScreenState extends State<SafeZoneScreen> {
  bool _busy = false;
  Future<void> _edit([CareZone? zone]) async {
    final care = CareScope.of(context);
    final accountId = care.selfId;
    final elder = care.selectedElderId;
    if (elder == null) return;
    final name = TextEditingController(text: zone?.name ?? '');
    final lat = TextEditingController(text: zone?.latitude.toString() ?? '');
    final lon = TextEditingController(text: zone?.longitude.toString() ?? '');
    final radius = TextEditingController(
      text: zone?.radiusMeters.toStringAsFixed(0) ?? '',
    );
    final form = GlobalKey<FormState>();
    bool enabled = zone?.enabled ?? true;
    String? valid(String? value, double min, double max) {
      final n = double.tryParse(value ?? '');
      return n == null || !n.isFinite || n < min || n > max
          ? trf('قيمة غير صالحة', 'Enter a valid value')
          : null;
    }

    final route = DialogRoute<CareZone>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(
            zone == null
                ? trf('إضافة منطقة', 'Add safe zone')
                : trf('تعديل المنطقة', 'Edit safe zone'),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: form,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: name,
                    maxLength: 80,
                    decoration: InputDecoration(
                      labelText: trf('اسم المنطقة', 'Zone name'),
                    ),
                    validator: (v) => (v?.trim().isEmpty ?? true)
                        ? trf('الاسم مطلوب', 'Name is required')
                        : null,
                  ),
                  TextFormField(
                    controller: lat,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: trf('خط العرض', 'Latitude'),
                    ),
                    validator: (v) => valid(v, -90, 90),
                  ),
                  TextFormField(
                    controller: lon,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                      signed: true,
                    ),
                    decoration: InputDecoration(
                      labelText: trf('خط الطول', 'Longitude'),
                    ),
                    validator: (v) => valid(v, -180, 180),
                  ),
                  TextFormField(
                    controller: radius,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: trf(
                        'نصف القطر بالمتر (25–50000)',
                        'Radius in meters (25–50000)',
                      ),
                    ),
                    validator: (v) => valid(v, 25, 50000),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(trf('مفعّلة', 'Enabled')),
                    value: enabled,
                    onChanged: (v) => setDialogState(() => enabled = v),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(trf('إلغاء', 'Cancel')),
            ),
            FilledButton(
              onPressed: () {
                if (form.currentState!.validate()) {
                  Navigator.pop(
                    ctx,
                    CareZone(
                      id: zone?.id ?? '',
                      elderId: elder,
                      name: name.text.trim(),
                      latitude: double.parse(lat.text),
                      longitude: double.parse(lon.text),
                      radiusMeters: double.parse(radius.text),
                      enabled: enabled,
                    ),
                  );
                }
              },
              child: Text(trf('حفظ', 'Save')),
            ),
          ],
        ),
      ),
    );
    final saved = await Navigator.of(context).push(route);
    await route.completed;
    name.dispose();
    lat.dispose();
    lon.dispose();
    radius.dispose();
    if (saved != null &&
        mounted &&
        care.selfId == accountId &&
        care.selectedElderId == elder) {
      setState(() => _busy = true);
      await careAction(context, () => care.saveZone(saved));
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context);
    final location = care.snapshot.latestLocation;
    return CareDataPage(
      title: trf('المناطق الآمنة', 'Safe zones'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (location == null)
            CareEmpty(
              message: trf('لم تتم مشاركة موقع بعد', 'No shared location yet'),
            )
          else
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${location.latitude.toStringAsFixed(5)}, ${location.longitude.toStringAsFixed(5)}',
                  ),
                  Text(
                    '${trf('آخر مشاركة', 'Last shared')}: ${careDate(location.capturedAt)}',
                  ),
                  if (location.accuracy != null)
                    Text(
                      '${trf('دقة الموقع', 'Accuracy')}: ${location.accuracy!.toStringAsFixed(0)} m',
                    ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: _busy ? null : () => _edit(),
            icon: const Icon(Icons.add_location_alt_outlined),
            label: Text(trf('إضافة منطقة', 'Add safe zone')),
          ),
          const SizedBox(height: 12),
          if (care.snapshot.zones.isEmpty)
            CareEmpty(
              message: trf('لا توجد مناطق آمنة محفوظة', 'No saved safe zones'),
            ),
          for (final zone in care.snapshot.zones)
            AppCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(zone.name),
                    subtitle: Text(
                      '${zone.latitude.toStringAsFixed(5)}, ${zone.longitude.toStringAsFixed(5)} · ${zone.radiusMeters.toStringAsFixed(0)} m\n${zone.enabled ? trf('مفعلة', 'Enabled') : trf('متوقفة', 'Disabled')}',
                    ),
                  ),
                  if (location != null && zone.enabled)
                    Text(_distanceStatus(location, zone)),
                  Wrap(
                    spacing: 8,
                    children: [
                      TextButton.icon(
                        onPressed: _busy ? null : () => _edit(zone),
                        icon: const Icon(Icons.edit_outlined),
                        label: Text(trf('تعديل', 'Edit')),
                      ),
                      TextButton.icon(
                        onPressed: _busy
                            ? null
                            : () async {
                                final ok = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: Text(
                                      trf('حذف المنطقة؟', 'Delete this zone?'),
                                    ),
                                    content: Text(zone.name),
                                    actions: [
                                      TextButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, false),
                                        child: Text(trf('إلغاء', 'Cancel')),
                                      ),
                                      FilledButton(
                                        onPressed: () =>
                                            Navigator.pop(ctx, true),
                                        child: Text(trf('حذف', 'Delete')),
                                      ),
                                    ],
                                  ),
                                );
                                if (ok == true && context.mounted) {
                                  setState(() => _busy = true);
                                  await careAction(
                                    context,
                                    () => care.deleteZone(zone.id),
                                  );
                                  if (mounted) setState(() => _busy = false);
                                }
                              },
                        icon: const Icon(Icons.delete_outline),
                        label: Text(trf('حذف', 'Delete')),
                      ),
                    ],
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

String _distanceStatus(CareLocation location, CareZone zone) {
  double radians(double degrees) => degrees * math.pi / 180;
  final dLat = radians(location.latitude - zone.latitude),
      dLon = radians(location.longitude - zone.longitude);
  final a =
      math.pow(math.sin(dLat / 2), 2) +
      math.cos(radians(zone.latitude)) *
          math.cos(radians(location.latitude)) *
          math.pow(math.sin(dLon / 2), 2);
  final distance = 6371000 * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  final inside = distance <= zone.radiusMeters + (location.accuracy ?? 0);
  return '${inside ? trf('داخل المنطقة عند آخر مشاركة', 'Inside zone at last update') : trf('خارج المنطقة عند آخر مشاركة', 'Outside zone at last update')} · ${distance.round()} m';
}
