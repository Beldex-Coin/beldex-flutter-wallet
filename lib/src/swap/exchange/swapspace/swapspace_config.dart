/// Where SwapSpace requests go. Set `SWAPSPACE_BASE_URL` in `.env`, either to
/// SwapSpace's API or to a proxy (`tool/swapspace-proxy`).
///
/// A proxy adds the API key and the user's IP address, so the app needs neither.
/// Calling SwapSpace directly, the app sends its API key and looks up the
/// user's public IP at [ipLookupUrl] when creating an exchange.
class SwapspaceConfig {
  const SwapspaceConfig({
    this.baseUrl = '',
    this.apiKey = '',
  });

  factory SwapspaceConfig.fromEnvironment({String apiKey = ''}) {
    const baseUrl = String.fromEnvironment('SWAPSPACE_BASE_URL');
    return SwapspaceConfig(
      baseUrl: baseUrl,
      apiKey: apiKey,
    );
  }

  static const ipLookupUrl = String.fromEnvironment('IP_LOOKUP_URL');
  static const mediaBaseUrl = String.fromEnvironment('SWAPSPACE_MEDIA_URL');

  final String baseUrl;
  final String apiKey;

  /// Any address outside SwapSpace's own domain is treated as a proxy, which
  /// never receives the API key.
  bool get usesProxy {
    final host = Uri.tryParse(baseUrl)?.host ?? '';
    return host != 'swapspace.co' && !host.endsWith('.swapspace.co');
  }
}
