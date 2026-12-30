import 'file_store.dart';

Future<String> outputDirectory() async => throw UnsupportedError(
    'Saving files is only available in the Android app.');

Future<List<OutputFile>> listOutputs() async => const <OutputFile>[];

Future<void> deleteOutput(String path) async {}
