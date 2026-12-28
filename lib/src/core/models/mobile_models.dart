import 'package:sharix_mobile/src/auth/models/auth_configuration.dart';
import 'package:sharix_mobile/src/core/utils/json.dart';

class MobileManifest {
  const MobileManifest({
    required this.schemaVersion,
    required this.serviceCode,
    required this.name,
    required this.shortName,
    required this.description,
    required this.logoUrl,
    required this.theme,
    required this.webUrl,
    required this.accountUrl,
    required this.clientRequestUrl,
    required this.providerRequestUrl,
    required this.uiLanguages,
    required this.contentLanguages,
    required this.contentPrimaryLanguage,
    required this.contentTranslationAvailable,
    required this.hasLanguageCapabilities,
    required this.maps,
    required this.orderLocation,
    required this.features,
    required this.applications,
    required this.auth,
    required this.raw,
  });

  factory MobileManifest.fromJson(Map<String, dynamic> json) {
    final service = jsonMap(json['service']);
    final branding = jsonMap(json['branding']);
    final links = jsonMap(json['links']);
    final languageCapabilitiesPresent = json['languages'] is Map;
    final languages = jsonMap(json['languages']);
    final contentTranslation = jsonMap(languages['content_translation']);
    return MobileManifest(
      schemaVersion: jsonInt(json['schema_version'], 2),
      serviceCode: jsonString(service['code'], 'open'),
      name: jsonString(service['name'], 'ShariX'),
      shortName: jsonString(service['short_name'], 'ShariX'),
      description: jsonString(service['description']),
      logoUrl: jsonString(branding['logo_url']),
      theme: MobileThemeConfig.fromJson(jsonMap(branding['theme'])),
      webUrl: jsonString(links['web_url']),
      accountUrl: jsonString(links['account_url']),
      clientRequestUrl: jsonString(links['client_request_url']),
      providerRequestUrl: jsonString(links['provider_request_url']),
      uiLanguages: [
        for (final item in jsonList(languages['ui'])) item.toString(),
      ],
      contentLanguages: [
        for (final item in jsonList(languages['content'])) item.toString(),
      ],
      contentPrimaryLanguage: jsonString(languages['content_primary'], 'ru'),
      contentTranslationAvailable: jsonBool(contentTranslation['available']),
      hasLanguageCapabilities: languageCapabilitiesPresent,
      maps: jsonMap(json['maps']),
      orderLocation: MobileOrderLocationConfig.fromJson(
        jsonMap(json['order_location']),
      ),
      features: jsonMap(
        json['features'],
      ).map((key, value) => MapEntry(key, value == true)),
      applications: jsonMap(json['applications']),
      auth: AuthConfiguration.fromMap(jsonMap(json['auth'])),
      raw: json,
    );
  }

  final int schemaVersion;
  final String serviceCode;
  final String name;
  final String shortName;
  final String description;
  final String logoUrl;
  final MobileThemeConfig theme;
  final String webUrl;
  final String accountUrl;
  final String clientRequestUrl;
  final String providerRequestUrl;
  final List<String> uiLanguages;
  final List<String> contentLanguages;
  final String contentPrimaryLanguage;
  final bool contentTranslationAvailable;
  final bool hasLanguageCapabilities;
  final Map<String, dynamic> maps;
  final MobileOrderLocationConfig orderLocation;
  final Map<String, bool> features;
  final Map<String, dynamic> applications;
  final AuthConfiguration auth;
  final Map<String, dynamic> raw;

  Map<String, dynamic> get terminology => jsonMap(raw['terminology']);
}

class MobileOrderLocationConfig {
  const MobileOrderLocationConfig({
    required this.enabled,
    required this.roomType,
    required this.approximateRadiusMeters,
    required this.preStartIntervalSeconds,
    required this.preciseBeforeStartSeconds,
    required this.preciseIntervalSeconds,
    required this.distanceFilterMeters,
    required this.track,
  });

