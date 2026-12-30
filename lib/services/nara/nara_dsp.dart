import 'dart:math' as math;
import 'dart:typed_data';

/// DSP helpers that match the Python reference used to build the Nara Mini
/// and OpenVoice ONNX graphs (torch.stft / spectrogram_torch conventions).

/// Linear-interpolation resample (soxr-style quality is not needed).
Float32List resampleLinear(Float32List x, int srIn, int srOut) {
  if (srIn == srOut || x.length == 0 || srIn == 0) return x;
  final int nOut = (x.length * srOut / srIn).round();
  if (nOut <= 1) return Float32List.fromList(x);
  final Float32List out = Float32List(nOut);
  final double step = (x.length - 1) / (nOut - 1);
  for (int i = 0; i < nOut; i++) {
    final double pos = i * step;
    final int a = pos.floor();
    final int b = a + 1 < x.length ? a + 1 : x.length - 1;
    final double frac = pos - a;
    out[i] = x[a] * (1 - frac) + x[b] * frac;
  }
  return out;
}

/// Periodic Hann window; matches `torch.hann_window(n)`.
Float32List torchHann(int n) {
  final Float32List w = Float32List(n);
  for (int i = 0; i < n; i++) {
    w[i] = 0.5 - 0.5 * math.cos(2 * math.pi * i / n);
  }
  return w;
}

/// Keeps [-1, 1] (spectrogram_torch asserts it); scales loud input down.
Float32List normalizeLevel(Float32List x) {
  double peak = 0;
  for (final double v in x) {
    final double a = v.abs();
    if (a > peak) peak = a;
  }
  if (peak > 1.0 && peak > 0) {
    final double g = 0.95 / peak;
    for (int i = 0; i < x.length; i++) {
      x[i] *= g;
    }
  }
  return x;
}

Float32List _fftMagnitude(Float32List real) {
  final int n = real.length;
  final Float64List re = Float64List(n);
  final Float64List im = Float64List(n);
  for (int i = 0; i < n; i++) {
    re[i] = real[i];
  }
  for (int i = 1, j = 0; i < n; i++) {
    int bit = n >> 1;
    for (; (j & bit) != 0; bit >>= 1) {
      j ^= bit;
    }
    j ^= bit;
    if (i < j) {
      final double tr = re[i];
      re[i] = re[j];
      re[j] = tr;
      final double ti = im[i];
      im[i] = im[j];
      im[j] = ti;
    }
  }
  for (int len = 2; len <= n; len <<= 1) {
    final double ang = -2 * math.pi / len;
    final double wRe = math.cos(ang);
    final double wIm = math.sin(ang);
    for (int i = 0; i < n; i += len) {
      double cwRe = 1, cwIm = 0;
      for (int k = 0; k < len ~/ 2; k++) {
        final int a = i + k, b = i + k + len ~/ 2;
        final double ur = re[b] * cwRe - im[b] * cwIm;
        final double ui = re[b] * cwIm + im[b] * cwRe;
        re[b] = re[a] - ur;
        im[b] = im[a] - ui;
        re[a] += ur;
        im[a] += ui;
        final double nwRe = cwRe * wRe - cwIm * wIm;
        final double nwIm = cwRe * wIm + cwIm * wRe;
        cwRe = nwRe;
        cwIm = nwIm;
      }
    }
  }
  final int bins = n ~/ 2 + 1;
  final Float32List mag = Float32List(bins);
  for (int k = 0; k < bins; k++) {
    mag[k] = math.sqrt(re[k] * re[k] + im[k] * im[k] + 1e-6);
  }
  return mag;
}

/// Mirrors [x] by [pad] samples on both sides without repeating the edge
/// sample (numpy/torch `mode='reflect'`).
Float32List reflectPad(Float32List x, int pad) {
  final int n = x.length;
  if (n <= 1 || pad <= 0) return x;
  final Float32List out = Float32List(n + 2 * pad);
  for (int i = 0; i < out.length; i++) {
    int idx = i - pad;
    while (idx < 0 || idx >= n) {
      if (idx < 0) idx = -idx;
      if (idx >= n) idx = 2 * n - 2 - idx;
    }
    out[i] = x[idx];
  }
  return out;
}

