import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../care/care_models.dart';
import '../l10n/translations.dart';

/// Native operations run only after a person taps the corresponding action.
/// Location capture does not run or claim to track in the background.
class DeviceActions {
  DeviceActions._();

  static Future<CareLocation> captureLocation() async {
    if (!await Geolocator.isLocationServiceEnabled()) {
      throw StateError(
        trf(
          'فعّل خدمة الموقع ثم حاول مرة أخرى',
          'Enable location services and try again',
        ),
      );
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw StateError(
        trf(
          'الموقع غير متاح بدون إذن. يمكنك السماح به من إعدادات التطبيق',
          'Location permission is required. You can allow it in app settings',
        ),
      );
    }
    final position = await Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        timeLimit: Duration(seconds: 20),
      ),
    );
    return CareLocation(
      latitude: position.latitude,
      longitude: position.longitude,
      accuracy: position.accuracy,
      capturedAt: position.timestamp,
    );
  }

  static Future<void> dial(String phone) async {
    final number = phone.trim().replaceAll(RegExp(r'[\s()-]'), '');
    if (!RegExp(r'^\+?[0-9]{3,20}$').hasMatch(number)) {
      throw ArgumentError(
        trf('أضف رقم هاتف صحيحًا أولًا', 'Add a valid phone number first'),
      );
    }
    await _open(Uri(scheme: 'tel', path: number));
  }

  static Future<void> openMap(double latitude, double longitude) async {
    if (!latitude.isFinite ||
        !longitude.isFinite ||
        latitude.abs() > 90 ||
        longitude.abs() > 180) {
      throw ArgumentError('Invalid coordinates');
    }
    await _open(
      Uri.https('www.google.com', '/maps/search/', {
        'api': '1',
        'query': '$latitude,$longitude',
      }),
    );
  }

  static Future<void> shareText(String text) async {
    if (text.trim().isEmpty) return;
    await SharePlus.instance.share(ShareParams(text: text));
  }

  static Future<void> _open(Uri uri) async {
    if (!await launchUrl(uri, mode: LaunchMode.externalApplication)) {
      throw StateError(
        trf(
          'لا يوجد تطبيق متاح لفتح هذا الإجراء',
          'No app is available to open this action',
        ),
      );
    }
  }
}
