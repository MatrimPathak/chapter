/// A book's place in its series for display: "3", "2.5", or `null` when it
/// has none. Whole numbers drop the ".0"; others keep at most two decimals.
String? formatSeriesNumber(double? position) {
  if (position == null || position.isNaN || position.isInfinite || position < 0) return null;
  if (position == position.roundToDouble()) return position.toInt().toString();
  final fixed = position.toStringAsFixed(2);
  return fixed.replaceFirst(RegExp(r'0+$'), '');
}
