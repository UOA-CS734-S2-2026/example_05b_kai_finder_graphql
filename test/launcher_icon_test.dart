// The check that stops you shipping the default Flutter logo.
//
// Not a widget test, because a launcher icon is not a widget. It is a set of
// files that the Android build packages up, so this reads them off disk and
// asks two questions: are they the right shape, and are they still the ones
// that came with `flutter create`?
//
// It is worth having precisely because the failure is invisible during
// development. Nothing crashes, no test goes red, the app runs perfectly, and
// the only symptom is a blue Flutter logo sitting on the marker's home screen.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// What `flutter create` ships. If a file still hashes to one of these, nobody
// has replaced it.
const stockFlutterIcons = <String>{
  'f1553769', // mdpi
  '7229dac1', // hdpi
  '197d5c7b', // xhdpi
  'e20fe734', // xxhdpi
  'a88f3c1f', // xxxhdpi
};

// Density buckets and the size Android expects in each. 48dp, scaled.
const expectedSizes = <String, int>{
  'mdpi': 48,
  'hdpi': 72,
  'xhdpi': 96,
  'xxhdpi': 144,
  'xxxhdpi': 192,
};

void main() {
  group('the launcher icon', () {
    for (final entry in expectedSizes.entries) {
      test('exists at ${entry.key} and is ${entry.value}px square', () {
        final file = File(
          'android/app/src/main/res/mipmap-${entry.key}/ic_launcher.png',
        );
        expect(file.existsSync(), isTrue, reason: '${file.path} is missing');

        final size = _pngSize(file);
        expect(size.width, entry.value);
        expect(size.height, entry.value);
      });
    }

    test('is not the Flutter default any more', () {
      for (final density in expectedSizes.keys) {
        final file = File(
          'android/app/src/main/res/mipmap-$density/ic_launcher.png',
        );
        final digest = _shortHash(file.readAsBytesSync());
        expect(
          stockFlutterIcons.contains(digest),
          isFalse,
          reason: 'mipmap-$density is still the stock Flutter logo',
        );
      }
    });

    test('has adaptive layers, including one for themed icons', () {
      final xml = File(
        'android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml',
      );
      expect(xml.existsSync(), isTrue, reason: 'no adaptive icon was generated');

      final text = xml.readAsStringSync();
      expect(text, contains('<background'));
      expect(text, contains('<foreground'));
      // Android 13 and up tints this one to match the user's wallpaper.
      expect(text, contains('<monochrome'));
    });
  });
}

// A PNG's width and height are the first eight bytes of the IHDR chunk, which
// always starts at offset 16. No package needed to read that.
({int width, int height}) _pngSize(File file) {
  final bytes = file.readAsBytesSync();
  int be32(int at) =>
      (bytes[at] << 24) | (bytes[at + 1] << 16) | (bytes[at + 2] << 8) | bytes[at + 3];
  return (width: be32(16), height: be32(20));
}

// Enough of a fingerprint to tell "replaced" from "untouched", without pulling
// in a crypto package for it.
String _shortHash(List<int> bytes) {
  var hash = 0x811c9dc5;
  for (final b in bytes) {
    hash = ((hash ^ b) * 0x01000193) & 0xFFFFFFFF;
  }
  return hash.toRadixString(16).padLeft(8, '0');
}
