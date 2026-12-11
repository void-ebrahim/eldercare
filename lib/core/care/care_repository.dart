import 'care_models.dart';

abstract class CareRepository {
  Future<CareSnapshot> load(String selfId, String? elderId);
  Future<CarePerson> previewLink(String code);
  Future<void> redeemLink(String code, String relationship);
  Future<LinkCode> issueLinkCode();
  Future<void> revokeLink(String linkId);
  Future<void> saveMedication(String elderId, CareMedication medication);
  Future<void> archiveMedication(String id);
  Future<void> recordDose(
    String scheduleId,
    DateTime day,
    CareDoseStatus status,
  );
  Future<void> saveMedicalCard(String elderId, CareMedicalCard card);
  Future<void> saveContact(String elderId, CareContact contact);
  Future<void> deleteContact(String id);
  Future<void> saveReading(String elderId, CareReading reading);
  Future<void> deleteReading(String id);
  Future<void> saveZone(String elderId, CareZone zone);
  Future<void> deleteZone(String id);
  Future<void> saveLocation(CareLocation location);
  Future<void> sendSos(String message, CareLocation? location);
  Future<void> resolveAlert(String id);
  Future<void> saveOwnProfile(String fullName, String phone);
}
