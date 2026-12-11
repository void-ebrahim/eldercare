import 'package:flutter/material.dart';

import '../../../core/care/care_scope.dart';
import '../../../core/l10n/translations.dart';
import '../../../core/platform/device_actions.dart';
import '../widgets/elder_widgets.dart';
import '../widgets/real_data_widgets.dart';

class LocationTrackingScreen extends StatefulWidget {
  const LocationTrackingScreen({super.key});
  @override
  State<LocationTrackingScreen> createState() => _LocationTrackingScreenState();
}

class _LocationTrackingScreenState extends State<LocationTrackingScreen> {
  bool _saving = false;
  Future<void> _capture() async {
    final care = CareScope.of(context);
    final accountId = care.selfId;
    var accountChanged = false;
    void watchAccount() {
      if (care.selfId != accountId) accountChanged = true;
    }

    care.addListener(watchAccount);
    setState(() => _saving = true);
    try {
      await runElderAction(context, () async {
        final location = await DeviceActions.captureLocation();
        if (!mounted ||
            accountChanged ||
            accountId == null ||
            care.selfId != accountId) {
          throw StateError(
            trf(
              'تغيّر الحساب. حاول تحديد الموقع مرة أخرى.',
              'Account changed. Capture your location again.',
            ),
          );
        }
        await care.saveLocation(location);
      }, success: trf('تم حفظ الموقع', 'Location saved'));
    } finally {
      care.removeListener(watchAccount);
    }
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) {
    final care = CareScope.of(context),
        location = CareScope.of(context).snapshot.latestLocation;
    return ElderContentPage(
      title: trf('موقعي', 'My location'),
      loading: care.loading || _saving,
      error: care.error,
      onRefresh: care.refresh,
      children: [
        if (location == null)
          ElderEmpty(
            trf(
              'لم تتم مشاركة موقع من هذا الحساب بعد.',
              'No location has been shared from this account yet.',
            ),
            icon: Icons.location_off_outlined,
          )
        else
          ElderCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  trf('آخر موقع محفوظ', 'Last saved location'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(
                  '${location.latitude.toStringAsFixed(6)}, ${location.longitude.toStringAsFixed(6)}',
                  textDirection: TextDirection.ltr,
                ),
                Text(elderDateTime(location.capturedAt)),
                if (location.accuracy != null)
                  Text(
                    trf(
                      'دقة تقريبية: ${location.accuracy!.round()} متر',
                      'Approximate accuracy: ${location.accuracy!.round()} m',
                    ),
                  ),
                TextButton.icon(
                  onPressed: () => runElderAction(
                    context,
                    () => DeviceActions.openMap(
                      location.latitude,
                      location.longitude,
                    ),
                  ),
                  icon: const Icon(Icons.map_outlined),
                  label: Text(trf('فتح الخريطة', 'Open map')),
                ),
              ],
            ),
          ),
        ElderActionButton(
          label: _saving
              ? trf('جارٍ تحديد الموقع...', 'Getting location...')
              : trf(
                  'حفظ ومشاركة موقعي الحالي',
                  'Save and share my current location',
                ),
          icon: Icons.my_location,
          onPressed: _saving ? null : _capture,
        ),
        Text(
          trf(
            'يتم تحديد الموقع عند الضغط على الزر وبعد منح الإذن. لا يعمل تتبع مستمر في الخلفية. قد يكون آخر موقع محفوظ قديمًا.',
            'Location is captured when you press the button and grant permission. There is no continuous background tracking. A saved location may be outdated.',
          ),
        ),
      ],
    );
  }
}
