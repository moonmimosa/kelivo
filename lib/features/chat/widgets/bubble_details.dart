import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/models/chat_message.dart';
import '../../../core/providers/settings_provider.dart';
import '../../../icons/lucide_adapter.dart';
import '../../../l10n/app_localizations.dart';
import '../../settings/widgets/language_select_sheet.dart';
import '../controllers/selection_translation_controller.dart';
import 'selection_result_panel.dart';

const bubbleResultStrikethrough = TextStyle(
  decoration: TextDecoration.lineThrough,
  decorationThickness: 1,
);

typedef BubbleActions = ({
  VoidCallback translate,
  VoidCallback? toggleText,
  Key surfaceKey,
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
  final _surfaceKey = GlobalKey();
  final _layoutKey = GlobalKey();
  ({double width, double inset})? _resultBounds;
  bool _measurementScheduled = false;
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
      _resultBounds = null;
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

  void _measureSurface(bool right) {
    if (_measurementScheduled || (!_showText && _translation == null)) return;
    _measurementScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _measurementScheduled = false;
      if (!mounted) return;
      final surface = _surfaceKey.currentContext?.findRenderObject();
      final layout = _layoutKey.currentContext?.findRenderObject();
      if (surface is! RenderBox ||
          layout is! RenderBox ||
          !surface.hasSize ||
          !layout.hasSize) {
        return;
      }
      final left = surface.localToGlobal(Offset.zero, ancestor: layout).dx;
      final width = surface.size.width;
      final inset = right ? layout.size.width - left - width : left;
      final bounds = (width: width, inset: inset.clamp(0.0, layout.size.width));
      if (_resultBounds != bounds) setState(() => _resultBounds = bounds);
    });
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
      surfaceKey: _surfaceKey,
    ));
    final labels = AppLocalizations.of(context)!;
    final bounds = _resultBounds;
    _measureSurface(right);
    Widget result(Widget card) {
      final measured = bounds!;
      return Padding(
        padding: EdgeInsets.only(
          top: 2,
          left: right ? 0 : measured.inset,
          right: right ? measured.inset : 0,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: measured.width),
          child: card,
        ),
      );
    }

    return Column(
      key: _layoutKey,
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: right
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: [
        NotificationListener<SizeChangedLayoutNotification>(
          onNotification: (_) {
            _measureSurface(right);
            return false;
          },
          child: SizeChangedLayoutNotifier(child: child),
        ),
        if (_showText && bounds != null)
          result(
            BubbleResultCard(
              child: SelectableText(
                widget.text,
                style: bubbleResultStrikethrough,
              ),
            ),
          ),
        if (_translation case final translation? when bounds != null)
          ListenableBuilder(
            listenable: translation,
            builder: (context, _) {
              return result(
                BubbleResultCard(
                  showAttribution:
                      translation.status == SelectionTranslationStatus.complete,
                  child: SelectableText(
                    switch (translation.status) {
                      SelectionTranslationStatus.loading =>
                        labels.chatMessageWidgetTranslating,
                      SelectionTranslationStatus.failed =>
                        translation.error ??
                            labels.homePagePleaseSetupTranslateModel,
                      _ => translation.result,
                    },
                    style:
                        translation.status ==
                            SelectionTranslationStatus.complete
                        ? bubbleResultStrikethrough
                        : null,
                  ),
                ),
              );
            },
          ),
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
        color: const Color(0xD9FFFFFF),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        child: DefaultTextStyle.merge(
          style: const TextStyle(
            fontSize: 15.5,
            height: 1.25,
            color: Color(0xFF181818),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              child,
              if (showAttribution) ...[
                const SizedBox(height: 4),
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
                          fontSize: 10,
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
