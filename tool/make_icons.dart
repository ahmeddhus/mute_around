// Generates the app and tray / menu-bar icons:
//
//   dart run tool/make_icons.dart
//
// App icon: a white microphone with sound waves fading outwards (the noise
// around the voice going quiet) on a purple rounded square.
// - macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_*.png: 16–1024
//   px, on Apple's icon grid (the square fills 824/1024, with a soft shadow).
// - windows/runner/resources/app_icon.ico: 16–256 px, nearly full bleed.
//
// Tray icons, in assets/tray/:
// - tray_icon_macos_template.png: a black microphone on transparency, 36×36
//   (18 pt @2x). macOS treats it as a template image and tints it for the
//   menu bar's light or dark appearance.
// - tray_icon.ico: a white microphone on a purple disc, 16/32/48 px, for the
//   Windows notification area (readable on light and dark taskbars).
//
// Everything is drawn from signed distance fields of simple shapes, so the
// output is reproducible, anti-aliased at every size and carries no
// third-party rights. No dependencies: PNG and ICO are written by hand.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

void main() {
  final root = Platform.script.resolve('..');

  final macos = Directory.fromUri(
    root.resolve('macos/Runner/Assets.xcassets/AppIcon.appiconset/'),
  );
  for (final size in [16, 32, 64, 128, 256, 512, 1024]) {
    File(
      '${macos.path}/app_icon_$size.png',
    ).writeAsBytesSync(_png(size, _render(size, _macosAppIcon)));
  }

  File.fromUri(root.resolve('windows/runner/resources/app_icon.ico'))
      .writeAsBytesSync(
        _ico({
          for (final s in [16, 24, 32, 48, 64, 128, 256])
            s: _png(s, _render(s, _windowsAppIcon)),
        }),
      );

  final tray = Directory.fromUri(root.resolve('assets/tray/'))
    ..createSync(recursive: true);
  File(
    '${tray.path}/tray_icon_macos_template.png',
  ).writeAsBytesSync(_png(36, _render(36, _trayTemplate)));
  File('${tray.path}/tray_icon.ico').writeAsBytesSync(
    _ico({
      for (final s in [16, 32, 48]) s: _png(s, _render(s, _trayWindows)),
    }),
  );

  stdout.writeln('Wrote app icons and ${tray.path}');
}

// ---------------------------------------------------------------------------
// Icons. Each shader returns the premultiplied colour of point (x, y) in a
// unit square; `px` is the size of one pixel in those units.

typedef _Shader = _Rgba Function(double x, double y, double px);

const _purpleTop = _Rgba.opaque(0x7C, 0x5E, 0xF2);
const _purpleBottom = _Rgba.opaque(0x48, 0x2B, 0xB4);
const _trayPurple = _Rgba.opaque(0x5B, 0x3F, 0xC4);
const _white = _Rgba.opaque(255, 255, 255);
const _black = _Rgba.opaque(0, 0, 0);

/// Apple's grid: an 824/1024 rounded square, centred, with a soft shadow.
_Rgba _macosAppIcon(double x, double y, double px) =>
    _appIcon(x, y, px, inset: 100 / 1024, shadow: true);

/// Windows icons have no platform mask, so use (almost) the whole tile.
_Rgba _windowsAppIcon(double x, double y, double px) =>
    _appIcon(x, y, px, inset: 1 / 32, shadow: false);

_Rgba _appIcon(
  double x,
  double y,
  double px, {
  required double inset,
  required bool shadow,
}) {
  final half = 0.5 - inset;
  final radius = half * 0.45;
  final tile = _roundedSquare(x - 0.5, y - 0.5, half, radius);

  var out = _Rgba.transparent;
  if (shadow) {
    // Blurred copy of the tile, a little lower.
    final d = _roundedSquare(x - 0.5, y - 0.5 - 0.012, half, radius);
    final a = 0.35 * (1 - _smoothstep(-0.01, 0.03, d));
    out = _black.withAlpha(a);
  }

  // Map the tile onto the glyph's unit square.
  final u = 0.5 + (x - 0.5) / (2 * half);
  final v = 0.5 + (y - 0.5) / (2 * half);
  final gpx = px / (2 * half);
  final bg = _Rgba.lerp(_purpleTop, _purpleBottom, v.clamp(0.0, 1.0));
  // The glyph's visual centre is a little above the middle of its square.
  final fg = _appGlyph(u, v - 0.03, gpx);
  return fg.over(bg).withCoverage(_coverage(tile, px)).over(out);
}

