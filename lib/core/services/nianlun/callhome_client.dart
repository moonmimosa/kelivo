import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'nianlun_client.dart';

/// Callhome（小狗来电）的设备端 API 客户端。
///
/// 两种令牌：
/// - tool token（助手配置里的 nianlunToken）：只用于 /pair 换设备令牌；
/// - device token：配对后长期有效，用于通话的一切操作。
class CallhomeClient {
  CallhomeClient({
    required this.baseUrl,
    required this.toolToken,
    this.deviceToken = '',
    http.Client? httpClient,
    this.timeout = const Duration(seconds: 60),
  }) : _client = httpClient;

  final String baseUrl;
  final String toolToken;
  String deviceToken;
  final Duration timeout;
  final http.Client? _client;

  static const String _tokenKeyPrefix = 'nianlun-callhome-device-';

  Map<String, String> _headers({required bool deviceAuth}) => {
    'Content-Type': 'application/json',
    'Authorization': 'Bearer ${deviceAuth ? deviceToken : toolToken.trim()}',
  };

  Uri _uri(String path) =>
      Uri.parse('${NianlunClient.normalizeBaseUrl(baseUrl)}$path');

  Future<T> _send<T>(
    Future<http.Response> Function() run,
    T Function(http.Response) parse,
  ) async {
    final owned = _client == null;
    final client = _client ?? http.Client();
    try {
      final response = await run().timeout(timeout);
      if (response.statusCode != 200) {
        throw NianlunHttpException(response.statusCode, response.body);
      }
      return parse(response);
    } finally {
      if (owned) client.close();
    }
  }

  // ---------------------------------------------------------------------------
  // 设备令牌的持久化：每个窗口一枚，配对一次长期使用。
  // ---------------------------------------------------------------------------

  static Future<String> loadDeviceToken(String windowId) async {
    if (windowId.isEmpty) return '';
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('$_tokenKeyPrefix$windowId') ?? '';
  }

  static Future<void> saveDeviceToken(String windowId, String token) async {
    if (windowId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('$_tokenKeyPrefix$windowId', token);
  }

  /// 确保手上有设备令牌：优先本地缓存，否则用 tool token 现场配对。
  Future<String> ensureDeviceToken(String windowId) async {
    if (deviceToken.isNotEmpty) return deviceToken;
    final cached = await loadDeviceToken(windowId);
    if (cached.isNotEmpty) {
      deviceToken = cached;
      return deviceToken;
    }
    final paired = await pair(windowId);
    deviceToken = paired;
    await saveDeviceToken(windowId, paired);
    return deviceToken;
  }

  Future<String> pair(String windowId) => _send(
    () => http.post(
      _uri('/api/callhome/pair'),
      headers: _headers(deviceAuth: false),
      body: jsonEncode({'window_id': windowId}),
    ),
    (response) =>
        (jsonDecode(response.body) as Map<String, dynamic>)['device_token']
            as String,
  );

  Future<CallhomeStatus> status() => _send(
    () => http.get(_uri('/api/callhome/status'),
        headers: _headers(deviceAuth: true)),
    (response) => CallhomeStatus.fromJson(
      jsonDecode(response.body) as Map<String, dynamic>,
    ),
  );

  /// 用户主动拨出：后端直接把通话置为接通态。
  Future<CallhomeCall> startCall() => _send(
    () => http.post(_uri('/api/callhome/calls/start'),
        headers: _headers(deviceAuth: true)),
    (response) => CallhomeCall.fromJson(
      ((jsonDecode(response.body) as Map<String, dynamic>)['call'] ??
              const <String, dynamic>{})
          .cast<String, dynamic>(),
    ),
  );

  Future<CallhomeCall> answer(String callId, String action) => _send(
    () => http.post(
      _uri('/api/callhome/calls/${Uri.encodeComponent(callId)}/answer'),
      headers: _headers(deviceAuth: true),
      body: jsonEncode({'action': action, 'note': ''}),
    ),
    (response) => CallhomeCall.fromJson(
      ((jsonDecode(response.body) as Map<String, dynamic>)['call'] ??
              const <String, dynamic>{})
          .cast<String, dynamic>(),
    ),
  );

  Future<CallhomeTurnResult> turn(String callId, String text) => _send(
    () => http.post(
      _uri('/api/callhome/calls/${Uri.encodeComponent(callId)}/turn'),
      headers: _headers(deviceAuth: true),
      body: jsonEncode({'text': text}),
    ),
    (response) {
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final audioBase64 = data['audio_base64'] as String?;
      return CallhomeTurnResult(
        text: (data['text'] as String?) ?? '',
        audioBytes: audioBase64 == null || audioBase64.isEmpty
            ? null
            : base64Decode(audioBase64),
        ttsError: data['tts_error'] as String?,
      );
    },
  );
}

class CallhomeCall {
  const CallhomeCall({
    required this.id,
    required this.status,
    this.reason = '',
    this.createdAt,
  });

  final String id;
  final String status;
  final String reason;
  final DateTime? createdAt;

  bool get isPending => status == 'pending';
  bool get isAccepted => status == 'accepted';

  static CallhomeCall fromJson(Map<String, dynamic> json) => CallhomeCall(
    id: (json['id'] as String?) ?? '',
    status: (json['status'] as String?) ?? '',
    reason: (json['reason'] as String?) ?? '',
    createdAt: NianlunDelivery.parseServerTime(
      json['created_at'] as String?,
    ),
  );
}

class CallhomeStatus {
  const CallhomeStatus({
    required this.assistantName,
    required this.activeCall,
    required this.ttsConfigured,
  });

  final String assistantName;
  final CallhomeCall? activeCall;
  final bool ttsConfigured;

  static CallhomeStatus fromJson(Map<String, dynamic> json) => CallhomeStatus(
    assistantName: (json['assistant_name'] as String?) ?? '',
    activeCall: json['active_call'] == null
        ? null
        : CallhomeCall.fromJson(
            (json['active_call'] as Map<String, dynamic>),
          ),
    ttsConfigured: (json['tts_configured'] as bool?) ?? false,
  );
}

class CallhomeTurnResult {
  const CallhomeTurnResult({
    required this.text,
    this.audioBytes,
    this.ttsError,
  });

  final String text;
  final List<int>? audioBytes;
  final String? ttsError;
}
