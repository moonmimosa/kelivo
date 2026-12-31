import 'dart:async';
import 'dart:typed_data';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';
import 'package:audio_session/audio_session.dart' as audio_session;

import '../../core/models/assistant.dart';
import '../../core/services/asr/system_asr_service.dart';
import '../../core/services/nianlun/callhome_client.dart';

/// 一通电话的生命周期：拨出/接听 → 说话 ↔ 播报 → 挂断。
///
/// 说话用的是系统语音识别（SystemAsrService），播报用的是后端 TTS 的 mp3。
/// 任何失败都不会把会话搞崩：转成 failed 状态给页面展示。
class CallSession extends ChangeNotifier {
  CallSession({
    required this.assistant,
    required this.client,
    this.incomingCallId = '',
    this.incomingReason = '',
  });

  final Assistant assistant;
  final CallhomeClient client;
  final String incomingCallId;
  final String incomingReason;

  static const Duration greetingDelay = Duration(milliseconds: 600);

  /// 让别处（轮询器）知道当前有没有一通电话在进行，避免重复弹页。
  static CallSession? activeSession;

  CallPhase phase = CallPhase.connecting;
  String? errorMessage;
  String callId = '';
  final List<CallTranscriptEntry> transcript = <CallTranscriptEntry>[];

  int elapsedSeconds = 0;
  bool muted = false;
  bool speaking = false;
  String partialText = '';

  Timer? _ticker;
  final SystemAsrService _asr = SystemAsrService();
  final AudioPlayer _player = AudioPlayer();
  bool _disposed = false;
  bool _listening = false;
  bool _expectingAsrStop = false;
  bool _turnInFlight = false;
  final StringBuffer _heard = StringBuffer();

  String get displayName =>
      assistant.name.isNotEmpty ? assistant.name : '小狗';

  bool get isIncoming => incomingCallId.isNotEmpty;

  // ---------------------------------------------------------------------------
  // 进入通话
  // ---------------------------------------------------------------------------

  /// AI 打来的电话：接起。
  Future<void> acceptIncoming() async {
    activeSession = this;
    try {
      final call = await client.answer(incomingCallId, 'accept');
      callId = call.id;
      await _prepareAudio();
      _setPhase(CallPhase.active);
      _startTicker();
      // 她先开口：来电总有由头（reason）。
      await _sendTurn(
        incomingReason.trim().isEmpty
            ? '（电话接通了，是用户接起来的）'
            : '（电话接通了。你刚才打来是想说：${incomingReason.trim()}）',
        isGreeting: true,
      );
    } catch (e) {
      _fail('接听失败：$e');
    }
  }

  /// 主动拨给她。
  Future<void> startOutgoing() async {
    activeSession = this;
    try {
      await client.ensureDeviceToken(assistant.nianlunWindowId);
      final call = await client.startCall();
      callId = call.id;
      await _prepareAudio();
      _setPhase(CallPhase.active);
      _startTicker();
      await Future<void>.delayed(greetingDelay);
      await _sendTurn('（电话接通了，是用户打给你的）', isGreeting: true);
    } catch (e) {
      _fail('拨号失败：$e');
    }
  }

