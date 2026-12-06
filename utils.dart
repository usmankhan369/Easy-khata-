import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';

const kKhataCreamBg = Color(0xFFFAF7F0);
const kKhataCardBg = Color(0xFFFFFDF8);
const kKhataBorder = Color(0xFFE6DFD1);
const kKhataInk = Color(0xFF1A1A1A);
const kKhataTextDark = Color(0xFF121212);
const kKhataTextMuted = Color(0xFF4A4740);
const kKhataReceivable = Color(0xFF16845B);
const kKhataPayable = Color(0xFFE17A27);
const kKhataTintCream = Color(0xFFF0EAD6);
const kKhataTintAmber = Color(0xFFFFEEDC);
const kKhataTintBlue = Color(0xFFE8EDFF);
const kKhataTintRed = Color(0xFFFDECEC);

String normalizeKhataDigits(String input) {
  final buf = StringBuffer();
  for (final rune in input.runes) {
    if (rune >= 0x0660 && rune <= 0x0669) {
      buf.writeCharCode(0x0030 + (rune - 0x0660));
    } else if (rune >= 0x06F0 && rune <= 0x06F9) {
      buf.writeCharCode(0x0030 + (rune - 0x06F0));
    } else if (rune == 0x066C || rune == 0x060C || rune == 0x002C || rune == 0x0020) {
      // skip commas and spaces
    } else if (rune == 0x066B) {
      buf.write('.');
    } else if (rune == 0x2212 || rune == 0x2013) {
      buf.write('-');
    } else {
      buf.writeCharCode(rune);
    }
  }
  return buf.toString().trim();
}

num? parseKhataNumber(String? raw) {
  if (raw == null) return null;
  final cleaned = normalizeKhataDigits(raw);
  if (cleaned.isEmpty) return null;
  final parsed = num.tryParse(cleaned);
  if (parsed == null || parsed.isNaN || parsed.isInfinite) return null;
  if (parsed.abs() > 1e12) return null;
  return parsed;
}

String formatSouthAsianGrouping(String digitsOnly) {
  if (digitsOnly.length <= 3) return digitsOnly;
  final lastThree = digitsOnly.substring(digitsOnly.length - 3);
  var remaining = digitsOnly.substring(0, digitsOnly.length - 3);
  final groups = <String>[];
  while (remaining.length > 2) {
    groups.insert(0, remaining.substring(remaining.length - 2));
    remaining = remaining.substring(0, remaining.length - 2);
  }
  if (remaining.isNotEmpty) {
    groups.insert(0, remaining);
  }
  return '${groups.join(',')},$lastThree';
}

String formatKhataMoney(num value) {
  final safeValue = (value.isNaN || value.isInfinite) ? 0 : value;
  final isNeg = safeValue < 0;
  final absVal = safeValue.abs();
  final hasDecimals = (absVal - absVal.truncateToDouble()).abs() > 1e-6;
  final formattedNum = hasDecimals
      ? absVal.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '')
      : absVal.truncate().toString();
  final parts = formattedNum.split('.');
  final groupedInt = formatSouthAsianGrouping(parts[0]);
  final body = parts.length > 1 ? '$groupedInt.${parts[1]}' : groupedInt;
  return '${isNeg ? '-' : ''}Rs $body';
}

String formatKhataQty(num qty) {
  final safeQty = (qty.isNaN || qty.isInfinite) ? 0 : qty;
  final isNeg = safeQty < 0;
  final absVal = safeQty.abs();
  final hasDecimals = (absVal - absVal.truncateToDouble()).abs() > 1e-6;
  if (!hasDecimals) {
    return '${isNeg ? '-' : ''}${absVal.truncate()}';
  }
  final str = absVal.toStringAsFixed(2).replaceFirst(RegExp(r'\.?0+$'), '');
  return '${isNeg ? '-' : ''}$str';
}

String formatDisplayDate(DateTime date) =>
    '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';

String formatIsoDate(DateTime date) =>
    '${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';

DateTime startOfDay(DateTime d) => DateTime(d.year, d.month, d.day);

