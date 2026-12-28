import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/chat_message.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../icons/lucide_adapter.dart';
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
    this.resultInset = 0,
  });
  final ChatMessage message;
  final String text;
  final bool voice;
  final double resultInset;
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
    final gap = context.select<SettingsProvider, double>((s) => s.bubbleGap);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: right
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        child,
        if (_showText) ...[
          SizedBox(height: gap),
          Padding(
            padding: EdgeInsets.only(left: widget.resultInset),
            child: BubbleResultCard(child: SelectableText(widget.text)),
          ),
        ],
        if (_translation case final translation?) ...[
          SizedBox(height: gap),
          ListenableBuilder(
            listenable: translation,
            builder: (context, _) {
              return Padding(
                padding: EdgeInsets.only(left: widget.resultInset),
                child: BubbleResultCard(
                  showAttribution:
                      translation.status == SelectionTranslationStatus.complete,
                  child: SelectableText(switch (translation.status) {
                    SelectionTranslationStatus.loading =>
                      labels.chatMessageWidgetTranslating,
                    SelectionTranslationStatus.failed =>
                      translation.error ??
                          labels.homePagePleaseSetupTranslateModel,
                    _ => translation.result,
                  }),
                ),
              );
            },
          ),
        ],
      ],
    );
  }
}

class BubbleResultCard extends StatelessWidget {
  const BubbleResultCard({
    super.key,
    required this.child,
    this.showAttribution = false,
  });

  final Widget child;
  final bool showAttribution;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE9E9E9), width: .6),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            fontSize: 15.5,
            height: 1.4,
            color: Color(0xFF181818),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              child,
              if (showAttribution) ...[
                const SizedBox(height: 7),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const DecoratedBox(
                      decoration: BoxDecoration(
                        color: Color(0xFF858585),
                        shape: BoxShape.circle,
                      ),
                      child: Padding(
                        padding: EdgeInsets.all(1.5),
                        child: Icon(Lucide.Check, size: 9, color: Colors.white),
                      ),
                    ),
                    const SizedBox(width: 5),
                    Flexible(
                      child: Text(
                        AppLocalizations.of(
                          context,
                        )!.chatMessageWidgetTranslationAttribution,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Color(0xFF737373),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
