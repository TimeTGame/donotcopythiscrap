import 'dart:convert';
import 'dart:io';

import 'package:yaml/yaml.dart';

import 'prepare_default_icons.dart';

void main(List<String> args) {
  if (args.length != 1) {
    stderr.writeln('Usage: dart run tool/apply_profile.dart profiles/app.yaml');
    exitCode = 64;
    return;
  }
  final file = File(args.single);
  if (!file.existsSync()) {
    stderr.writeln('Profile not found: ${file.path}');
    exitCode = 66;
    return;
  }
  final map = _plain(loadYaml(file.readAsStringSync())) as Map<String, dynamic>;
  _validate(map);
  _prepareDefaultIconsIfRequired(map);
  _writeGeneratedDart(map, file.path);
  _patchAndroid(map);
  _patchIos(map);
  stdout.writeln('Applied ${file.path}');
}

void _prepareDefaultIconsIfRequired(Map<String, dynamic> root) {
  final development = root['development'] as Map<String, dynamic>? ?? const {};
  final usesGenericDemoIcon =
      development['mock_api'] == true || development['remote_demo'] == true;
  if (!usesGenericDemoIcon) return;

  final source = File(defaultDemoIconSource);
  if (!source.existsSync()) {
    throw StateError(
      'Default ShariX Open demo icon is not prepared. Download it once to '
      '$defaultDemoIconSource and rerun apply_profile.dart. See '
      'docs/BUILD_PROFILES.md.',
    );
  }
  if (!Platform.isMacOS) {
    throw UnsupportedError(
      'Default demo icon generation currently requires macOS and Xcode '
      'Command Line Tools.',
    );
  }
  prepareDefaultDemoIcons(source);
}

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

void _validate(Map<String, dynamic> root) {
  final application = root['application'] as Map<String, dynamic>? ?? const {};
  final topology = application['topology']?.toString();
  final catalog =
      jsonDecode(File('tool/build_scenarios.json').readAsStringSync())
          as Map<String, dynamic>;
  if (catalog['schema'] != 'sharix.flutter.build-scenarios.v1') {
    throw const FormatException('Unsupported Flutter build scenario catalog');
  }
  final scenarios = (catalog['scenarios'] as List).cast<Map<String, dynamic>>();
  if (!scenarios.any((row) => row['topology'] == topology)) {
    throw const FormatException(
      'Choose an application.topology from tool/build_scenarios.json',
    );
  }
  final features = root['features'] as Map<String, dynamic>? ?? const {};
  if (topology == 'customer' && features['provider'] == true) {
    throw const FormatException(
      'customer build cannot enable provider feature',
    );
  }
  if (topology == 'provider' && features['customer'] == true) {
    throw const FormatException(
      'provider build cannot enable customer feature',
    );
  }
  if (topology == 'staff' &&
      (features['customer'] != false ||
          features['provider'] != false ||
          features['staff'] == false)) {
    throw const FormatException(
      'Staff builds require staff and disable customer and provider',
    );
  }
  for (final key in ['tickets', 'staff']) {
    if (features.containsKey(key) && features[key] is! bool) {
      throw FormatException('features.$key must be true or false');
    }
  }
  for (final path in <String>[
    'application.code',
    'application.display_name',
    'identity.android_application_id',
    'identity.ios_bundle_id',
    'backend.base_url',
    'service.code',
  ]) {
    dynamic current = root;
    for (final part in path.split('.')) {
      current = current is Map ? current[part] : null;
    }
    if (current == null || current.toString().trim().isEmpty) {
      throw FormatException('$path is required');
    }
  }
}