Color withAlphaFraction(Color color, double opacity) {
  final alpha = (opacity.clamp(0.0, 1.0) * 255).round();
  return color.withAlpha(alpha);
}

bool isValidLoosePhone(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return true;
  final normalized =
      normalizeKhataDigits(trimmed).replaceAll(RegExp(r'[\s\-()]'), '');
  return RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalized);
}

String sha256Hex(String input) {
  final bytes = Uint8List.fromList(utf8.encode(input));
  return _sha256BytesHex(bytes);
}

String _sha256BytesHex(Uint8List message) {
  const k = <int>[
    0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
    0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
    0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
    0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
    0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
    0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
    0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
    0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2,
  ];

  var h0 = 0x6a09e667;
  var h1 = 0xbb67ae85;
  var h2 = 0x3c6ef372;
  var h3 = 0xa54ff53a;
  var h4 = 0x510e527f;
  var h5 = 0x9b05688c;
  var h6 = 0x1f83d9ab;
  var h7 = 0x5be0cd19;

  final bitLen = message.length * 8;
  final padLen = ((message.length + 8) ~/ 64 + 1) * 64;
  final padded = Uint8List(padLen);
  padded.setRange(0, message.length, message);
  padded[message.length] = 0x80;

  final highBits = (bitLen ~/ 0x100000000) & 0xffffffff;
  final lowBits = bitLen & 0xffffffff;
  padded[padLen - 8] = (highBits >>> 24) & 0xff;
  padded[padLen - 7] = (highBits >>> 16) & 0xff;
  padded[padLen - 6] = (highBits >>> 8) & 0xff;
  padded[padLen - 5] = highBits & 0xff;
  padded[padLen - 4] = (lowBits >>> 24) & 0xff;
  padded[padLen - 3] = (lowBits >>> 16) & 0xff;
  padded[padLen - 2] = (lowBits >>> 8) & 0xff;
  padded[padLen - 1] = lowBits & 0xff;

  int rotr(int x, int n) => ((x >>> n) | (x << (32 - n))) & 0xffffffff;
  int add32(int a, int b) => (a + b) & 0xffffffff;

  final w = List<int>.filled(64, 0);

  for (var offset = 0; offset < padLen; offset += 64) {
    for (var i = 0; i < 16; i++) {
      final idx = offset + i * 4;
      w[i] = ((padded[idx] << 24) |
              (padded[idx + 1] << 16) |
              (padded[idx + 2] << 8) |
              padded[idx + 3]) &
          0xffffffff;
    }
    for (var i = 16; i < 64; i++) {
      final s0 = rotr(w[i - 15], 7) ^ rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
      final s1 = rotr(w[i - 2], 17) ^ rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
      w[i] = add32(add32(add32(w[i - 16], s0), w[i - 7]), s1);
    }

    var a = h0;
    var b = h1;
    var c = h2;
    var d = h3;
    var e = h4;
    var f = h5;
    var g = h6;
    var h = h7;

    for (var i = 0; i < 64; i++) {
      final s1 = rotr(e, 6) ^ rotr(e, 11) ^ rotr(e, 25);
      final ch = (e & f) ^ ((~e) & g);
      final temp1 = add32(add32(add32(add32(h, s1), ch), k[i]), w[i]);
      final s0 = rotr(a, 2) ^ rotr(a, 13) ^ rotr(a, 22);
      final maj = (a & b) ^ (a & c) ^ (b & c);
      final temp2 = add32(s0, maj);

      h = g;
      g = f;
      f = e;
      e = add32(d, temp1);
      d = c;
      c = b;
      b = a;
      a = add32(temp1, temp2);
    }

    h0 = add32(h0, a);
    h1 = add32(h1, b);
    h2 = add32(h2, c);
    h3 = add32(h3, d);
    h4 = add32(h4, e);
    h5 = add32(h5, f);
    h6 = add32(h6, g);
    h7 = add32(h7, h);
  }

  final out = StringBuffer();
  for (final v in [h0, h1, h2, h3, h4, h5, h6, h7]) {
    out.write((v >>> 0).toRadixString(16).padLeft(8, '0'));
  }
  return out.toString();
}
