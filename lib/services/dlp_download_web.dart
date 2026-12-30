import 'dlp_service.dart';

Future<String> dlpDownload(
  String link, {
  required String fileName,
  void Function(double progress)? onProgress,
}) async {
  throw const DlpException('Bot download is Android only.');
}
