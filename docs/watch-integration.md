# Infinix XW3E and Elder Care — 2026-12-12

## Confirmed

The manufacturer's [XWATCH 3 WE specifications](https://www.infinixmobility.com/specs/xwatch-3-we) identify My Health as the companion application and list Bluetooth 5.2, heart rate, blood oxygen, sleep tracking and breathing exercises. The manufacturer uses an `xw3e_family.png` product image for this model. The [official Android application](https://play.google.com/store/apps/details?id=com.transsion.healthlife) is My Health by Transsion Holdings, package `com.transsion.healthlife`.

## Not established

The public manufacturer specifications and official app listing do not provide an integration contract for Elder Care: no confirmed public SDK/API, Health Connect interoperability, documented standard Bluetooth heart-rate service, or access to a raw accelerometer/gyroscope stream was found. This is an absence of verified support, not proof that every possible integration is impossible. Pairing with My Health alone does not establish any of those capabilities.

A fall classifier needs access to compatible movement samples; the displayed step count or heart-rate readings alone do not establish access to that input. No XW3E integration or automatic fall detection is included in the current app.

## Next evidence needed

1. Pair the actual XW3E with official My Health and inspect its data-sharing/integration settings.
2. If a supported sharing path exists, confirm exactly which record types and timestamps it exposes before implementing import and deduplication.
3. If considering direct Bluetooth, inspect services on the actual device with permission; support cannot be inferred from Bluetooth version alone.
4. Establish accessible motion data before selecting a fall dataset/model and do not claim this watch supports the classifier until verified on hardware.

Until that evidence exists, watch integration remains an unconfirmed dependency and should not determine the project's delivery schedule.