void _writeGeneratedDart(Map<String, dynamic> profile, String source) {
  final output = File('lib/generated/build_profile.g.dart');
  output.parent.createSync(recursive: true);
  final json = const JsonEncoder.withIndent('  ').convert(profile);
  if (json.contains("'''")) {
    throw const FormatException(
      "Profile values must not contain three consecutive apostrophes",
    );
  }
  final features = profile['features'] as Map<String, dynamic>? ?? const {};
  output.writeAsStringSync(
    '// GENERATED FILE. DO NOT EDIT.\n'
    '// Source: $source\n\n'
    "import 'package:sharix_mobile/src/config/build_profile.dart';\n\n"
    'const generatedTicketsEnabled = ${features["tickets"] != false};\n'
    'const generatedStaffEnabled = ${features["staff"] != false};\n\n'
    "final BuildProfile generatedBuildProfile = BuildProfile.fromJsonString(r'''\n"
    '$json\n'
    "''');\n",
  );
}

void _patchAndroid(Map<String, dynamic> root) {
  final manifest = File('android/app/src/main/AndroidManifest.xml');
  if (!manifest.existsSync()) return;

  final identity = root['identity'] as Map<String, dynamic>;
  final application = root['application'] as Map<String, dynamic>;
  final features = root['features'] as Map<String, dynamic>? ?? const {};
  final push = root['push'] as Map<String, dynamic>? ?? const {};
  final firebase = root['firebase'] as Map<String, dynamic>? ?? const {};
  final packageId = identity['android_application_id'].toString();
  final appName = application['display_name'].toString();

  var xml = _removeGeneratedBlock(
    manifest.readAsStringSync(),
    'SHARIX_GENERATED_PERMISSIONS',
  );
  final permissions = <String>{
    '<uses-permission android:name="android.permission.INTERNET" />',
  };
  if (push['enabled'] == true) {
    permissions.add(
      '<uses-permission android:name="android.permission.POST_NOTIFICATIONS" />',
    );
  }
  if (features['maps'] == true || features['background_location'] == true) {
    permissions.add(
      '<uses-permission android:name="android.permission.ACCESS_COARSE_LOCATION" />',
    );
    permissions.add(
      '<uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" />',
    );
  }
  if (features['background_location'] == true) {
    permissions.add(
      '<uses-permission android:name="android.permission.ACCESS_BACKGROUND_LOCATION" />',
    );
    permissions.add(
      '<uses-permission android:name="android.permission.FOREGROUND_SERVICE" />',
    );
    permissions.add(
      '<uses-permission android:name="android.permission.FOREGROUND_SERVICE_LOCATION" />',
    );
  }
  if (features['voice_messages'] == true) {
    permissions.add(
      '<uses-permission android:name="android.permission.RECORD_AUDIO" />',
    );
  }
  if (features['bluetooth'] == true) {
    permissions.add(
      '<uses-permission android:name="android.permission.BLUETOOTH" android:maxSdkVersion="30" />',
    );
    permissions.add(
      '<uses-permission android:name="android.permission.BLUETOOTH_ADMIN" android:maxSdkVersion="30" />',
    );
    permissions.add(
      '<uses-permission android:name="android.permission.BLUETOOTH_SCAN" android:usesPermissionFlags="neverForLocation" />',
    );
    permissions.add(
      '<uses-permission android:name="android.permission.BLUETOOTH_CONNECT" />',
    );
  }
  final block =
      '<!-- SHARIX_GENERATED_PERMISSIONS BEGIN -->\n'
      '${permissions.join('\n')}\n'
      '<!-- SHARIX_GENERATED_PERMISSIONS END -->\n';
  final manifestTag = RegExp(r'<manifest[^>]*>').firstMatch(xml);
  if (manifestTag == null) {
    throw const FormatException(
      'AndroidManifest.xml does not contain a manifest root element',
    );
  }
  xml = xml.replaceRange(manifestTag.end, manifestTag.end, '\n$block');
  xml = xml.replaceAll(
    RegExp(r'android:label="[^"]*"'),
    'android:label="${_xml(appName)}"',
  );
  xml = xml.replaceAll(
    RegExp(r'android:icon="[^"]*"'),
    'android:icon="@mipmap/ic_launcher"',
  );
  manifest.writeAsStringSync(xml);
  _writeAndroidFirebaseResources(firebase);

  _patchAndroidGradle(packageId);
  _moveMainActivity(packageId);
}

