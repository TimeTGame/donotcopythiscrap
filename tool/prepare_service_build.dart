import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

import 'package:sharix_mobile/src/core/models/service_logo_uri.dart';
import 'icon_tools.dart';
import 'launcher_branding.dart';

Future<void> main(List<String> args) async {
  if (args.length != 1) {
    stderr.writeln(
      'Usage: dart run tool/prepare_service_build.dart profiles/app.yaml',
    );
    exitCode = 64;
    return;
  }
  if (!Platform.isMacOS) {
    stderr.writeln(
      'Service icon generation requires macOS and Xcode Command Line Tools.',
    );
    exitCode = 69;
    return;
  }

  final profileFile = File(args.single);
  if (!profileFile.existsSync()) {
    stderr.writeln('Profile not found: ${profileFile.path}');
    exitCode = 66;
    return;
  }
  final profile =
      _plain(loadYaml(profileFile.readAsStringSync())) as Map<String, dynamic>;
  final development = _section(profile, 'development');
  if (development['remote_demo'] == true) {
    stderr.writeln(
      'Remote-demo builds keep the generic bundle name and icon. '
      'Use tool/apply_profile.dart for this profile.',
    );
    exitCode = 64;
    return;
  }

  final launcher = LauncherBranding.forProfile(profile);
  final backend = _section(profile, 'backend');
  final baseUrl = _origin(backend['base_url']?.toString() ?? '');
  final apiPath = backend['api_path']?.toString() ?? '/dbsynce/api/v1';
  final manifestUri = Uri.parse(
    '${baseUrl.replaceAll(RegExp(r'/+$'), '')}'
    '${_path(apiPath)}/mobile/manifest/',
  );
  final manifestBytes = await _download(manifestUri);
  final decoded = jsonDecode(utf8.decode(manifestBytes));
  if (decoded is! Map) {
    throw const FormatException('Mobile manifest must be a JSON object');
  }
  final manifest = decoded.cast<String, dynamic>();
  if (manifest['schema_version'] != 2 ||
      manifest['contract'] != 'sharix.mobile.manifest') {
    throw const FormatException(
      'Server does not provide the current mobile manifest contract',
    );
  }
  final buildDirectory = Directory('.sharix_build');
  if (buildDirectory.existsSync()) buildDirectory.deleteSync(recursive: true);
  buildDirectory.createSync(recursive: true);

  // Fixed-server builds receive the same public auth capabilities as a
  // remote-demo build receives after server selection. Runtime manifest data
  // still has priority, while this embedded section is an offline fallback.
  profile['auth'] = _plain(_section(manifest, 'auth'));
  final preparedProfile = File('${buildDirectory.path}/prepared_profile.json');
  preparedProfile.writeAsStringSync(
    const JsonEncoder.withIndent('  ').convert(profile),
  );

  final applied = Process.runSync(Platform.resolvedExecutable, [
    'run',
    'tool/apply_profile.dart',
    preparedProfile.path,
  ], runInShell: false);
  stdout.write(applied.stdout);
  stderr.write(applied.stderr);
  if (applied.exitCode != 0) {
    exitCode = applied.exitCode;
    return;
  }

  final service = _section(manifest, 'service');
  final branding = _section(manifest, 'branding');
  final serviceName = service['name']?.toString().trim() ?? '';
  if (serviceName.isEmpty) {
    throw const FormatException('service.name is required in mobile manifest');
  }

  final generatedLogo = File('assets/images/generated_service_logo.png');
  if (generatedLogo.existsSync()) generatedLogo.deleteSync();
  final generatedIosIcons = Directory(
    'ios/Runner/Assets.xcassets/ServiceAppIcon.appiconset',
  );
  if (generatedIosIcons.existsSync()) {
    generatedIosIcons.deleteSync(recursive: true);
  }
  final downloads = Directory('${buildDirectory.path}/downloads');
  downloads.createSync(recursive: true);
  File(
    '${buildDirectory.path}/manifest.json',
  ).writeAsStringSync(const JsonEncoder.withIndent('  ').convert(manifest));

  final logoUrl = branding['logo_url']?.toString().trim() ?? '';
  if (logoUrl.isEmpty) {
    throw const FormatException(
      'branding.logo_url is required for a service build',
    );
  }

  final logoSourceUri = serviceLogoUri(baseUrl, logoUrl);
  if (launcher != null &&
      (logoSourceUri.origin != Uri.parse(baseUrl).origin ||
          logoSourceUri.userInfo.isNotEmpty ||
          logoSourceUri.path.endsWith('/sharix_mobile_default_logo.png'))) {
    throw const FormatException('Expected a branded HTTPS logo on the service');
  }
  final logoSource = File(
    '${downloads.path}/service_logo_source${_sourceExtension(logoSourceUri)}',
  );
  logoSource.writeAsBytesSync(await _download(logoSourceUri));

  final normalizedLogo = File('${downloads.path}/service_logo.png');
  convertIconSourceToPng(logoSource, normalizedLogo);
  readIconDimensions(normalizedLogo);

  File('assets/images/generated_service_logo.png')
    ..parent.createSync(recursive: true)
    ..writeAsBytesSync(normalizedLogo.readAsBytesSync());

  final iconFile = File('${downloads.path}/app_icon.png');
  prepareSquareIcon(
    launcher?.master ?? normalizedLogo,
    iconFile,
    style: launcher?.style ?? 'source',
    contentPixels:
        launcher?.fullBleed == true
            ? defaultSquareIconCanvasPixels
            : defaultSquareIconContentPixels,
    backgroundColor:
        launcher == null ? _iconBackgroundColor(branding) : 'FFFFFF',
  );

  generateAndroidIcons(iconFile, filename: 'sharix_service_icon.png');
  generateIosIcons(
    iconFile,
    contentsSource: File(
      'ios/Runner/Assets.xcassets/AppIcon.appiconset/Contents.json',
    ),
    target: Directory('ios/Runner/Assets.xcassets/ServiceAppIcon.appiconset'),
  );
  _patchAndroidManifest(launcher?.label ?? serviceName);
  _patchIos(launcher?.label ?? serviceName);

  stdout.writeln('Prepared service branding for $serviceName');
  stdout.writeln('Manifest: ${manifestUri.toString()}');
}