/// STFT magnitude spectrogram, channels-last: `frames x (nfft~/2+1)`.
/// Mirrors `spectrogram_torch(center=false, onesided=true)`; [pad] adds the
/// reflect padding upstream applies on both sides.
Float32List stftMagnitude(Float32List x,
    {int nfft = 1024, int hop = 256, int pad = 0}) {
  final int bins = nfft ~/ 2 + 1;
  x = reflectPad(x, pad);
  if (x.length < nfft) {
    final Float32List padded = Float32List(nfft)..setAll(0, x);
    x = padded;
  }
  final int frames = (x.length - nfft) ~/ hop + 1;
  final Float32List win = torchHann(nfft);
  final Float32List out = Float32List(frames * bins);
  final Float32List frameBuf = Float32List(nfft);
  for (int f = 0; f < frames; f++) {
    final int base = f * hop;
    for (int i = 0; i < nfft; i++) {
      frameBuf[i] = x[base + i] * win[i];
    }
    final Float32List mag = _fftMagnitude(frameBuf);
    out.setRange(f * bins, f * bins + bins, mag);
  }
  return out;
}

/// Transposes a channels-last `frames x bins` spectrogram into
/// `bins x frames` (channels-first) for the VITS leg of the converter.
Float32List transposeBinsFirst(Float32List mag, int frames, int bins) {
  final Float32List out = Float32List(frames * bins);
  for (int f = 0; f < frames; f++) {
    for (int b = 0; b < bins; b++) {
      out[b * frames + f] = mag[f * bins + b];
    }
  }
  return out;
}

/// Decodes a 16-bit PCM WAV file (mono or stereo) to floats + sample rate.
({Float32List samples, int rate}) decodeWav16(List<int> bytes) {
  final ByteData data = ByteData.view(Uint8List.fromList(bytes).buffer);
  int off = 12;
  int rate = 22050;
  int channels = 1;
  int bits = 16;
  while (off + 8 <= data.lengthInBytes) {
    final int chunkLen = data.getUint32(off + 4, Endian.little);
    if (chunkLen < 0 || off + 8 + chunkLen > data.lengthInBytes) break;
    final String id = String.fromCharCodes(
        bytes.sublist(off, off + 4).map((int c) => c & 0xFF));
    if (id == 'fmt ' && chunkLen >= 16) {
      channels = data.getUint16(off + 10, Endian.little);
      rate = data.getUint32(off + 12, Endian.little);
      bits = data.getUint16(off + 22, Endian.little);
    } else if (id == 'data') {
      final int n = chunkLen ~/ 2;
      final Float32List samples = Float32List(n ~/ channels);
      for (int i = 0; i < samples.length; i++) {
        int sum = 0;
        for (int c = 0; c < channels; c++) {
          sum += data.getInt16(off + 8 + (i * channels + c) * 2, Endian.little);
        }
        final double v = sum / (32768.0 * channels);
        samples[i] = v.clamp(-1.0, 1.0);
      }
      return (samples: samples, rate: rate);
    }
    off += 8 + chunkLen;
  }
  throw StateError('No PCM16 data chunk in WAV ($bits bits).');
}

/// Encodes mono float32 samples into a 16-bit PCM WAV byte buffer.
Uint8List encodeWav16(Float32List samples, int rate) {
  final int bytes = samples.length * 2;
  final ByteData data = ByteData(44 + bytes);
  void w(int o, int v) => data.setUint32(o, v, Endian.little);
  void w16(int o, int v) => data.setUint16(o, v & 0xFFFF, Endian.little);
  data.setUint32(0, 0x46464952, Endian.little); // RIFF
  w(4, 36 + bytes);
  data.setUint32(8, 0x45564157, Endian.little); // WAVE
  data.setUint32(12, 0x20746D66, Endian.little); // fmt
  w(16, 16);
  w16(20, 1);
  w16(22, 1);
  w(24, rate);
  w(28, rate * 2);
  w16(32, 2);
  w16(34, 16);
  data.setUint32(36, 0x61746164, Endian.little); // data
  w(40, bytes);
  for (int i = 0; i < samples.length; i++) {
    final int v = (samples[i] * 32767.0).clamp(-32768.0, 32767.0).round();
    data.setInt16(44 + i * 2, v, Endian.little);
  }
  return data.buffer.asUint8List();
}