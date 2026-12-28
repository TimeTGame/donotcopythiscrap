/// TLS may terminate before Open, which can return an HTTP logo on its own host.
Uri serviceLogoUri(String baseUrl, String source) {
  final base = Uri.parse(baseUrl);
  final logo = base.resolve(source);
  if (base.scheme == 'https' &&
      logo.scheme == 'http' &&
      base.host == logo.host &&
      logo.userInfo.isEmpty &&
      (!logo.hasPort || logo.port == 80)) {
    return logo.replace(scheme: 'https', port: base.port);
  }
  return logo;
}