void _writeAndroidFirebaseResources(Map<String, dynamic> firebase) {
  final file = File('android/app/src/main/res/values/sharix_firebase.xml');
  String value(String key) => firebase[key]?.toString().trim() ?? '';
  final apiKey = value('api_key');
  final appId = value('app_id_android');
  final senderId = value('messaging_sender_id');
  final projectId = value('project_id');
  final storageBucket = value('storage_bucket');
  if ([apiKey, appId, senderId, projectId].any((item) => item.isEmpty)) {
    if (file.existsSync()) file.deleteSync();
    return;
  }
  file.parent.createSync(recursive: true);
  file.writeAsStringSync(
    '<?xml version="1.0" encoding="utf-8"?>\n'
    '<resources>\n'
    '    <string name="google_api_key">${_xml(apiKey)}</string>\n'
    '    <string name="google_app_id">${_xml(appId)}</string>\n'
    '    <string name="gcm_defaultSenderId">${_xml(senderId)}</string>\n'
    '    <string name="project_id">${_xml(projectId)}</string>\n'
    '${storageBucket.isEmpty ? '' : '    <string name="google_storage_bucket">${_xml(storageBucket)}</string>\n'}'
    '</resources>\n',
  );
}

void _patchAndroidGradle(String packageId) {
  final gradleKts = File('android/app/build.gradle.kts');
  final gradleGroovy = File('android/app/build.gradle');
  if (gradleKts.existsSync()) {
    var text = gradleKts.readAsStringSync();
    text = text.replaceAll(
      RegExp(r'applicationId\s*=\s*"[^"]+"'),
      'applicationId = "$packageId"',
    );
    text = text.replaceAll(
      RegExp(r'namespace\s*=\s*"[^"]+"'),
      'namespace = "$packageId"',
    );
    gradleKts.writeAsStringSync(text);
  } else if (gradleGroovy.existsSync()) {
    var text = gradleGroovy.readAsStringSync();
    text = text.replaceAll(
      RegExp(r'applicationId\s+"[^"]+"'),
      'applicationId "$packageId"',
    );
    text = text.replaceAll(
      RegExp(r'namespace\s+"[^"]+"'),
      'namespace "$packageId"',
    );
    gradleGroovy.writeAsStringSync(text);
  }
}

void _moveMainActivity(String packageId) {
  final roots = [
    Directory('android/app/src/main/kotlin'),
    Directory('android/app/src/main/java'),
  ];
  for (final sourceRoot in roots) {
    if (!sourceRoot.existsSync()) continue;
    final matches =
        sourceRoot
            .listSync(recursive: true)
            .whereType<File>()
            .where(
              (file) => RegExp(r'MainActivity\.(kt|java)$').hasMatch(file.path),
            )
            .toList();
    for (final source in matches) {
      final extension = source.path.endsWith('.java') ? 'java' : 'kt';
      final text =
          extension == 'java'
              ? _androidJavaMainActivity(packageId)
              : _androidKotlinMainActivity(packageId);
      final target = File(
        '${sourceRoot.path}/${packageId.replaceAll('.', '/')}/MainActivity.$extension',
      );
      target.parent.createSync(recursive: true);
      target.writeAsStringSync(text);
      if (source.absolute.path != target.absolute.path) source.deleteSync();
    }
    _deleteEmptyDirectories(sourceRoot);
  }
}

String _androidKotlinMainActivity(String packageId) => '''package $packageId

import android.content.Intent
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import org.sharix.mobile.attention.SharixAttentionBridge
import org.sharix.mobile.push.SharixPushBridge

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        SharixPushBridge.attach(this, flutterEngine.dartExecutor.binaryMessenger)
        SharixAttentionBridge.attach(this, flutterEngine.dartExecutor.binaryMessenger)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        SharixPushBridge.handleIntent(intent)
    }

    override fun onDestroy() {
        SharixAttentionBridge.detach()
        SharixPushBridge.detach(this)
        super.onDestroy()
    }
}
''';

