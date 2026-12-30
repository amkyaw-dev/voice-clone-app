import 'permissions_io.dart' if (dart.library.html) 'permissions_web.dart' as impl;

Future<bool> requestNotificationPermission() => impl.requestNotificationPermission();

Future<bool> requestStoragePermission() => impl.requestStoragePermission();
