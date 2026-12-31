import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/models/assistant.dart';
import '../../../shared/widgets/avatar_image.dart';
import '../../../shared/widgets/emoji_text.dart';
import '../call_session.dart';

/// 全屏通话页：暗色渐变 + 头像 + 状态 + 挂断。
/// 来电时顶部多一条她打来的理由；接通后底部显示实时听到的文字和她的回复。
class CallPage extends StatefulWidget {
  const CallPage({super.key, required this.session});

  final CallSession session;

  /// 主动拨给她：现配 client、现起会话。
  static Future<void> dial(BuildContext context, Assistant assistant) {
    final session = assistant.createCallSession();
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => CallPage(session: session)),
    );
  }

  /// AI 打来的电话：弹全屏来电页。
  static Future<void> incoming(BuildContext context, Assistant assistant,
      {required String callId, required String reason}) {
    final session = assistant.createCallSession(
      incomingCallId: callId,
      incomingReason: reason,
    );
    return Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute<void>(builder: (_) => CallPage(session: session)),
    );
  }

  @override
  State<CallPage> createState() => _CallPageState();
}

class _CallPageState extends State<CallPage> {
  @override
  void initState() {
    super.initState();
    final session = widget.session;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (session.isIncoming) {
        session.acceptIncoming();
      } else {
        session.startOutgoing();
      }
    });
  }

  String get _durationLabel {
    final s = widget.session.elapsedSeconds;
    final m = s ~/ 60;
    final r = s % 60;
    return '${m.toString().padLeft(2, '0')}:${r.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final session = widget.session;
    return PopScope(
      canPop: session.phase == CallPhase.ended ||
          session.phase == CallPhase.failed,
      child: Scaffold(
        body: AnimatedBuilder(
          animation: session,
          builder: (context, _) {
            return Container(
              width: double.infinity,
              height: double.infinity,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFF2A2A35), Color(0xFF15151C)],
                ),
              ),
              child: SafeArea(
                child: Column(
                  children: [
                    const Spacer(flex: 2),
                    _avatar(session),
                    const SizedBox(height: 24),
                    Text(
                      session.displayName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      _statusText(session),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 15,
                      ),
                    ),
                    if (session.isIncoming &&
                        session.incomingReason.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 32, right: 32),
                        child: Text(
                          session.incomingReason.trim(),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: Colors.white.withValues(alpha: 0.5),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    const Spacer(flex: 2),
                    _transcript(session),
                    const SizedBox(height: 24),
                    _controls(context, session),
                    const SizedBox(height: 28),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _avatar(CallSession session) {
    const size = 112.0;
    final av = session.assistant.avatar?.trim() ?? '';
    Widget inner;
    if (av.isNotEmpty && !av.startsWith('http') && !av.startsWith('/')) {
      inner = Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        child: EmojiText(av.characters.take(1).toString(), fontSize: 56),
      );
    } else if (av.isNotEmpty) {
      inner = AvatarImage(
        source: av,
        isNetwork: av.startsWith('http'),
        size: size,
        fallback: Text(
          session.displayName.characters.first.toUpperCase(),
          style: const TextStyle(color: Colors.white, fontSize: 44),
        ),
      );
    } else {
      inner = Center(
        child: Text(
          session.displayName.characters.first.toUpperCase(),
          style: const TextStyle(color: Colors.white, fontSize: 44),
        ),
      );
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white.withValues(alpha: 0.08),
        border: Border.all(color: Colors.white.withValues(alpha: 0.15)),
      ),
      clipBehavior: Clip.antiAlias,
      child: inner,
    );
  }

  String _statusText(CallSession session) {
    switch (session.phase) {
      case CallPhase.connecting:
        return session.isIncoming ? '来电…' : '正在呼叫…';
      case CallPhase.active:
        if (session.speaking) return '正在说话';
        if (session.muted) return '已静音';
        if (session.partialText.isNotEmpty) return '在听：${session.partialText}';
        return _durationLabel;
      case CallPhase.ended:
        return '通话结束 · $_durationLabel';
      case CallPhase.failed:
        return session.errorMessage ?? '通话失败';
    }
  }

  Widget _transcript(CallSession session) {
    final entries = session.transcript;
    if (entries.isEmpty) return const SizedBox(height: 8);
    final recent = entries.length > 2 ? entries.sublist(entries.length - 2) : entries;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: Column(
        children: [
          for (final entry in recent)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                entry.role == 'assistant'
                    ? entry.text
                    : '你：${entry.text}',
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: Colors.white.withValues(alpha: entry.role == 'assistant' ? 0.85 : 0.45),
                  fontSize: 14,
                  height: 1.4,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _controls(BuildContext context, CallSession session) {
    final ended =
        session.phase == CallPhase.ended || session.phase == CallPhase.failed;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (!ended) ...[
          _roundButton(
            icon: session.muted ? Icons.mic_off : Icons.mic,
            label: session.muted ? '取消静音' : '静音',
            onTap: () => session.toggleMute(),
            highlight: session.muted,
          ),
          const SizedBox(width: 48),
        ],
        _roundButton(
          icon: ended ? Icons.close : Icons.call_end,
          label: ended ? '关闭' : '挂断',
          size: ended ? 64 : 76,
          color: ended ? Colors.white24 : const Color(0xFFE5484D),
          onTap: () async {
            if (ended) {
              Navigator.of(context).pop();
              return;
            }
            await session.hangup();
            setState(() {});
          },
        ),
      ],
    );
  }

  Widget _roundButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
    double size = 64,
    Color color = Colors.white24,
    bool highlight = false,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Material(
          color: highlight ? Colors.white70 : color,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: onTap,
            child: SizedBox(
              width: size,
              height: size,
              child: Icon(
                icon,
                color: highlight ? Colors.black : Colors.white,
                size: size * 0.42,
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          label,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.55),
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
