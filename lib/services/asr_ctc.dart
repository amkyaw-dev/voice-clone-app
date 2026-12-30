/// Greedy CTC decoding for the on-device ASR beam.
library;

/// Collapses the per-frame argmax token ids into a transcript string.
///
/// Implements classic greedy CTC: consecutive identical ids collapse to one,
/// the [blankId] token is dropped, and the OmniASR word separator token `|`
/// is turned into a space. Control tokens (`<pad>`, `<s>`… ) are skipped.
String greedyCtcText(
  List<int> tokenIds,
  Map<int, String> idToToken,
  int blankId,
) {
  final StringBuffer out = StringBuffer();
  int prev = -1;
  for (final int id in tokenIds) {
    if (id == prev) continue;
    prev = id;
    if (id == blankId) continue;
    final String? token = idToToken[id];
    if (token == null || token.startsWith('<')) continue;
    out.write(token);
  }
  return out
      .toString()
      .replaceAll('|', ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}