  Future<void> _prepareAudio() async {
    try {
      final session = await audio_session.AudioSession.instance;
      await session.configure(
        audio_session.AudioSessionConfiguration(
          avAudioSessionCategory:
              audio_session.AVAudioSessionCategory.playAndRecord,
          avAudioSessionCategoryOptions:
              audio_session.AVAudioSessionCategoryOptions.defaultToSpeaker |
              audio_session.AVAudioSessionCategoryOptions.allowBluetooth,
        ),
      );
    } catch (e) {
      debugPrint('[callhome] audio session configure failed: $e');
    }
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (_disposed || phase != CallPhase.active) return;
      elapsedSeconds += 1;
      notifyListeners();
    });
  }

  // ---------------------------------------------------------------------------
  // 听与说
  // ---------------------------------------------------------------------------

  Future<void> _listen() async {
    if (_disposed ||
        phase != CallPhase.active ||
        muted ||
        speaking ||
        _turnInFlight ||
        _listening) {
      return;
    }
    _listening = true;
    _heard.clear();
    try {
      final ok = await _asr.start(
        onTranscript: (text, isFinal) {
          if (_disposed) return;
          if (isFinal) {
            _heard.write(text);
            partialText = _heard.toString();
          } else {
            partialText = '$_heard$text';
          }
          notifyListeners();
        },
        onSoundLevel: (_) {},
        onError: (_) {
          _expectingAsrStop = true;
        },
        onDone: () async {
          _listening = false;
          if (_disposed || phase != CallPhase.active) return;
          if (_expectingAsrStop) {
            _expectingAsrStop = false;
            return;
          }
          final heard = _heard.toString().trim();
          _heard.clear();
          if (heard.isEmpty) {
            await Future<void>.delayed(const Duration(milliseconds: 400));
            await _listen();
            return;
          }
          await _sendTurn(heard);
        },
      );
      if (!ok) _listening = false;
    } catch (e) {
      debugPrint('[callhome] asr listen failed: $e');
      _listening = false;
    }
  }

  Future<void> _pauseListening() async {
    if (!_listening) return;
    _expectingAsrStop = true;
    try {
      await _asr.stop();
    } catch (_) {}
    _listening = false;
  }

  Future<void> _sendTurn(String text, {bool isGreeting = false}) async {
    if (_disposed || phase != CallPhase.active || _turnInFlight) return;
    _turnInFlight = true;
    partialText = '';
    if (!isGreeting) transcript.add(CallTranscriptEntry(role: 'user', text: text));
    notifyListeners();
    try {
      await _pauseListening();
      final result = await client.turn(callId, text);
      transcript.add(CallTranscriptEntry(role: 'assistant', text: result.text));
      notifyListeners();
      await _playAudio(result.audioBytes);
    } catch (e) {
      transcript.add(
        CallTranscriptEntry(role: 'assistant', text: '（网络不太好，没听清，再试一次？）'),
      );
      notifyListeners();
    } finally {
      _turnInFlight = false;
      if (!_disposed && phase == CallPhase.active) await _listen();
    }
  }

  Future<void> _playAudio(List<int>? bytes) async {
    if (bytes == null || bytes.isEmpty) return;
    speaking = true;
    notifyListeners();
    final done = Completer<void>();
    StreamSubscription<PlayerState>? subscription;
    subscription = _player.onPlayerStateChanged.listen((state) {
      if (state == PlayerState.completed) {
        unawaited(subscription?.cancel());
        if (!done.isCompleted) done.complete();
      }
    });
    try {
      await _player.play(BytesSource(Uint8List.fromList(bytes)));
      await done.future;
    } catch (e) {
      debugPrint('[callhome] tts play failed: $e');
    } finally {
      await subscription.cancel();
      speaking = false;
      notifyListeners();
    }
  }

  // ---------------------------------------------------------------------------
  // 控制
  // ---------------------------------------------------------------------------

  Future<void> toggleMute() async {
    muted = !muted;
    notifyListeners();
    if (muted) {
      await _pauseListening();
    } else if (phase == CallPhase.active && !speaking && !_turnInFlight) {
      await _listen();
    }
  }

  Future<void> hangup() async {
    if (phase == CallPhase.ended) return;
    _setPhase(CallPhase.ended);
    _ticker?.cancel();
    await _pauseListening();
    try {
      await _player.stop();
    } catch (_) {}
    if (callId.isNotEmpty) {
      try {
        await client.answer(callId, 'hangup');
      } catch (e) {
        debugPrint('[callhome] hangup failed: $e');
      }
    }
    if (activeSession == this) activeSession = null;
    notifyListeners();
  }

  void _setPhase(CallPhase value) {
    phase = value;
    notifyListeners();
  }

  void _fail(String message) {
    errorMessage = message;
    phase = CallPhase.failed;
    activeSession = null;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _ticker?.cancel();
    if (activeSession == this) activeSession = null;
    _asr.dispose();
    _player.dispose();
    super.dispose();
  }
}

enum CallPhase { connecting, active, ended, failed }

class CallTranscriptEntry {
  const CallTranscriptEntry({required this.role, required this.text});

  final String role;
  final String text;
}

/// 从助手配置直接开一通电话：baseUrl/token 都来自年轮绑定。
extension AssistantCallSession on Assistant {
  CallSession createCallSession({
    String incomingCallId = '',
    String incomingReason = '',
  }) {
    final client = CallhomeClient(
      baseUrl: nianlunBaseUrl,
      toolToken: nianlunToken,
    );
    return CallSession(
      assistant: this,
      client: client,
      incomingCallId: incomingCallId,
      incomingReason: incomingReason,
    );
  }
}