/// Microphone plus two pairs of sound waves; the waves drop out at small
/// sizes, where they would only blur into the microphone.
_Rgba _appGlyph(double u, double v, double px) {
  final size = 1 / px;
  // Without waves, a bigger microphone reads better.
  final k = size < 24 ? 0.75 : 1.0;
  final (mu, mv) = (0.5 + (u - 0.5) * k, 0.5 + (v - 0.5) * k);
  var out = _white.withCoverage(_coverage(_micSdf(mu, mv, px * k), px * k));
  const waves = [(0.265, 0.85), (0.355, 0.4)];
  for (final (i, (r, alpha)) in waves.indexed) {
    if (size < 24 || (i == 1 && size < 40)) break;
    final d = _arcPair(u, v, 0.5, 0.43, r, 0.6, _stroke(0.03, px));
    out = out.over(_white.withAlpha(alpha).withCoverage(_coverage(d, px)));
  }
  return out;
}

_Rgba _trayTemplate(double x, double y, double px) {
  // The microphone fills the menu-bar square.
  const k = 0.62, cy = 0.465;
  final u = 0.5 + (x - 0.5) * k, v = cy + (y - 0.5) * k;
  return _black.withCoverage(_coverage(_micSdf(u, v, px * k), px * k));
}

_Rgba _trayWindows(double x, double y, double px) {
  final disc = math.sqrt(_sq(x - 0.5) + _sq(y - 0.5)) - 0.5;
  const k = 0.85, cy = 0.465;
  final u = 0.5 + (x - 0.5) * k, v = cy + (y - 0.5) * k;
  final mic = _white.withCoverage(_coverage(_micSdf(u, v, px * k), px * k));
  return mic.over(_trayPurple).withCoverage(_coverage(disc, px));
}

/// Signed distance to the microphone glyph, roughly centred in a unit
/// square and about half its height.
double _micSdf(double x, double y, double px) {
  final w = _stroke(0.028, px);
  // Capsule: the head of the microphone.
  final head = _segment(x, y, 0.5, 0.315, 0.5, 0.47, 0.098);
  // U-shaped holder around the lower half of the head.
  const cx = 0.5, cy = 0.455, r = 0.16;
  final holder = math.min(
    y > cy ? (math.sqrt(_sq(x - cx) + _sq(y - cy)) - r).abs() - w : 1.0,
    math.min(
      _segment(x, y, cx - r, 0.4, cx - r, cy, w),
      _segment(x, y, cx + r, 0.4, cx + r, cy, w),
    ),
  );
  // Stem and base.
  final stem = _segment(x, y, 0.5, cy + r, 0.5, 0.69, w);
  final base = _segment(x, y, 0.41, 0.70, 0.59, 0.70, w);
  return [head, holder, stem, base].reduce(math.min);
}

/// Strokes never get thinner than about one pixel.
double _stroke(double w, double px) => math.max(w, 0.55 * px);

// ---------------------------------------------------------------------------
// Signed distance fields (negative inside).

/// Capsule from (x0, y0) to (x1, y1) with radius r.
double _segment(
  double x,
  double y,
  double x0,
  double y0,
  double x1,
  double y1,
  double r,
) {
  final vx = x1 - x0, vy = y1 - y0;
  final len2 = vx * vx + vy * vy;
  final t = len2 == 0
      ? 0.0
      : (((x - x0) * vx + (y - y0) * vy) / len2).clamp(0.0, 1.0);
  return math.sqrt(_sq(x0 + t * vx - x) + _sq(y0 + t * vy - y)) - r;
}

/// Two mirrored arcs, left and right of (cx, cy), of radius r spanning
/// ±`halfAngle` radians around the horizontal, with round caps.
double _arcPair(
  double x,
  double y,
  double cx,
  double cy,
  double r,
  double halfAngle,
  double w,
) {
  final dx = (x - cx).abs(), dy = y - cy;
  if (math.atan2(dy, dx).abs() <= halfAngle) {
    return (math.sqrt(dx * dx + dy * dy) - r).abs() - w;
  }
  final ex = r * math.cos(halfAngle), ey = r * math.sin(halfAngle);
  return math.sqrt(_sq(dx - ex) + _sq(dy.abs() - ey)) - w;
}

/// Square of half-size `half` centred on the origin with corner radius `r`.
double _roundedSquare(double x, double y, double half, double r) {
  final qx = x.abs() - half + r, qy = y.abs() - half + r;
  final outside = math.sqrt(_sq(math.max(qx, 0)) + _sq(math.max(qy, 0)));
  return outside + math.min(math.max(qx, qy), 0) - r;
}

/// Pixel coverage of a shape from its signed distance.
double _coverage(double d, double px) => (0.5 - d / px).clamp(0.0, 1.0);

