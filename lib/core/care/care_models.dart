import '../models/enums.dart';

enum CareDoseStatus { taken, missed }

enum CareReadingType {
  bloodPressure,
  heartRate,
  bloodSugar,
  weight,
  steps,
  sleep,
}

enum CareAlertKind { sos, fall, safeZoneExit, medicationMissed }

class CarePerson {
  final String id, fullName, phone, relationship, linkId;
  final UserRole role;
  const CarePerson({
    required this.id,
    required this.fullName,
    this.phone = '',
    this.relationship = '',
    this.linkId = '',
    required this.role,
  });
}

class CareSchedule {
  final String id, time;
  final List<int> weekdays;
  const CareSchedule({
    this.id = '',
    required this.time,
    this.weekdays = const [1, 2, 3, 4, 5, 6, 7],
  });
}

class CareMedication {
  final String id, elderId, name, dosage, instructions;
  final List<CareSchedule> schedules;
  final bool archived;
  final DateTime? startDate, endDate, createdAt;
  const CareMedication({
    this.id = '',
    this.elderId = '',
    required this.name,
    required this.dosage,
    this.instructions = '',
    this.schedules = const [],
    this.archived = false,
    this.startDate,
    this.endDate,
    this.createdAt,
  });
}

class CareDose {
  final String id, scheduleId, medicationId;
  final DateTime day;
  final CareDoseStatus status;
  const CareDose({
    required this.id,
    required this.scheduleId,
    required this.medicationId,
    required this.day,
    required this.status,
  });
}

class CareReading {
  final String id, elderId, unit, notes;
  final CareReadingType type;
  final double value;
  final double? secondaryValue;
  final DateTime measuredAt;
  const CareReading({
    this.id = '',
    this.elderId = '',
    required this.type,
    required this.value,
    this.secondaryValue,
    required this.unit,
    required this.measuredAt,
    this.notes = '',
  });
}

class CareContact {
  final String id, elderId, name, phone, relationship;
  final int priority;
  const CareContact({
    this.id = '',
    this.elderId = '',
    required this.name,
    required this.phone,
    this.relationship = '',
    this.priority = 0,
  });
}

class CareZone {
  final String id, elderId, name;
  final double latitude, longitude, radiusMeters;
  final bool enabled;
  const CareZone({
    this.id = '',
    this.elderId = '',
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.radiusMeters,
    this.enabled = true,
  });
}

class CareLocation {
  final double latitude, longitude;
  final double? accuracy;
  final DateTime capturedAt;
  const CareLocation({
    required this.latitude,
    required this.longitude,
    this.accuracy,
    required this.capturedAt,
  });
}

class CareAlert {
  final String id, elderId, message;
  final CareAlertKind kind;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final double? latitude, longitude;
  const CareAlert({
    required this.id,
    required this.elderId,
    required this.kind,
    required this.message,
    required this.createdAt,
    this.resolvedAt,
    this.latitude,
    this.longitude,
  });
  bool get resolved => resolvedAt != null;
}

class CareMedicalCard {
  final String elderId, bloodType, conditions, allergies, notes;
  const CareMedicalCard({
    this.elderId = '',
    this.bloodType = '',
    this.conditions = '',
    this.allergies = '',
    this.notes = '',
  });
}

class LinkCode {
  final String code;
  final DateTime expiresAt;
  const LinkCode({required this.code, required this.expiresAt});
}

class CareSnapshot {
  final String ownPhone;
  final List<CarePerson> peers;
  final List<CareMedication> medications;
  final List<CareDose> doses;
  final List<CareReading> readings;
  final List<CareContact> contacts;
  final List<CareZone> zones;
  final List<CareAlert> alerts;
  final CareMedicalCard? medicalCard;
  final CareLocation? latestLocation;
  const CareSnapshot({
    this.ownPhone = '',
    this.peers = const [],
    this.medications = const [],
    this.doses = const [],
    this.readings = const [],
    this.contacts = const [],
    this.zones = const [],
    this.alerts = const [],
    this.medicalCard,
    this.latestLocation,
  });
}
