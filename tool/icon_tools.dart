import 'dart:convert';
import 'dart:io';

const defaultSquareIconCanvasPixels = 1024;
// 896 leaves 64 px per side on a 1024 px canvas: half the previous
// 128 px whitespace while preserving a safe launcher-icon margin.
const defaultSquareIconContentPixels = 896;

({int width, int height}) readIconDimensions(File image) {
  final result = Process.runSync('sips', [
    '-g',
    'pixelWidth',
    '-g',
    'pixelHeight',
    image.path,
  ]);
  if (result.exitCode != 0) {
    throw ProcessException('sips', const [], result.stderr.toString());
  }
  final output = result.stdout.toString();
  final width = RegExp(r'pixelWidth:\s*(\d+)').firstMatch(output);
  final height = RegExp(r'pixelHeight:\s*(\d+)').firstMatch(output);
  final parsedWidth = int.tryParse(width?.group(1) ?? '') ?? 0;
  final parsedHeight = int.tryParse(height?.group(1) ?? '') ?? 0;
  if (parsedWidth <= 0 || parsedHeight <= 0) {
    throw FormatException(
      'Unable to determine image dimensions: ${image.path}',
    );
  }
  return (width: parsedWidth, height: parsedHeight);
}

void convertIconSourceToPng(File source, File output) {
  output.parent.createSync(recursive: true);
  final result = Process.runSync('sips', [
    '-s',
    'format',
    'png',
    source.path,
    '--out',
    output.path,
  ]);
  if (result.exitCode != 0 || !output.existsSync()) {
    throw FormatException(
      'Icon source must be an image supported by macOS sips. ${result.stderr}',
    );
  }
}

void prepareSquareIcon(
  File logo,
  File output, {
  String backgroundColor = 'FFFFFF',
  String style = 'source',
  int canvasPixels = defaultSquareIconCanvasPixels,
  int contentPixels = defaultSquareIconContentPixels,
}) {
  if (canvasPixels <= 0 || contentPixels <= 0 || contentPixels > canvasPixels) {
    throw ArgumentError(
      'Icon canvas/content sizes must be positive and content must fit canvas: '
      '$contentPixels/$canvasPixels',
    );
  }
  final normalizedColor =
      backgroundColor.trim().replaceFirst(RegExp(r'^#'), '').toUpperCase();
  if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(normalizedColor)) {
    throw FormatException(
      'Icon background color must use RRGGBB format: $backgroundColor',
    );
  }
  output.parent.createSync(recursive: true);
  final swiftScript = File('${output.parent.path}/render_square_icon.swift');
  swiftScript.writeAsStringSync(r'''
import AppKit
import CoreGraphics
import Foundation

func fail(_ message: String) -> Never {
    FileHandle.standardError.write(Data((message + "\n").utf8))
    exit(1)
}

func colorComponent(_ value: String, _ start: Int) -> CGFloat {
    let from = value.index(value.startIndex, offsetBy: start)
    let to = value.index(from, offsetBy: 2)
    guard let component = UInt8(value[from..<to], radix: 16) else {
        fail("Invalid icon background color: \(value)")
    }
    return CGFloat(component) / 255.0
}

guard CommandLine.arguments.count == 7 else {
    fail("Usage: render_square_icon.swift input output RRGGBB canvas content style")
}

let style = CommandLine.arguments[6]
let inputPath = CommandLine.arguments[1]
let outputPath = CommandLine.arguments[2]
let color = CommandLine.arguments[3]
guard let canvasPixels = Int(CommandLine.arguments[4]),
      let contentPixelsInt = Int(CommandLine.arguments[5]) else {
    fail("Canvas/content sizes must be integers")
}
let contentPixels = CGFloat(contentPixelsInt)

guard color.count == 6 else {
    fail("Icon background color must use RRGGBB format")
}

guard let image = NSImage(contentsOfFile: inputPath) else {
    fail("Unable to load icon source: \(inputPath)")
}

var proposedRect = NSRect(origin: .zero, size: image.size)
guard let source = image.cgImage(
    forProposedRect: &proposedRect,
    context: nil,
    hints: nil
) else {
    fail("Unable to decode icon source: \(inputPath)")
}

let colorSpace = CGColorSpaceCreateDeviceRGB()
let bitmapInfo = CGImageAlphaInfo.noneSkipLast.rawValue

guard let context = CGContext(
    data: nil,
    width: canvasPixels,
    height: canvasPixels,
    bitsPerComponent: 8,
    bytesPerRow: canvasPixels * 4,
    space: colorSpace,
    bitmapInfo: bitmapInfo
) else {
    fail("Unable to create icon drawing context")
}

context.setFillColor(
    red: colorComponent(color, 0),
    green: colorComponent(color, 2),
    blue: colorComponent(color, 4),
    alpha: 1.0
)
context.fill(CGRect(x: 0, y: 0, width: canvasPixels, height: canvasPixels))
context.interpolationQuality = .high

let sourceWidth = CGFloat(source.width)
let sourceHeight = CGFloat(source.height)
let scale = min(contentPixels / sourceWidth, contentPixels / sourceHeight)
let targetWidth = max(1, sourceWidth * scale)
let targetHeight = max(1, sourceHeight * scale)
let targetRect = CGRect(
    x: (CGFloat(canvasPixels) - targetWidth) / 2,
    y: (CGFloat(canvasPixels) - targetHeight) / 2,
    width: targetWidth,
    height: targetHeight
)
// Apply launcher-only styles. The service logo used inside the app is unchanged.
switch style {
case "split":
    guard source.alphaInfo == .premultipliedLast || source.alphaInfo == .premultipliedFirst ||
          source.alphaInfo == .last || source.alphaInfo == .first else {
        fail("A transparent mark is required for a split launcher")
    }
    let half = CGFloat(canvasPixels) / 2
    for (x, color) in [(CGFloat(0), "5030AC"), (half, "00A199")] {
        context.setFillColor(red: colorComponent(color, 0), green: colorComponent(color, 2),
                             blue: colorComponent(color, 4), alpha: 1)
        context.fill(CGRect(x: x, y: 0, width: half, height: CGFloat(canvasPixels)))
    }
    context.clip(to: targetRect, mask: source)
    context.setFillColor(gray: 1, alpha: 1)
    context.fill(targetRect)
case "source":
    context.draw(source, in: targetRect)
case "monochrome", "blueInk", "tealInk":
    context.draw(source, in: targetRect)
    context.flush()
    guard let bytes = context.data?.assumingMemoryBound(to: UInt8.self) else {
        fail("Cannot access launcher canvas")
    }
    let ink = style == "blueInk" ? [7, 62, 94] : [6, 65, 63]
    for i in stride(from: 0, to: canvasPixels * canvasPixels * 4, by: 4) {
        let gray = (54 * Int(bytes[i]) + 183 * Int(bytes[i+1]) + 19 * Int(bytes[i+2])) / 256
        if style == "monochrome" {
            for c in 0..<3 { bytes[i+c] = UInt8(gray) }
        } else {
            // Map the original dark gradient to a light ground and the white
            // folded mark to the service ink. Keep all intermediate shading.
            let coverage = max(0, gray - 42)
            for c in 0..<3 {
                bytes[i+c] = UInt8(255 - coverage * (255 - ink[c]) / 213)
            }
        }
    }
default:
    fail("Unknown launcher style: " + style)
}

guard let rendered = context.makeImage() else {
    fail("Unable to render icon")
}
let representation = NSBitmapImageRep(cgImage: rendered)
guard let png = representation.representation(using: .png, properties: [:]) else {
    fail("Unable to encode icon as PNG")
}

do {
    try png.write(to: URL(fileURLWithPath: outputPath), options: .atomic)
} catch {
    fail("Unable to write icon: \(error)")
}
''');

  final result = Process.runSync('/usr/bin/xcrun', [
    'swift',
    swiftScript.path,
    logo.path,
    output.path,
    normalizedColor,
    '$canvasPixels',
    '$contentPixels',
    style,
  ]);
  if (result.exitCode != 0 || !output.existsSync()) {
    throw ProcessException(
      '/usr/bin/xcrun',
      [
        'swift',
        swiftScript.path,
        logo.path,
        output.path,
        normalizedColor,
        '$canvasPixels',
        '$contentPixels',
        style,
      ],
      '${result.stdout}${result.stderr}',
      result.exitCode,
    );
  }

  final dimensions = readIconDimensions(output);
  if (dimensions.width != canvasPixels || dimensions.height != canvasPixels) {
    throw FormatException(
      'Generated icon has invalid size '
      '${dimensions.width}x${dimensions.height}; '
      'expected ${canvasPixels}x$canvasPixels',
    );
  }
}

