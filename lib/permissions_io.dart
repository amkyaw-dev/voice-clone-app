/// Non-web build: permissions are requested by the native Android layer.
Future<bool> requestNotificationPermission() async => false;

Future<bool> requestStoragePermission() async => false;