String _androidJavaMainActivity(String packageId) => '''package $packageId;

import android.content.Intent;

import androidx.annotation.NonNull;

import io.flutter.embedding.android.FlutterActivity;
import io.flutter.embedding.engine.FlutterEngine;
import org.sharix.mobile.attention.SharixAttentionBridge;
import org.sharix.mobile.push.SharixPushBridge;

public class MainActivity extends FlutterActivity {
    @Override
    public void configureFlutterEngine(@NonNull FlutterEngine flutterEngine) {
        super.configureFlutterEngine(flutterEngine);
        SharixPushBridge.INSTANCE.attach(
            this,
            flutterEngine.getDartExecutor().getBinaryMessenger()
        );
        SharixAttentionBridge.INSTANCE.attach(
            this,
            flutterEngine.getDartExecutor().getBinaryMessenger()
        );
    }

    @Override
    protected void onNewIntent(Intent intent) {
        super.onNewIntent(intent);
        setIntent(intent);
        SharixPushBridge.INSTANCE.handleIntent(intent);
    }

    @Override
    protected void onDestroy() {
        SharixAttentionBridge.INSTANCE.detach();
        SharixPushBridge.INSTANCE.detach(this);
        super.onDestroy();
    }
}
''';

void _deleteEmptyDirectories(Directory root) {
  final directories =
      root.listSync(recursive: true).whereType<Directory>().toList()
        ..sort((a, b) => b.path.length.compareTo(a.path.length));
  for (final directory in directories) {
    if (directory.listSync().isEmpty) directory.deleteSync();
  }
}