  factory MobileOrderLocationConfig.fromJson(Map<String, dynamic> json) {
    return MobileOrderLocationConfig(
      enabled: jsonBool(json['enabled']),
      roomType: jsonString(json['room_type'], 'order_location'),
      approximateRadiusMeters:
          jsonInt(
            json['approximate_radius_meters'],
            1000,
          ).clamp(1, 100000).toInt(),
      preStartIntervalSeconds:
          jsonInt(
            json['pre_start_interval_seconds'],
            300,
          ).clamp(5, 86400).toInt(),
      preciseBeforeStartSeconds:
          jsonInt(
            json['precise_before_start_seconds'],
            900,
          ).clamp(0, 86400).toInt(),
      preciseIntervalSeconds:
          jsonInt(json['precise_interval_seconds'], 10).clamp(5, 3600).toInt(),
      distanceFilterMeters:
          jsonInt(json['distance_filter_meters'], 15).clamp(0, 10000).toInt(),
      track: MobileOrderLocationTrackConfig.fromJson(jsonMap(json['track'])),
    );
  }

  final bool enabled;
  final String roomType;
  final int approximateRadiusMeters;
  final int preStartIntervalSeconds;
  final int preciseBeforeStartSeconds;
  final int preciseIntervalSeconds;
  final int distanceFilterMeters;
  final MobileOrderLocationTrackConfig track;
}

class MobileOrderLocationTrackConfig {
  const MobileOrderLocationTrackConfig({
    required this.enabled,
    required this.uploadIntervalSeconds,
    required this.minPointIntervalSeconds,
    required this.maxFileSizeMb,
    required this.endpointTemplate,
  });

  factory MobileOrderLocationTrackConfig.fromJson(Map<String, dynamic> json) {
    return MobileOrderLocationTrackConfig(
      enabled: jsonBool(json['enabled']),
      uploadIntervalSeconds:
          jsonInt(
            json['upload_interval_seconds'],
            300,
          ).clamp(30, 86400).toInt(),
      minPointIntervalSeconds:
          jsonInt(
            json['min_point_interval_seconds'],
            10,
          ).clamp(5, 3600).toInt(),
      maxFileSizeMb:
          jsonInt(json['max_file_size_mb'], 10).clamp(1, 100).toInt(),
      endpointTemplate: jsonString(
        json['endpoint_template'],
        '/dbsynce/api/v1/mobile/orders/{order_id}/provider-track/',
      ),
    );
  }

  final bool enabled;
  final int uploadIntervalSeconds;
  final int minPointIntervalSeconds;
  final int maxFileSizeMb;
  final String endpointTemplate;
}

class MobileThemeConfig {
  const MobileThemeConfig({
    required this.code,
    required this.light,
    required this.dark,
  });

  factory MobileThemeConfig.fromJson(Map<String, dynamic> json) =>
      MobileThemeConfig(
        code: jsonString(json['code'], 'base'),
        light: MobileThemePalette.fromJson(jsonMap(json['light'])),
        dark: MobileThemePalette.fromJson(jsonMap(json['dark'])),
      );

  final String code;
  final MobileThemePalette light;
  final MobileThemePalette dark;
}

class MobileThemePalette {
  MobileThemePalette._(this.tokens);

  factory MobileThemePalette.fromJson(Map<String, dynamic> json) =>
      MobileThemePalette._(
        Map.unmodifiable({
          for (final entry in json.entries)
            if (entry.value != null)
              entry.key.toLowerCase(): entry.value.toString().trim(),
        }),
      );

  final Map<String, String> tokens;

  String? operator [](String token) => tokens[token.toLowerCase()];
}

class UserProfile {
  const UserProfile({
    required this.id,
    required this.username,
    required this.displayName,
    required this.email,
    required this.phone,
    required this.groups,
    required this.raw,
  });

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
    id: jsonInt(json['id']),
    username: jsonString(json['username']),
    displayName:
        firstNonEmpty([
          json['full_name'],
          json['display_name'],
          '${jsonString(json['first_name'])} ${jsonString(json['last_name'])}',
          json['username'],
        ]) ??
        '',
    email: jsonString(json['email']),
    phone: firstNonEmpty([json['phone_number'], json['phone']]) ?? '',
    groups: [for (final item in jsonList(json['groups'])) item.toString()],
    raw: json,
  );

  final int id;
  final String username;
  final String displayName;
  final String email;
  final String phone;
  final List<String> groups;
  final Map<String, dynamic> raw;

  bool get hasClientRole => groups.any(
    (group) => const {
      'METASERVICE-CLIENT',
      'CORP-CLIENT',
    }.contains(group.toUpperCase()),
  );
  bool get hasProviderRole =>
      groups.any((group) => group.toUpperCase() == 'METASERVICE-PROVIDER');
}

