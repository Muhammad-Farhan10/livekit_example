/// LiveKit + Nosmai credentials for the demo.
///
/// Replace these with your own:
///  - [liveKitServerUrl] / [liveKitToken]: from your LiveKit project.
///  - [nosmaiLicenseKey]: from your Nosmai dashboard.
class AppConfig {
  static const liveKitServerUrl = 'wss://testing-lg2ykczm.livekit.cloud';
  static const liveKitToken =
      'eyJhbGciOiJIUzI1NiJ9.eyJuYW1lIjoiVGVzdCBVc2VyIChIb3N0KSIsInZpZGVvIjp7InJvb21Kb2luIjp0cnVlLCJyb29tIjoidGVzdC1yb29tIiwiY2FuUHVibGlzaCI6dHJ1ZSwiY2FuU3Vic2NyaWJlIjp0cnVlLCJjYW5QdWJsaXNoRGF0YSI6dHJ1ZX0sImlzcyI6IkFQSVJQOEt3aHdlUGlQMyIsImV4cCI6MTc4MjEzNTE4NiwibmJmIjoxNzgyMTEzNTg2LCJzdWIiOiJzdHJlYW1lci11c2VyMSJ9.p63IUhtJyFvrKWD2_7a6TU_5uEA_jjC1XlBa2w5rBvU';

  // Android Nosmai license key (use the iOS one when building for iOS).
  static const nosmaiLicenseKey =
      'NOSMAI-ef63ec592f26568a51685e365af7b32db0b2dc9c90b33eab';
}
