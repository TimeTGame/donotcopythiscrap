import 'dart:io';
import 'dart:convert';

/// Store identity is scoped to the endpoint and both signed application IDs.
/// Unrelated builds (including demo builds) do not select a store preset.
class LauncherBranding {
  const LauncherBranding(this.label, this.style, this.fullBleed, this.master);

  final String label;
  final String style;
  final bool fullBleed;
  final File? master;

  static LauncherBranding? forProfile(Map<String, dynamic> profile) {
    final app = profile['application'] as Map;
    final id = profile['identity'] as Map;
    final bundle = id['ios_bundle_id'];
    final catalog =
        jsonDecode(File('tool/launcher_icons/catalog.json').readAsStringSync())
            as Map;
    final entry = catalog[bundle] as Map?;
    if (entry == null || entry['origin'] != profile['backend']['base_url']) {
      return null;
    }
    if (id['android_application_id'] != bundle ||
        app['code'] != entry['code'] ||
        app['topology'] != entry['topology']) {
      throw const FormatException('Launcher identity does not match profile');
    }
    final label = app['display_name']?.toString().trim() ?? '';
    if (label.isEmpty) throw const FormatException('Missing application name');
    final source = entry['master'] as String?;
    final master = source == null ? null : File('tool/launcher_icons/$source');
    if (master != null && !master.existsSync()) {
      throw FormatException('Missing launcher master for $bundle');
    }
    return LauncherBranding(
      label,
      entry['style'] as String,
      entry['full_bleed'] == true,
      master,
    );
  }
}
