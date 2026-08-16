// Turns a colour logo into the flat silhouette Android wants for a themed
// (monochrome) launcher icon.
//
// Not part of the app, and not something the lab asks you to run: this is the
// record of how assets/icon/kai_finder_monochrome.png was made, so it is
// reproducible rather than a mystery binary in the repo. Point it at your own
// team's logo if you would rather not hand-draw a silhouette:
//
//   dart run tool/make_monochrome_icon.dart in.png out.png
//
// A monochrome layer carries SHAPE only. Android throws the colours away and
// tints whatever is opaque, so the whole job is deciding which pixels are the
// mark and which are holes in it.

import 'dart:io';

import 'package:image/image.dart';

void main(List<String> args) {
  if (args.length != 2) {
    stderr.writeln('usage: dart run tool/make_monochrome_icon.dart <in.png> <out.png>');
    exit(64);
  }

  final source = decodePng(File(args[0]).readAsBytesSync());
  if (source == null) {
    stderr.writeln('${args[0]} is not a PNG this can read.');
    exit(65);
  }

  final out = Image(width: source.width, height: source.height, numChannels: 4);
  var opaque = 0;

  for (final p in source) {
    // Alpha FIRST. The mark is antialiased, so its edge pixels are pale and
    // barely there at the same time. Testing colour before alpha reads them as
    // part of the bowl and eats the outline.
    final inside = p.a >= 128;

    // The bowl and the steam are opaque near-white. They are holes in the
    // shape rather than part of it, so they have to come out transparent or
    // the silhouette is a featureless blob.
    final isCutout = p.r > 225 && p.g > 225 && p.b > 225;

    if (inside && !isCutout) {
      out.setPixelRgba(p.x, p.y, 255, 255, 255, 255);
      opaque++;
    } else {
      out.setPixelRgba(p.x, p.y, 255, 255, 255, 0);
    }
  }

  File(args[1]).writeAsBytesSync(encodePng(out));
  final pct = (100 * opaque / (source.width * source.height)).toStringAsFixed(1);
  stdout.writeln('wrote ${args[1]}: $pct% opaque');
}