void _patchIos(Map<String, dynamic> root) {
  final plist = File('ios/Runner/Info.plist');
  if (!plist.existsSync()) return;
  final application = root['application'] as Map<String, dynamic>;
  final identity = root['identity'] as Map<String, dynamic>;
  final features = root['features'] as Map<String, dynamic>? ?? const {};
  final push = root['push'] as Map<String, dynamic>? ?? const {};
  final appName = application['display_name'].toString();
  final bundleId = identity['ios_bundle_id'].toString();
  final minimumIosVersion =
      identity['ios_minimum_version']?.toString().trim().isNotEmpty == true
          ? identity['ios_minimum_version'].toString().trim()
          : '15.0';
  if (!RegExp(r'^\d+(?:\.\d+){1,2}$').hasMatch(minimumIosVersion)) {
    throw const FormatException(
      'identity.ios_minimum_version must look like 15.0',
    );
  }
  final escapedProductName = appName.replaceAll('\"', '\\\"');

  var xml = _setPlistString(
    plist.readAsStringSync(),
    'CFBundleDisplayName',
    appName,
  );
  xml = _removeGeneratedBlock(xml, 'SHARIX_GENERATED_PLIST');
  final entries = <String>[
    '<key>ITSAppUsesNonExemptEncryption</key>\n<false/>',
    '<key>NSPhotoLibraryUsageDescription</key>\n'
        '<string>Доступ к медиатеке нужен, чтобы выбрать фотографию профиля.</string>',
  ];
  if (features['maps'] == true || features['background_location'] == true) {
    entries.add(
      '<key>NSLocationWhenInUseUsageDescription</key>\n'
      '<string>Геопозиция нужна для заказа и отображения на карте.</string>',
    );
  }
  if (features['background_location'] == true) {
    entries.add(
      '<key>NSLocationAlwaysAndWhenInUseUsageDescription</key>\n'
      '<string>Во время активного заказа геопозиция передаётся участникам даже в фоне.</string>',
    );
  }
  final backgroundModes = <String>[
    if (features['background_location'] == true) 'location',
    if (push['enabled'] == true) 'remote-notification',
    if (features['bluetooth'] == true) 'bluetooth-central',
  ];
  if (backgroundModes.isNotEmpty) {
    entries.add(
      '<key>UIBackgroundModes</key>\n<array>${backgroundModes.map((mode) => '<string>$mode</string>').join()}</array>',
    );
  }
  if (features['voice_messages'] == true) {
    entries.add(
      '<key>NSMicrophoneUsageDescription</key>\n'
      '<string>Микрофон нужен для голосовых сообщений.</string>',
    );
  }
  if (features['bluetooth'] == true) {
    entries.add(
      '<key>NSBluetoothAlwaysUsageDescription</key>\n'
      '<string>Bluetooth нужен для взаимодействия с устройством сервиса.</string>',
    );
  }
  final block =
      '<!-- SHARIX_GENERATED_PLIST BEGIN -->\n'
      '${entries.join('\n')}\n'
      '<!-- SHARIX_GENERATED_PLIST END -->\n';
  final rootDictClose = xml.lastIndexOf('</dict>');
  if (rootDictClose < 0) {
    throw const FormatException('ios/Runner/Info.plist has no root dict');
  }
  xml = xml.replaceRange(rootDictClose, rootDictClose, block);
  plist.writeAsStringSync(xml);

  final pushEnabled = push['enabled'] == true;
  _writeIosEntitlements(pushEnabled: pushEnabled);

  final project = File('ios/Runner.xcodeproj/project.pbxproj');
  if (project.existsSync()) {
    var value = project.readAsStringSync();
    value = value.replaceAll(
      RegExp(r'PRODUCT_BUNDLE_IDENTIFIER = [^;]+;'),
      'PRODUCT_BUNDLE_IDENTIFIER = $bundleId;',
    );
    value = value.replaceAll(
      RegExp(r'PRODUCT_NAME = [^;]+;'),
      'PRODUCT_NAME = "$escapedProductName";',
    );
    value = value.replaceAll(
      RegExp(r'IPHONEOS_DEPLOYMENT_TARGET = [^;]+;'),
      'IPHONEOS_DEPLOYMENT_TARGET = $minimumIosVersion;',
    );
    value = value.replaceAll(
      RegExp(r'ASSETCATALOG_COMPILER_APPICON_NAME = [^;]+;'),
      'ASSETCATALOG_COMPILER_APPICON_NAME = AppIcon;',
    );
    value = value.replaceAll(
      RegExp(
        r'^[ \t]*CODE_SIGN_ENTITLEMENTS = Runner/Runner\.entitlements;\r?\n',
        multiLine: true,
      ),
      '',
    );
    if (pushEnabled) {
      value = value.replaceAll(
        'INFOPLIST_FILE = Runner/Info.plist;',
        'CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements;\n'
            '\t\t\t\tINFOPLIST_FILE = Runner/Info.plist;',
      );
    }
    value = _patchIosSystemCapabilities(
      value,
      pushEnabled: pushEnabled,
      backgroundModesEnabled: backgroundModes.isNotEmpty,
    );
    project.writeAsStringSync(value);
  }

  final frameworkInfo = File('ios/Flutter/AppFrameworkInfo.plist');
  if (frameworkInfo.existsSync()) {
    final value = _setPlistString(
      frameworkInfo.readAsStringSync(),
      'MinimumOSVersion',
      minimumIosVersion,
    );
    frameworkInfo.writeAsStringSync(value);
  }

  final podfile = File('ios/Podfile');
  if (podfile.existsSync()) {
    var value = podfile.readAsStringSync();
    final platformPattern = RegExp(
      r'''^\s*#?\s*platform\s+:ios,\s*['"][^'"]+['"]\s*$''',
      multiLine: true,
    );
    final replacement = "platform :ios, '$minimumIosVersion'";
    if (platformPattern.hasMatch(value)) {
      value = value.replaceFirst(platformPattern, replacement);
    } else {
      value = '$replacement\n\n$value';
    }

    value = value.replaceAll(
      RegExp(
        r'\n\s*# SHARIX_GENERATED_MIN_IOS_BEGIN[\s\S]*?# SHARIX_GENERATED_MIN_IOS_END',
      ),
      '',
    );
    final flutterSettingsLine = RegExp(
      r'^(\s*)flutter_additional_ios_build_settings\(target\)\s*$',
      multiLine: true,
    ).firstMatch(value);
    if (flutterSettingsLine == null) {
      throw const FormatException(
        'ios/Podfile does not contain flutter_additional_ios_build_settings(target)',
      );
    }
    final indent = flutterSettingsLine.group(1)!;
    final settingsBlock =
        '\n'
        '$indent# SHARIX_GENERATED_MIN_IOS_BEGIN\n'
        '${indent}target.build_configurations.each do |config|\n'
        "${indent}  config.build_settings['IPHONEOS_DEPLOYMENT_TARGET'] = '$minimumIosVersion'\n"
        '${indent}end\n'
        '$indent# SHARIX_GENERATED_MIN_IOS_END';
    value = value.replaceRange(
      flutterSettingsLine.end,
      flutterSettingsLine.end,
      settingsBlock,
    );
    podfile.writeAsStringSync(value);
  }
}

