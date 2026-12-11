# Shared care API

Import `core/care/care_models.dart`, `care_controller.dart`, `care_scope.dart`.
`CareScope.of(context)` supplies `CareController`. All write methods return Future<void>,
throw on failure, and refresh on success. Screens own submission state and catch errors.
`refresh()` catches load failure into `error` and `loading`; pull-to-refresh is available.
An empty snapshot means no real data. No prototype values are inserted.

Controller properties: profile AccountProfile?, selfId String?, isElder bool,
loading bool, error String?, snapshot CareSnapshot, selectedElderId String?,
selectedPerson CarePerson?. Elder targets self; caregiver targets selected linked elder.
Use selectElder(id) to load another linked elder. `snapshot.peers` lists linked people;
each CarePerson has id/fullName/phone/role/relationship/linkId. Revoke uses linkId.

All constructors and exact controller signatures are in the source skeletons now.
Blank model id means new row. CareMedication schedules are CareSchedule(id,time,weekdays),
where time is HH:mm and weekdays are DateTime weekday integers1..7. Preserve saved
schedule ids during edits so dose history retains identity. Add blank ids only for new times.
CareDose binds scheduleId+day and status taken/missed. DateTime day is date-only.
readings: type,value,secondaryValue?,unit,measuredAt,notes. BP stores systolic in value
and diastolic in secondaryValue. Contacts: name,phone,relationship,priority. Zones:
name,latitude,longitude,radiusMeters,enabled. MedicalCard: bloodType,conditions,allergies,notes.
Alerts: kind,message,createdAt,resolvedAt?,latitude?,longitude?; resolved getter.
Location: latitude,longitude,accuracy?,capturedAt. LinkCode: code,expiresAt.

Methods: previewLink(code)->CarePerson (preview only), redeemLink(code,relationship),
issueLinkCode()->LinkCode, revokeLink(linkId), save/archiveMedication, recordDose,
saveMedicalCard, save/deleteContact, save/deleteReading, save/deleteZone, saveLocation,
sendSos(message named optional,location named optional), resolveAlert, saveOwnProfile(name,phone).
Caregiver may read linked elder data and edit zones/resolve alerts; elder owns medical writes.