double _smoothstep(double e0, double e1, double x) {
  final t = ((x - e0) / (e1 - e0)).clamp(0.0, 1.0);
  return t * t * (3 - 2 * t);
}

double _sq(num v) => (v * v).toDouble();

// ---------------------------------------------------------------------------
// Colour and rasterising.

/// Premultiplied RGBA, components 0…1.
final class _Rgba {
  const _Rgba(this.r, this.g, this.b, this.a);
  const _Rgba.opaque(int r, int g, int b) : this(r / 255, g / 255, b / 255, 1);

  static const transparent = _Rgba(0, 0, 0, 0);

  final double r, g, b, a;

  static _Rgba lerp(_Rgba p, _Rgba q, double t) => _Rgba(
    p.r + (q.r - p.r) * t,
    p.g + (q.g - p.g) * t,
    p.b + (q.b - p.b) * t,
    p.a + (q.a - p.a) * t,
  );

  _Rgba withCoverage(double c) => _Rgba(r * c, g * c, b * c, a * c);
  _Rgba withAlpha(double alpha) => withCoverage(alpha);

  /// This colour composited over [below].
  _Rgba over(_Rgba below) => _Rgba(
    r + below.r * (1 - a),
    g + below.g * (1 - a),
    b + below.b * (1 - a),
    a + below.a * (1 - a),
  );
}

/// Straight-alpha RGBA bytes of a `size`×`size` image.
Uint8List _render(int size, _Shader shader) {
  final px = 1 / size;
  final out = Uint8List(size * size * 4);
  for (var y = 0; y < size; y++) {
    for (var x = 0; x < size; x++) {
      final c = shader((x + 0.5) * px, (y + 0.5) * px, px);
      final i = (y * size + x) * 4;
      if (c.a > 0) {
        out[i] = (c.r / c.a * 255).round().clamp(0, 255);
        out[i + 1] = (c.g / c.a * 255).round().clamp(0, 255);
        out[i + 2] = (c.b / c.a * 255).round().clamp(0, 255);
      }
      out[i + 3] = (c.a * 255).round();
    }
  }
  return out;
}

Uint8List _png(int size, Uint8List rgba) {
  final raw = BytesBuilder();
  for (var y = 0; y < size; y++) {
    raw
      ..addByte(0) // filter: none
      ..add(rgba.sublist(y * size * 4, (y + 1) * size * 4));
  }
  final ihdr = ByteData(13)
    ..setUint32(0, size)
    ..setUint32(4, size)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, 6) // RGBA
    ..setUint8(10, 0)
    ..setUint8(11, 0)
    ..setUint8(12, 0);
  return (BytesBuilder()
        ..add(const [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A])
        ..add(_chunk('IHDR', ihdr.buffer.asUint8List()))
        ..add(_chunk('IDAT', zlib.encode(raw.toBytes())))
        ..add(_chunk('IEND', const [])))
      .toBytes();
}

List<int> _chunk(String type, List<int> data) {
  final typeBytes = type.codeUnits;
  final len = ByteData(4)..setUint32(0, data.length);
  final crc = ByteData(4)..setUint32(0, _crc32([...typeBytes, ...data]));
  return [
    ...len.buffer.asUint8List(),
    ...typeBytes,
    ...data,
    ...crc.buffer.asUint8List(),
  ];
}

int _crc32(List<int> bytes) {
  var c = 0xFFFFFFFF;
  for (final b in bytes) {
    c ^= b;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? 0xEDB88320 ^ (c >>> 1) : c >>> 1;
    }
  }
  return c ^ 0xFFFFFFFF;
}

/// An ICO file holding PNG images (supported since Windows Vista).
Uint8List _ico(Map<int, Uint8List> pngs) {
  final header = ByteData(6)
    ..setUint16(0, 0, Endian.little)
    ..setUint16(2, 1, Endian.little) // icon
    ..setUint16(4, pngs.length, Endian.little);
  final out = BytesBuilder()..add(header.buffer.asUint8List());
  var offset = 6 + 16 * pngs.length;
  for (final MapEntry(key: size, value: png) in pngs.entries) {
    final e = ByteData(16)
      ..setUint8(0, size >= 256 ? 0 : size)
      ..setUint8(1, size >= 256 ? 0 : size)
      ..setUint8(2, 0)
      ..setUint8(3, 0)
      ..setUint16(4, 1, Endian.little) // planes
      ..setUint16(6, 32, Endian.little) // bits per pixel
      ..setUint32(8, png.length, Endian.little)
      ..setUint32(12, offset, Endian.little);
    out.add(e.buffer.asUint8List());
    offset += png.length;
  }
  for (final png in pngs.values) {
    out.add(png);
  }
  return out.toBytes();
}