void _writeIosEntitlements({required bool pushEnabled}) {
  final file = File('ios/Runner/Runner.entitlements');
  if (!pushEnabled) {
    if (file.existsSync() &&
        file.readAsStringSync().contains('SHARIX_GENERATED_ENTITLEMENTS')) {
      file.deleteSync();
    }
    return;
  }
  file.parent.createSync(recursive: true);
  file.writeAsStringSync('''<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
	<!-- SHARIX_GENERATED_ENTITLEMENTS BEGIN -->
	<key>aps-environment</key>
	<string>development</string>
	<!-- SHARIX_GENERATED_ENTITLEMENTS END -->
</dict>
</plist>
''');
}

String _patchIosSystemCapabilities(
  String project, {
  required bool pushEnabled,
  required bool backgroundModesEnabled,
}) {
  var value = project.replaceAll(
    RegExp(
      r'\n[ \t]*/\* SHARIX_GENERATED_CAPABILITIES BEGIN \*/[\s\S]*?'
      r'/\* SHARIX_GENERATED_CAPABILITIES END \*/',
    ),
    '',
  );
  if (!pushEnabled && !backgroundModesEnabled) return value;

  final entries = <String>[
    if (backgroundModesEnabled)
      '\t\t\t\t\t\tcom.apple.BackgroundModes = { enabled = 1; };',
    if (pushEnabled) '\t\t\t\t\t\tcom.apple.Push = { enabled = 1; };',
  ];
  final block =
      '\n\t\t\t\t\t/* SHARIX_GENERATED_CAPABILITIES BEGIN */\n'
      '\t\t\t\t\tSystemCapabilities = {\n'
      '${entries.join('\n')}\n'
      '\t\t\t\t\t};\n'
      '\t\t\t\t\t/* SHARIX_GENERATED_CAPABILITIES END */';
  final target = RegExp(
    r'(97C146ED1CF9000F007C117D = \{[\s\S]*?LastSwiftMigration = 1100;)',
  );
  if (!target.hasMatch(value)) {
    throw const FormatException(
      'ios project does not contain Runner target attributes',
    );
  }
  return value.replaceFirstMapped(target, (match) => '${match.group(1)}$block');
}

String _removeGeneratedBlock(String text, String name) => text.replaceAll(
  RegExp('<!-- $name BEGIN -->[\\s\\S]*?<!-- $name END -->\\n?'),
  '',
);

String _setPlistString(String xml, String key, String value) {
  final pattern = RegExp('<key>$key</key>\\s*<string>[^<]*</string>');
  final replacement = '<key>$key</key>\n\t<string>${_xml(value)}</string>';
  if (pattern.hasMatch(xml)) return xml.replaceFirst(pattern, replacement);
  return xml.replaceFirst('</dict>', '$replacement\n</dict>');
}

String _xml(String value) =>
    const HtmlEscape(HtmlEscapeMode.element).convert(value);
