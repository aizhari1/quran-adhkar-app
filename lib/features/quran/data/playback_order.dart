/// Where a reading goes when one ayah's clip ends.
///
/// A clip is one ayah long, so listening to a passage means moving on at the
/// end of each clip and stopping cleanly at the last one. Kept apart from the
/// screen so the rule can be checked without a player or a device.
library;

/// The ayah index to play after the clip at [index] ends, or null when the
/// passage is over. [length] is the number of ayahs being read.
int? ayahIndexAfterClip(int index, int length) {
  if (length <= 0) return null;
  if (index < 0) return 0;
  if (index >= length - 1) return null;
  return index + 1;
}