void generateAndroidIcons(File source, {required String filename}) {
  const targets = <String, int>{
    'mipmap-mdpi': 48,
    'mipmap-hdpi': 72,
    'mipmap-xhdpi': 96,
    'mipmap-xxhdpi': 144,
    'mipmap-xxxhdpi': 192,
  };
  for (final entry in targets.entries) {
    final output = File('android/app/src/main/res/${entry.key}/$filename');
    output.parent.createSync(recursive: true);
    resizeIcon(source, output, entry.value);
  }
}

void generateIosIcons(
  File source, {
  required File contentsSource,
  required Directory target,
}) {
  final original =
      jsonDecode(contentsSource.readAsStringSync()) as Map<String, dynamic>;
  target.createSync(recursive: true);
  for (final image in original['images'] as List<dynamic>) {
    final data = (image as Map).cast<String, dynamic>();
    final filename = data['filename']?.toString() ?? '';
    final size = data['size']?.toString().split('x').first ?? '';
    final scale = data['scale']?.toString().replaceAll('x', '') ?? '1';
    if (filename.isEmpty) continue;
    final pixels =
        ((double.tryParse(size) ?? 0) * (double.tryParse(scale) ?? 1)).round();
    if (pixels <= 0) continue;
    resizeIcon(source, File('${target.path}/$filename'), pixels);
  }
  File(
    '${target.path}/Contents.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(original));
}

void resizeIcon(File source, File output, int pixels) {
  output.parent.createSync(recursive: true);
  final result = Process.runSync('sips', [
    '-z',
    '$pixels',
    '$pixels',
    source.path,
    '--out',
    output.path,
  ]);
  if (result.exitCode != 0 || !output.existsSync()) {
    throw ProcessException('sips', const [], result.stderr.toString());
  }
  final dimensions = readIconDimensions(output);
  if (dimensions.width != pixels || dimensions.height != pixels) {
    throw FormatException(
      'Generated icon ${output.path} has invalid size '
      '${dimensions.width}x${dimensions.height}; expected ${pixels}x$pixels',
    );
  }
}
