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

  /// Folder inside the pack that holds the weights (`onnx/shoon` for the Nara
  /// voices); empty when the files sit at the pack root.
  String get modelSubdir {
    final String target = files.first.target;
    final int slash = target.lastIndexOf('/');
    return slash < 0 ? '' : target.substring(0, slash);
  }
}

/// Voice chip name -> downloadable Nara pack id. The "Myanmar TTS" chips
/// (Pa Pa / Oo Chit / Pan Pan) are served by the closest Nara voices.
const Map<String, String> kVoicePackIds = <String, String>{
  'Pa Pa': 'nara_shoon',
  'Oo Chit': 'nara_thazin',
  'Pan Pan': 'nara_ko_banyar',
  'Shoon': 'nara_shoon',
  'Thazin': 'nara_thazin',
  'Ko Banyar': 'nara_ko_banyar',
  'Htet Myat': 'nara_htet_myat',
};

/// Models-screen labels: pack id -> (title, subtitle). The Myanmar TTS voices
/// (Pa Pa / Oo Chit / Pan Pan) are served by the Nara Mini v1 packs, so both
/// names are shown — users look for "Myanmar TTS" in the download list.
const Map<String, (String, String)> kModelPackLabels =
    <String, (String, String)>{
  'nara_shoon': (
    'Myanmar TTS · Pa Pa',
    'Nara Mini v1 · Shoon — Myanmar + English (ONNX)'
  ),
  'nara_thazin': (
    'Myanmar TTS · Oo Chit',
    'Nara Mini v1 · Thazin — Myanmar + English (ONNX)'
  ),
  'nara_ko_banyar': (
    'Myanmar TTS · Pan Pan',
    'Nara Mini v1 · Ko Banyar — Myanmar + English (ONNX)'
  ),
  'nara_htet_myat': (
    'Nara Mini v1 · Htet Myat',
    'Myanmar + English voice (ONNX)'
  ),
  'openvoice': (
    'OpenVoice · Tone Converter',
    'tone_extract + tone_color (OpenVoice V2 ONNX)'
  ),
  'asr': (
    'Auto Write · Speech to Text',
    'omniASR-CTC-300M int8 ONNX — Myanmar + multilingual'
  ),
};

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
  // No 'myanmar_tts' pack: the Myanmar TTS voices run on the Nara Mini v1
  // ONNX engine (tts_service_io.dart). The old StableTTS .pt weights cannot
  // run on Android, so they are not downloadable.
  // OpenVoice V2 tone color converter (speaker encoder + tone converter).
  'openvoice': ModelPackSpec(
    id: 'openvoice',
    repo: 'Hinotsuba/OpenVoice-ONNX-v2',
    files: <ModelFileSpec>[
      ModelFileSpec('tone_color.onnx', 157196170),
      ModelFileSpec('tone_extract.onnx', 3364792),
      ModelFileSpec('tone_config.json', 838),
    ],
  ),
  // On-device speech recognition for the Auto Writing page. The int8 ONNX
  // export keeps the CTC-300M model small enough to download on a phone.
  'asr': ModelPackSpec(
    id: 'asr',
    repo: 'SajayR/omniasr-ctc-300m-forced-aligner',
    files: <ModelFileSpec>[
      ModelFileSpec('onnx/model_quantized.onnx', 366697972),
      ModelFileSpec('vocab.json', 134444),
      ModelFileSpec('preprocessor_config.json', 213),
    ],
  ),
};