class PersonalClientContext {
  const PersonalClientContext({
    required this.role,
    required this.profileExists,
    required this.orderAvailable,
    required this.reason,
    required this.requiresPlatformSync,
    required this.syncEnabled,
    required this.canActivateLocally,
    required this.accountUrl,
  });

  factory PersonalClientContext.fromJson(
    Map<String, dynamic> json, {
    required UserProfile user,
    required bool customerCapability,
  }) {
    if (json.isEmpty) {
      return PersonalClientContext(
        role: user.hasClientRole,
        profileExists: customerCapability && user.hasClientRole,
        orderAvailable: customerCapability && user.hasClientRole,
        reason: '',
        requiresPlatformSync: false,
        syncEnabled: false,
        canActivateLocally: false,
        accountUrl: '',
      );
    }
    return PersonalClientContext(
      role: jsonBool(json['role']),
      profileExists: jsonBool(json['profile_exists']),
      orderAvailable: jsonBool(json['order_available'] ?? json['available']),
      reason: jsonString(json['reason']),
      requiresPlatformSync: jsonBool(json['requires_platform_sync']),
      syncEnabled: jsonBool(json['sync_enabled']),
      canActivateLocally: jsonBool(json['can_activate_locally']),
      accountUrl: jsonString(json['account_url']),
    );
  }

  final bool role;
  final bool profileExists;
  final bool orderAvailable;
  final String reason;
  final bool requiresPlatformSync;
  final bool syncEnabled;
  final bool canActivateLocally;
  final String accountUrl;
}

class MobileBootstrap {
  const MobileBootstrap({
    required this.user,
    required this.roles,
    required this.scopes,
    required this.features,
    required this.capabilities,
    required this.customerCapability,
    required this.providerCapability,
    required this.client,
    required this.xmpp,
    required this.push,
    required this.raw,
  });

  factory MobileBootstrap.fromJson(Map<String, dynamic> json) {
    final directUser = jsonMap(json['user']);
    final userJson =
        directUser.isNotEmpty ? directUser : jsonMap(json['profile']);
    final capabilities = jsonMap(json['capabilities']);
    final scopesSource = json['scopes'] ?? capabilities['order_scopes'];
    final roles = [for (final item in jsonList(json['roles'])) item.toString()];
    final user = UserProfile.fromJson(userJson);
    final scopes = [for (final item in jsonList(scopesSource)) item.toString()];
    final customerCapability =
        capabilities.containsKey('customer_mode')
            ? jsonBool(capabilities['customer_mode'])
            : roles.any((role) => role.toLowerCase().contains('client')) ||
                user.hasClientRole ||
                scopes.any((scope) => scope.startsWith('client_'));
    final providerCapability =
        capabilities.containsKey('provider_mode')
            ? jsonBool(capabilities['provider_mode'])
            : roles.any((role) => role.toLowerCase().contains('provider')) ||
                user.hasProviderRole ||
                scopes.any((scope) => scope.startsWith('provider_'));
    return MobileBootstrap(
      user: user,
      roles: roles,
      scopes: scopes,
      features: jsonMap(
        json['features'],
      ).map((key, value) => MapEntry(key, value == true)),
      capabilities: capabilities,
      customerCapability: customerCapability,
      providerCapability: providerCapability,
      client: PersonalClientContext.fromJson(
        jsonMap(json['client']),
        user: user,
        customerCapability: customerCapability,
      ),
      xmpp: jsonMap(json['xmpp']),
      push: jsonMap(json['push']),
      raw: json,
    );
  }

  final UserProfile user;
  final List<String> roles;
  final List<String> scopes;
  final Map<String, bool> features;
  final Map<String, dynamic> capabilities;
  final bool customerCapability;
  final bool providerCapability;
  final PersonalClientContext client;
  final Map<String, dynamic> xmpp;
  final Map<String, dynamic> push;
  final Map<String, dynamic> raw;

  bool capability(String key) => jsonBool(capabilities[key]);

  bool get canUseCustomer => customerCapability;
  bool get canUseProvider => providerCapability;
  bool get customerOrderSettingsCapability =>
      capability('customer_order_settings');
  bool get canManageFrequentAddresses =>
      canUseCustomer && capability('frequent_addresses_manage');
  bool get canManagePreferredProviders =>
      canUseCustomer && capability('preferred_providers_manage');
  bool get xmppEnabled => jsonBool(xmpp['enabled']);
}
