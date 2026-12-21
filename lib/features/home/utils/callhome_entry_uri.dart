import 'package:Kelivo/core/models/assistant.dart';
import 'package:Kelivo/core/services/nianlun/nianlun_client.dart';

Uri? callhomeEntryUri(Assistant assistant) {
  final baseUrl = NianlunClient.normalizeBaseUrl(assistant.nianlunBaseUrl);
  final windowId = assistant.nianlunWindowId.trim();
  final token = assistant.nianlunToken.trim();
  if (!assistant.nianlunEnabled ||
      baseUrl.isEmpty ||
      windowId.isEmpty ||
      token.isEmpty) {
    return null;
  }

  final fragment = Uri(
    queryParameters: {'window_id': windowId, 'token': token},
  ).query;
  return Uri.parse('$baseUrl/callhome/').replace(fragment: fragment);
}
