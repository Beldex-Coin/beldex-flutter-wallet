/// Where SwapSpace requests go.
///
/// Recommended: run the proxy in `tool/swapspace-proxy` and build with
/// `--dart-define=SWAPSPACE_BASE_URL=https://your-host/api/v2`. The proxy adds
/// the API key and the user's IP address, so the app needs neither.
///
/// Without a proxy the app calls SwapSpace directly with its API key. Creating
/// an exchange then also needs `--dart-define=SWAPSPACE_USER_IP=<ip>`, which is
/// only meant for testing.
class SwapspaceConfig {
  const SwapspaceConfig({
    this.baseUrl = directBaseUrl,
    this.apiKey = '',
    this.userIp = '',
  });

  factory SwapspaceConfig.fromEnvironment({String apiKey = ''}) {
    const baseUrl = String.fromEnvironment('SWAPSPACE_BASE_URL');
    const userIp = String.fromEnvironment('SWAPSPACE_USER_IP');
    return SwapspaceConfig(
      baseUrl: baseUrl.isEmpty ? directBaseUrl : baseUrl,
      apiKey: apiKey,
      userIp: userIp,
    );
  }

  static const directBaseUrl = 'https://api.swapspace.co/api/v2';
  static const mediaBaseUrl = 'https://storage.swapspace.co';

  final String baseUrl;
  final String apiKey;
  final String userIp;

  bool get usesProxy => baseUrl != directBaseUrl;
}