Map<String, dynamic> _section(Map<String, dynamic> root, String key) =>
    (root[key] as Map?)?.cast<String, dynamic>() ?? <String, dynamic>{};

dynamic _plain(dynamic value) {
  if (value is Map) {
    return <String, dynamic>{
      for (final entry in value.entries)
        entry.key.toString(): _plain(entry.value),
    };
  }
  if (value is List) return [for (final item in value) _plain(item)];
  return value;
}

String _origin(String source) {
  final uri = Uri.parse(source.trim());
  if (!uri.hasScheme || !uri.hasAuthority || uri.host.isEmpty) {
    throw const FormatException('backend.base_url must be an absolute URL');
  }
  return uri
      .replace(path: '', query: null, fragment: null)
      .toString()
      .replaceAll(RegExp(r'/+$'), '');
}

String _path(String source) => '/${source.replaceAll(RegExp(r'^/+|/+$'), '')}';

Future<List<int>> _download(Uri uri) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 20);
  try {
    final request = await client.getUrl(uri);
    request.headers.set(
      HttpHeaders.acceptHeader,
      'application/json,image/*,*/*',
    );
    final response = await request.close();
    final bytes = await response.fold<List<int>>(
      <int>[],
      (buffer, chunk) => buffer..addAll(chunk),
    );
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpException(
        'HTTP ${response.statusCode} while downloading $uri',
        uri: uri,
      );
    }
    return bytes;
  } finally {
    client.close(force: true);
  }
}

String _sourceExtension(Uri uri) {
  final name = uri.pathSegments.isEmpty ? '' : uri.pathSegments.last;
  final dot = name.lastIndexOf('.');
  if (dot < 0 || dot == name.length - 1) return '';
  final extension = name.substring(dot).toLowerCase();
  if (!RegExp(r'^\.[a-z0-9]{1,5}$').hasMatch(extension)) return '';
  return extension;
}

String _iconBackgroundColor(Map<String, dynamic> branding) {
  final theme = _section(branding, 'theme');
  final light = _section(theme, 'light');
  for (final key in const ['--bs-body-bg', '--nav-bg-color', '--main-bg']) {
    final source = light[key]?.toString().trim() ?? '';
    final match = RegExp(
      r'^#?([0-9a-fA-F]{6})(?:[0-9a-fA-F]{2})?$',
    ).firstMatch(source);
    if (match != null) return match.group(1)!.toUpperCase();
  }
  return 'FFFFFF';
}

void _patchAndroidManifest(String serviceName) {
  final file = File('android/app/src/main/AndroidManifest.xml');
  var value = file.readAsStringSync();
  value = value.replaceAll(
    RegExp(r'android:label="[^"]*"'),
    'android:label="${_xmlAttribute(serviceName)}"',
  );
  value = value.replaceAll(
    RegExp(r'android:icon="[^"]*"'),
    'android:icon="@mipmap/sharix_service_icon"',
  );
  file.writeAsStringSync(value);
}

void _patchIos(String serviceName) {
  final plist = File('ios/Runner/Info.plist');
  var xml = plist.readAsStringSync();
  xml = _setPlistString(xml, 'CFBundleDisplayName', serviceName);
  plist.writeAsStringSync(xml);

  final project = File('ios/Runner.xcodeproj/project.pbxproj');
  project.writeAsStringSync(
    project.readAsStringSync().replaceAll(
      RegExp(r'ASSETCATALOG_COMPILER_APPICON_NAME = [^;]+;'),
      'ASSETCATALOG_COMPILER_APPICON_NAME = ServiceAppIcon;',
    ),
  );
}

String _setPlistString(String xml, String key, String value) {
  final pattern = RegExp('<key>$key</key>\\s*<string>[^<]*</string>');
  final replacement = '<key>$key</key>\n\t<string>${_xml(value)}</string>';
  if (pattern.hasMatch(xml)) return xml.replaceFirst(pattern, replacement);
  return xml.replaceFirst('</dict>', '$replacement\n</dict>');
}

String _xml(String value) =>
    const HtmlEscape(HtmlEscapeMode.element).convert(value);

String _xmlAttribute(String value) =>
    const HtmlEscape(HtmlEscapeMode.attribute).convert(value);
