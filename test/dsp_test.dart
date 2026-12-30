import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:myanmar_voice_studio/services/nara/nara_dsp.dart';

void main() {
  test('reflectPad mirrors without repeating the edge sample', () {
    final Float32List x = Float32List.fromList(
        const <double>[0.1, -0.2, 0.3, -0.4, 0.5, -0.6, 0.7]);
    final Float32List out = reflectPad(x, 2);
    expect(out,
        Float32List.fromList(const <double>[
          0.3, -0.2, 0.1, -0.2, 0.3, -0.4, 0.5, -0.6, 0.7, -0.6, 0.5,
        ]));
  });

  test('stftMagnitude matches the numpy/spectrogram_torch reference', () {
    final Float32List x = Float32List.fromList(
        const <double>[0.1, -0.2, 0.3, -0.4, 0.5, -0.6, 0.7]);
    // nfft=8 hop=4 with 2-sample reflect padding; expected magnitudes from
    // numpy rfft of the windowed frame: sqrt(re^2 + im^2 + 1e-6).
    final Float32List mag = stftMagnitude(x, nfft: 8, hop: 4, pad: 2);
    expect(mag.length, 5);
    const List<double> expected = <double>[
      0.029306, 0.043173, 0.112136, 0.683167, 1.22929,
    ];
    for (int i = 0; i < expected.length; i++) {
      expect(mag[i], closeTo(expected[i], 1e-5));
    }
  });
}
