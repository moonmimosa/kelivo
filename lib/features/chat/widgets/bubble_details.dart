import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/chat_message.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/widgets/language_select_sheet.dart';
import '../controllers/selection_translation_controller.dart';
import 'selection_result_panel.dart';

typedef BubbleActions = ({
  VoidCallback translate,
  VoidCallback? toggleText,
  bool expanded,
});

/// Owns only this paragraph or voice clip. Never send the adjacent paragraphs
/// or the tool result to the translator.
class BubbleDetails extends StatefulWidget {
  const BubbleDetails({
    super.key,
    required this.message,
    required this.text,
    required this.builder,
    this.voice = false,
  });
  final ChatMessage message;
  final String text;
  final bool voice;
  final Widget Function(BuildContext, BubbleActions) builder;

  @override
  State<BubbleDetails> createState() => _BubbleDetailsState();
}

class _BubbleDetailsState extends State<BubbleDetails> {
  bool _showText = false;
  SelectionTranslationController? _translation;

  @override
  void didUpdateWidget(BubbleDetails oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text ||
        oldWidget.message.id != widget.message.id) {
      _translation?.dispose();
      _translation = null;
      _showText = false;
    }
  }

  @override
  void dispose() {
    _translation?.dispose();
    super.dispose();
  }

  Future<void> _translate() async {
    if (!mounted) return;
    final settings = context.read<SettingsProvider>();
    final text = widget.text;
    final language = await showLanguageSelector(
      context,
      languages: settings.visibleTranslationLanguages,
    );
    if (!mounted || language == null || text != widget.text) return;
    if (language.code == '__clear__') {
      _translation?.dispose();
      setState(() => _translation = null);
      return;
    }
    final controller = _translation ??= createBubbleTranslation(
      context,
      message: widget.message,
      text: text,
    );
    setState(() {});
    await controller.translate(language.displayName);
  }

  @override
  Widget build(BuildContext context) {
    final right = widget.message.role == 'user';
    final child = widget.builder(context, (
      translate: _translate,
      toggleText: widget.voice
          ? () {
              if (mounted) setState(() => _showText = !_showText);
            }
          : null,
      expanded: _showText,
    ));
    final labels = AppLocalizations.of(context)!;
    final cs = Theme.of(context).colorScheme;
    final gap = context.select<SettingsProvider, double>((s) => s.bubbleGap);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: right
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        child,
        if (_showText) ...[SizedBox(height: gap), _result(widget.text)],
        if (_translation case final translation?) ...[
          SizedBox(height: gap),
          ListenableBuilder(
            listenable: translation,
            builder: (context, _) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: right
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  _result(switch (translation.status) {
                    SelectionTranslationStatus.loading =>
                      labels.chatMessageWidgetTranslating,
                    SelectionTranslationStatus.failed =>
                      translation.error ??
                          labels.homePagePleaseSetupTranslateModel,
                    _ => translation.result,
                  }),
                  if (translation.status == SelectionTranslationStatus.complete)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(7, 4, 7, 0),
                      child: Text(
                        labels.chatMessageWidgetTranslationAttribution,
                        style: TextStyle(
                          fontSize: 11,
                          color: cs.onSurfaceVariant.withValues(alpha: .72),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ],
    );
  }

  Widget _result(String value) {
    final cs = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHigh.withValues(alpha: .88),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: .34),
          width: .6,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        child: SelectableText(
          value,
          style: TextStyle(fontSize: 15.5, height: 1.4, color: cs.onSurface),
        ),
      ),
    );
  }
}
