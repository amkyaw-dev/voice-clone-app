/// Model weight files hosted on HuggingFace, grouped per downloadable pack.
library;

class ModelFileSpec {
  const ModelFileSpec(this.remotePath, this.bytes, {this.localPath});

  final String remotePath;
  final int bytes;

  /// Overrides the relative path inside the pack directory when set.
  final String? localPath;

  String get target => localPath ?? remotePath;

  String urlFor(String repo) =>
      'https://huggingface.co/$repo/resolve/main/$remotePath';
}

class ModelPackSpec {
  const ModelPackSpec({
    required this.id,
    required this.repo,
    required this.files,
  });

  final String id;
  final String repo;
  final List<ModelFileSpec> files;

  int get totalBytes =>
      files.fold<int>(0, (int a, ModelFileSpec f) => a + f.bytes);
}

const Map<String, ModelPackSpec> kModelPackSpecs = <String, ModelPackSpec>{
  'nara_shoon': ModelPackSpec(
    id: 'nara_shoon',
    repo: 'YeeNyunn/nara-mini-v1',
    files: <ModelFileSpec>[
      ModelFileSpec('onnx/shoon/encoder.onnx', 78268090),
      ModelFileSpec('onnx/shoon/decoder.onnx', 111686677),
      ModelFileSpec('onnx/shoon/voice.json', 40669),
    ],
  ),
  'nara_thazin': ModelPackSpec(
    id: 'nara_thazin',
    repo: 'YeeNyunn/nara-mini-v1',
    files: <ModelFileSpec>[
      ModelFileSpec('onnx/thazin/encoder.onnx', 78268090),
      ModelFileSpec('onnx/thazin/decoder.onnx', 111686677),
      ModelFileSpec('onnx/thazin/voice.json', 46149),
    ],
  ),
  'nara_ko_banyar': ModelPackSpec(
    id: 'nara_ko_banyar',
    repo: 'YeeNyunn/nara-mini-v1',
    files: <ModelFileSpec>[
      ModelFileSpec('onnx/ko-banyar/encoder.onnx', 78268090),
      ModelFileSpec('onnx/ko-banyar/decoder.onnx', 111686677),
      ModelFileSpec('onnx/ko-banyar/voice.json', 46161),
    ],
  ),
  'nara_htet_myat': ModelPackSpec(
    id: 'nara_htet_myat',
    repo: 'YeeNyunn/nara-mini-v1',
    files: <ModelFileSpec>[
      ModelFileSpec('onnx/htet-myat/encoder.onnx', 78268090),
      ModelFileSpec('onnx/htet-myat/decoder.onnx', 111686677),
      ModelFileSpec('onnx/htet-myat/voice.json', 46300),
    ],
  ),
  'myanmar_tts': ModelPackSpec(
    id: 'myanmar_tts',
    repo: 'freococo/MyanmarTTS',
    files: <ModelFileSpec>[
      ModelFileSpec('model_fp16.pt', 63195406),
      ModelFileSpec('vocos.pt', 56666508),
      ModelFileSpec('vocab.txt', 352),
      ModelFileSpec('config.json', 777),
      ModelFileSpec('symbols.py', 1421),
      ModelFileSpec('burmese.py', 1263),
    ],
  ),
  'openvoice': ModelPackSpec(
    id: 'openvoice',
    repo: 'myshell-ai/OpenVoice',
    files: <ModelFileSpec>[
      ModelFileSpec('checkpoints/converter/checkpoint.pth', 131327338),
      ModelFileSpec('checkpoints/converter/config.json', 850),
      ModelFileSpec('checkpoints/base_speakers/EN/checkpoint.pth', 160467309),
      ModelFileSpec('checkpoints/base_speakers/EN/config.json', 1974),
      ModelFileSpec('checkpoints/base_speakers/EN/en_default_se.pth', 1789),
      ModelFileSpec('checkpoints/base_speakers/EN/en_style_se.pth', 1783),
    ],
  ),
};
