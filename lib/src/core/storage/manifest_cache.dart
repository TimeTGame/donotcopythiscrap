import 'dart:convert';
import 'dart:io';

import 'package:path_provider/path_provider.dart';

class ManifestCacheEntry {
  const ManifestCacheEntry({required this.json, required this.logoPath});

  final Map<String, dynamic> json;
  final String logoPath;
}

class ManifestCache {
  Future<ManifestCacheEntry?> read(String baseUrl) async {
    final directory = await _directory(baseUrl);
    final manifestFile = File('${directory.path}/manifest.json');
    if (!await manifestFile.exists()) return null;
    try {
      final decoded = jsonDecode(await manifestFile.readAsString());
      if (decoded is! Map) return null;
      final logoFile = File('${directory.path}/logo');
      return ManifestCacheEntry(
        json: decoded.cast<String, dynamic>(),
        logoPath: await logoFile.exists() ? logoFile.path : '',
      );
    } catch (_) {
      return null;
    }
  }

  Future<String> write({
    required String baseUrl,
    required Map<String, dynamic> manifest,
    List<int>? logoBytes,
  }) async {
    final directory = await _directory(baseUrl);
    await directory.create(recursive: true);
    await File('${directory.path}/manifest.json').writeAsString(
      const JsonEncoder.withIndent('  ').convert(manifest),
      flush: true,
    );
    final logoFile = File('${directory.path}/logo');
    if (logoBytes != null && logoBytes.isNotEmpty) {
      await logoFile.writeAsBytes(logoBytes, flush: true);
      return logoFile.path;
    }
    return await logoFile.exists() ? logoFile.path : '';
  }

  Future<Directory> _directory(String baseUrl) async {
    final root = await getApplicationSupportDirectory();
    final uri = Uri.parse(baseUrl);
    final port = uri.hasPort ? '_${uri.port}' : '';
    final raw = '${uri.scheme}_${uri.host}$port';
    final key = raw.replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_');
    return Directory('${root.path}/service_manifests/$key');
  }
}
