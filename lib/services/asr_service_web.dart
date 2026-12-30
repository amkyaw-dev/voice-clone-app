/// The web build has no bundled ONNX Runtime or recorder, so dictation is
/// disabled there; users can still add notes by typing.
bool get asrSupported => false;

Future<String> transcribeWav({
  required String modelDir,
  required List<int> wavBytes,
}) async {
  throw UnsupportedError(
      'Speech to text needs the on-device ONNX engine (Android only).');
}