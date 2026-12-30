import 'file_store_io.dart' if (dart.library.html) 'file_store_web.dart' as impl;

/// Folder where downloads, subtitles and rendered media are written.
Future<String> outputDirectory() => impl.outputDirectory();
