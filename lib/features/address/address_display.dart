const String _hexPrefix = '0x';
const String _ellipsis = '…';
const int _truncateThreshold = 12;
const int _shortHeadLength = 4;
const int _longHeadLength = 6;
const int _tailLength = 4;
const double _compactScaleFactorThreshold = 1.6;

/// Formats a wallet address for display in a fixed-height list cell.
///
/// A `0x` prefix (if present) is always preserved. The remaining part of
/// the address is left untouched when it is short enough to fit
/// (`<= 12` characters). Otherwise it is truncated to a head and a tail
/// separated by an ellipsis, with the head length depending on
/// [textScaleFactor] so that larger accessibility text sizes get a
/// shorter, more compact representation.
String formatAddressForCell(String address, double textScaleFactor) {
  final hasHexPrefix = address.startsWith(_hexPrefix);
  final prefix = hasHexPrefix ? _hexPrefix : '';
  final mainPart = hasHexPrefix ? address.substring(_hexPrefix.length) : address;

  if (mainPart.length <= _truncateThreshold) {
    return address;
  }

  final headLength = textScaleFactor >= _compactScaleFactorThreshold
      ? _shortHeadLength
      : _longHeadLength;

  final head = mainPart.substring(0, headLength);
  final tail = mainPart.substring(mainPart.length - _tailLength);

  return '$prefix$head$_ellipsis$tail';
}
