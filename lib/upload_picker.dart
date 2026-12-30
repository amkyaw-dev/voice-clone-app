import 'upload_io.dart' if (dart.library.html) 'upload_web.dart' as impl;
import 'upload_model.dart';

export 'upload_model.dart';

/// Opens the system picker limited to [extensions] and returns the text file.
Future<PickedText?> pickTextFile(List<String> extensions) =>
    impl.pickTextFile(extensions);
