import 'dart:io';

import 'icon_tools.dart';

const defaultDemoIconSource = 'tool/local_assets/sharix_open_logo.png';

void main(List<String> args) {
  if (args.length > 1) {
    stderr.writeln(
      'Usage: dart run tool/prepare_default_icons.dart '
      '[tool/local_assets/sharix_open_logo.png]',
    );
    exitCode = 64;
    return;
  }
  if (!Platform.isMacOS) {
    stderr.writeln(
      'Default icon generation requires macOS and Xcode Command Line Tools.',
    );
    exitCode = 69;
    return;
  }

  final source = File(args.isEmpty ? defaultDemoIconSource : args.single);
  if (!source.existsSync()) {
    stderr.writeln('Default demo icon source not found: ${source.path}');
    stderr.writeln('Download it once before preparing a demo build.');
    exitCode = 66;
    return;
  }

  prepareDefaultDemoIcons(source);
}

void prepareDefaultDemoIcons(File source) {
  final work = Directory('.sharix_build/default_icons');
  if (work.existsSync()) work.deleteSync(recursive: true);
  work.createSync(recursive: true);

  final normalized = File('${work.path}/source.png');
  convertIconSourceToPng(source, normalized);
  readIconDimensions(normalized);

  final master = File('${work.path}/app_icon.png');
  prepareSquareIcon(normalized, master, backgroundColor: 'FFFFFF');

  generateAndroidIcons(master, filename: 'ic_launcher.png');

  final iosSet = Directory('ios/Runner/Assets.xcassets/AppIcon.appiconset');
  final contents = File('${iosSet.path}/Contents.json');
  if (!contents.existsSync()) {
    throw StateError('Missing iOS AppIcon Contents.json: ${contents.path}');
  }
  generateIosIcons(master, contentsSource: contents, target: iosSet);

  stdout.writeln('Prepared offline ShariX Open default icons.');
  stdout.writeln('Source: ${source.path}');
  stdout.writeln('iOS: ${iosSet.path}');
  stdout.writeln('Android: android/app/src/main/res/mipmap-*/ic_launcher.png');
}
