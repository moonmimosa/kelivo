import 'package:flutter/foundation.dart' show defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show LengthLimitingTextInputFormatter;
import 'package:provider/provider.dart';
import 'package:syncfusion_flutter_core/theme.dart';
import 'package:syncfusion_flutter_sliders/sliders.dart';

import '../../../core/providers/settings_provider.dart';
import '../../../icons/lucide_adapter.dart';
import '../../../icons/reasoning_icons.dart';
import '../../../l10n/app_localizations.dart';
import '../../../core/services/haptics.dart';
import '../../../shared/widgets/ios_switch.dart';
import '../../../shared/widgets/ios_form_text_field.dart';
import '../../../shared/widgets/ios_tactile.dart';
import '../../../shared/widgets/ios_tile_button.dart';
import '../../../theme/app_font_weights.dart';
import '../../../theme/app_semantic_colors.dart';
import '../../../theme/chat_bubble_style.dart';
import '../../../theme/custom_theme.dart';
import '../../../theme/palettes.dart';
import '../../../theme/theme_factory.dart';
import '../../chat/widgets/chat_surface.dart';
import '../../chat/widgets/avatar_caption.dart';
import '../../chat/widgets/chat_bubble_anchor.dart';
import '../../chat/widgets/frosted/chat_frosted_backdrop.dart';
import '../../chat/widgets/frosted/frosted_surface.dart';
import '../../home/pages/home_mobile_layout.dart';
import '../widgets/custom_theme_widgets.dart';
import 'package:Kelivo/shared/widgets/section_card.dart';

class MessageStyleSettingsPage extends StatelessWidget {
  const MessageStyleSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        leading: Tooltip(
          message: l10n.settingsPageBackButton,
          child: IosIconButton(
            icon: Lucide.ArrowLeft,
            color: cs.onSurface,
            size: 22,
            minSize: 44,
            semanticLabel: l10n.settingsPageBackButton,
            onTap: () => Navigator.of(context).maybePop(),
          ),
        ),
        title: Text(l10n.messageStyleSettingsPageTitle),
        actions: [
          Tooltip(
            message: l10n.messageStyleSettingsPageReset,
            child: IosIconButton(
              icon: Lucide.RotateCcw,
              color: cs.onSurface,
              size: 20,
              minSize: 44,
              semanticLabel: l10n.messageStyleSettingsPageReset,
              onTap: () => resetMessageStyleSettings(context),
            ),
          ),
        ],
      ),
      body: const MessageStyleSettingsBody(),
    );
  }
}

Future<void> resetMessageStyleSettings(BuildContext context) async {
  final ok = await _confirmReset(context);
  if (!ok || !context.mounted) return;
  final settings = context.read<SettingsProvider>();
  await Future.wait([
    settings.setChatBubbleStyleOverrides(const ChatBubbleStyleOverrides()),
    settings.resetThinkingToolCardStyle(),
    settings.setShowAssistantBodyBubble(true),
    settings.setUserBubbleSplitParagraphs(true),
    settings.setBubbleTailsVisible(true),
    settings.setUserBubbleTailPosition(.5),
    settings.setAssistantBubbleTailPosition(.5),
    settings.setBubbleGap(8),
    settings.setBubbleHorizontalPadding(10),
    settings.setBubbleVerticalPadding(10),
    settings.setChatAvatarSize(40),
    settings.setChatAvatarRadius(5),
    settings.setChatAvatarBesideMessage(false),
    settings.setShowUserAvatar(true),
    settings.setSquareChatAvatars(true),
    settings.setAvatarCaption('♡', user: false),
    settings.setAvatarCaption('♡', user: true),
    settings.setAvatarCaptionsEnabled(true),
  ]);
}

Future<void> showMessageStyleSettingsDialog(BuildContext context) {
  final l10n = AppLocalizations.of(context)!;
  final cs = Theme.of(context).colorScheme;
  return showAppDialog<void>(
    context,
    maxWidth: 520,
    child: SizedBox(
      height: MediaQuery.of(context).size.height * 0.82,
      child: Column(
        children: [
          AppDialogHeader(
            title: l10n.messageStyleSettingsPageTitle,
            actions: [
              IosIconButton(
                icon: Lucide.RotateCcw,
                size: 18,
                color: cs.onSurface.withValues(alpha: 0.62),
                semanticLabel: l10n.messageStyleSettingsPageReset,
                onTap: () => resetMessageStyleSettings(context),
              ),
            ],
          ),
          const Expanded(child: MessageStyleSettingsBody()),
        ],
      ),
    ),
  );
}

class MessageStyleSettingsBody extends StatefulWidget {
  const MessageStyleSettingsBody({super.key});

  @override
  State<MessageStyleSettingsBody> createState() =>
      _MessageStyleSettingsBodyState();
}

class _MessageStyleSettingsBodyState extends State<MessageStyleSettingsBody> {
  bool? _editingDark;
  ChatBubbleStyleTarget _editingTarget = ChatBubbleStyleTarget.assistant;
  ThemeData? _cachedLightTheme;
  ThemeData? _cachedDarkTheme;
  String? _previewThemeKey;

  bool get _isEditingDark =>
      _editingDark ?? Theme.of(context).brightness == Brightness.dark;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final settings = context.watch<SettingsProvider>();
    final style = settings.chatMessageBackgroundStyle;
    final customCards =
        settings.canCustomizeThinkingToolCards &&
        settings.customizeThinkingToolCards;
    final editingTarget =
        !customCards && _editingTarget == ChatBubbleStyleTarget.thinkingToolCard
        ? ChatBubbleStyleTarget.assistant
        : _editingTarget;
    final overrides = settings.chatBubbleStyleOverridesFor(editingTarget);
    Future<void> updateOverrides(ChatBubbleStyleOverrides value) =>
        settings.setChatBubbleStyleOverridesFor(editingTarget, value);
    final editingDark = _isEditingDark;
    final isDefault = style == ChatMessageBackgroundStyle.defaultStyle;
    final previewThemes = _previewThemes(context);
    final lightTheme = previewThemes.$1;
    final darkTheme = previewThemes.$2;
    final previewTheme = editingDark ? darkTheme : lightTheme;
    final resolved = resolveBubbleStyle(
      previewTheme.colorScheme,
      previewTheme.brightness,
      style,
      overrides,
    );

    final stylePicker = SectionCard(
      children: [
        _StyleRow(
          style: ChatMessageBackgroundStyle.defaultStyle,
          label: l10n.displaySettingsPageChatMessageBackgroundDefault,
          subtitle: l10n.messageStyleSettingsPageStyleDefaultSubtitle,
          selected: isDefault,
          onTap: () => settings.setChatMessageBackgroundStyle(
            ChatMessageBackgroundStyle.defaultStyle,
          ),
        ),
        _iosDivider(context),
        _StyleRow(
          style: ChatMessageBackgroundStyle.frosted,
          label: l10n.displaySettingsPageChatMessageBackgroundFrosted,
          subtitle: l10n.messageStyleSettingsPageStyleFrostedSubtitle,
          selected: style == ChatMessageBackgroundStyle.frosted,
          onTap: () => settings.setChatMessageBackgroundStyle(
            ChatMessageBackgroundStyle.frosted,
          ),
        ),
        _iosDivider(context),
        _StyleRow(
          style: ChatMessageBackgroundStyle.solid,
          label: l10n.displaySettingsPageChatMessageBackgroundSolid,
          subtitle: l10n.messageStyleSettingsPageStyleSolidSubtitle,
          selected: style == ChatMessageBackgroundStyle.solid,
          onTap: () => settings.setChatMessageBackgroundStyle(
            ChatMessageBackgroundStyle.solid,
          ),
        ),
      ],
    );

    final layoutCard = SectionCard(
      children: [
        if (!isDefault)
          _SwitchRow(
            label: l10n.messageStyleSettingsPageShowAssistantBodyBubble,
            subtitle:
                l10n.messageStyleSettingsPageShowAssistantBodyBubbleSubtitle,
            value: settings.assistantBodyBubbleVisible,
            onChanged: settings.setShowAssistantBodyBubble,
          ),
        if (settings.assistantBubbleLayoutEnabled) ...[
          if (!isDefault) _iosDivider(context),
          _SwitchRow(
            label: l10n.messageStyleSettingsPageAssistantFitContent,
            subtitle: l10n.messageStyleSettingsPageAssistantFitContentSubtitle,
            value: settings.assistantBubbleFitContent,
            onChanged: settings.setAssistantBubbleFitContent,
          ),
          _iosDivider(context),
          _SwitchRow(
            label: l10n.messageStyleSettingsPageAssistantSplitParagraphs,
            subtitle:
                l10n.messageStyleSettingsPageAssistantSplitParagraphsSubtitle,
            value: settings.assistantBubbleSplitParagraphs,
            onChanged: settings.setAssistantBubbleSplitParagraphs,
          ),
        ],
        if (settings.canCustomizeThinkingToolCards) ...[
          _iosDivider(context),
          _SwitchRow(
            label: l10n.messageStyleSettingsPageCustomizeThinkingToolCards,
            subtitle:
                l10n.messageStyleSettingsPageCustomizeThinkingToolCardsSubtitle,
            value: customCards,
            onChanged: (enabled) async {
              if (enabled) {
                setState(
                  () => _editingTarget = ChatBubbleStyleTarget.thinkingToolCard,
                );
              }
              await settings.setCustomizeThinkingToolCards(enabled);
            },
          ),
        ],
      ],
    );

    Widget slider(
      String label,
      double value,
      double min,
      double max,
      ValueChanged<double> change, {
      bool percent = false,
    }) => _SliderRow(
      label: label,
      valueText: percent
          ? '${(value * 100).round()}%'
          : value.round().toString(),
      child: _ThemedSlider(
        value: value,
        min: min,
        max: max,
        stepSize: percent ? .05 : 1,
        onChanged: change,
      ),
    );

    Widget group(String title, IconData icon, List<Widget> children) =>
        ExpansionTile(
          title: Text(
            title,
            style: TextStyle(fontSize: 15, fontWeight: AppFontWeights.medium),
          ),
          leading: Icon(icon, size: 18),
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 14),
          children: children,
        );

    final geometry = SectionCard(
      children: [
        group(l10n.messageStyleSettingsPageBubbles, Lucide.MessageCircle, [
          _SwitchRow(
            label: l10n.messageStyleSettingsPageUserSplitParagraphs,
            value: settings.userBubbleSplitParagraphs,
            onChanged: settings.setUserBubbleSplitParagraphs,
          ),
          slider(
            l10n.messageStyleSettingsPageBubbleGap,
            settings.bubbleGap,
            2,
            16,
            settings.setBubbleGap,
          ),
          slider(
            l10n.messageStyleSettingsPageBubbleHorizontalPadding,
            settings.bubbleHorizontalPadding,
            4,
            24,
            settings.setBubbleHorizontalPadding,
          ),
          slider(
            l10n.messageStyleSettingsPageBubbleVerticalPadding,
            settings.bubbleVerticalPadding,
            4,
            20,
            settings.setBubbleVerticalPadding,
          ),
        ]),
        _iosDivider(context),
        group(l10n.messageStyleSettingsPageTails, Lucide.MessageSquare, [
          _SwitchRow(
            label: l10n.messageStyleSettingsPageBubbleTails,
            value: settings.bubbleTailsVisible,
            onChanged: settings.setBubbleTailsVisible,
          ),
          if (settings.bubbleTailsVisible) ...[
            slider(
              l10n.messageStyleSettingsPageAssistantTailPosition,
              settings.assistantBubbleTailPosition,
              .1,
              .9,
              settings.setAssistantBubbleTailPosition,
              percent: true,
            ),
            slider(
              l10n.messageStyleSettingsPageUserTailPosition,
              settings.userBubbleTailPosition,
              .1,
              .9,
              settings.setUserBubbleTailPosition,
              percent: true,
            ),
          ],
        ]),
        _iosDivider(context),
        group(l10n.messageStyleSettingsPageAvatars, Lucide.User, [
          _SwitchRow(
            label: l10n.messageStyleSettingsPageShowAvatars,
            value: settings.showUserAvatar,
            onChanged: settings.setShowUserAvatar,
          ),
          _SwitchRow(
            label: l10n.messageStyleSettingsPageAvatarBesideMessage,
            value: settings.chatAvatarBesideMessage,
            onChanged: settings.setChatAvatarBesideMessage,
          ),
          if (defaultTargetPlatform == TargetPlatform.iOS)
            _SwitchRow(
              label: l10n.messageStyleSettingsPageShowAvatarCaptions,
              value: settings.avatarCaptionsEnabled,
              onChanged: settings.setAvatarCaptionsEnabled,
            ),
          slider(
            l10n.messageStyleSettingsPageAvatarSize,
            settings.chatAvatarSize,
            28,
            56,
            settings.setChatAvatarSize,
          ),
          _SwitchRow(
            label: l10n.displaySettingsPageSquareChatAvatarsTitle,
            value: settings.squareChatAvatars,
            onChanged: settings.setSquareChatAvatars,
          ),
          if (settings.squareChatAvatars)
            slider(
              l10n.messageStyleSettingsPageAvatarRadius,
              settings.chatAvatarRadius.clamp(0.0, settings.chatAvatarSize / 2),
              0,
              (settings.chatAvatarSize / 2).ceilToDouble(),
              settings.setChatAvatarRadius,
            ),
          if (defaultTargetPlatform == TargetPlatform.iOS) ...[
            _AvatarCaptionField(
              label: l10n.messageStyleSettingsPageAssistantAvatarCaption,
              value: settings.assistantAvatarCaption,
              onChanged: (value) =>
                  settings.setAvatarCaption(value, user: false),
            ),
            _AvatarCaptionField(
              label: l10n.messageStyleSettingsPageUserAvatarCaption,
              value: settings.userAvatarCaption,
              onChanged: (value) =>
                  settings.setAvatarCaption(value, user: true),
            ),
          ],
        ]),
      ],
    );

    final preview = _PreviewPanel(
      theme: previewTheme,
      editingDark: editingDark,
      editingTarget: editingTarget,
      style: style,
      userOverrides: settings.userChatBubbleStyleOverrides,
      assistantOverrides: settings.assistantChatBubbleStyleOverrides,
      thinkingToolOverrides: customCards
          ? settings.chatBubbleStyleOverridesFor(
              ChatBubbleStyleTarget.thinkingToolCard,
            )
          : null,
    );

    final params = SectionCard(
      children: [
        if (style == ChatMessageBackgroundStyle.frosted) ...[
          _SliderRow(
            label: l10n.messageStyleSettingsPageBlur,
            valueText: resolved.blurSigma.round().toString(),
            child: _ThemedSlider(
              value: resolved.blurSigma,
              min: 0,
              max: 30,
              stepSize: 1,
              onChanged: (v) =>
                  updateOverrides(overrides.copyWith(blurSigma: () => v)),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
            child: Text(
              l10n.messageStyleSettingsPageBlurHint,
              style: TextStyle(
                fontSize: 12,
                height: 1.35,
                color: cs.onSurface.withValues(alpha: 0.58),
              ),
            ),
          ),
          _iosDivider(context, indent: 14),
        ],
        _ColorRow(
          label: l10n.messageStyleSettingsPageBackgroundColor,
          color: resolved.background.withValues(alpha: 1),
          onTap: () => _pickColor(
            context,
            title: l10n.messageStyleSettingsPageBackgroundColor,
            initial: resolved.background.withValues(alpha: 1),
            onPicked: (color) {
              final argb = _opaqueArgb(color);
              updateOverrides(
                editingDark
                    ? overrides.copyWith(backgroundArgbDark: () => argb)
                    : overrides.copyWith(backgroundArgbLight: () => argb),
              );
            },
          ),
        ),
        _iosDivider(context, indent: 14),
        _SliderRow(
          label: l10n.messageStyleSettingsPageBackgroundOpacity,
          valueText: '${((_styleOpacity(style, overrides) * 100).round())}%',
          child: _ThemedSlider(
            value: _styleOpacity(style, overrides) * 100,
            min: 0,
            max: 100,
            stepSize: 1,
            onChanged: (v) {
              final opacity = (v / 100).clamp(0.0, 1.0);
              updateOverrides(
                style == ChatMessageBackgroundStyle.frosted
                    ? overrides.copyWith(frostedOpacity: () => opacity)
                    : overrides.copyWith(solidOpacity: () => opacity),
              );
            },
          ),
        ),
        _iosDivider(context, indent: 14),
        _ColorRow(
          label: l10n.messageStyleSettingsPageBorderColor,
          color: resolved.border.withValues(alpha: 1),
          onTap: () => _pickColor(
            context,
            title: l10n.messageStyleSettingsPageBorderColor,
            initial: resolved.border.withValues(alpha: 1),
            onPicked: (color) {
              final argb = _opaqueArgb(color);
              updateOverrides(
                editingDark
                    ? overrides.copyWith(borderArgbDark: () => argb)
                    : overrides.copyWith(borderArgbLight: () => argb),
              );
            },
          ),
        ),
        _iosDivider(context, indent: 14),
        _SliderRow(
          label: l10n.messageStyleSettingsPageBorderOpacity,
          valueText: '${((resolved.border.a * 100).round())}%',
          child: _ThemedSlider(
            value: resolved.border.a * 100,
            min: 0,
            max: 100,
            stepSize: 1,
            onChanged: (v) => updateOverrides(
              overrides.copyWith(
                borderOpacity: () => (v / 100).clamp(0.0, 1.0),
              ),
            ),
          ),
        ),
        _iosDivider(context, indent: 14),
        _SliderRow(
          label: l10n.messageStyleSettingsPageBorderWidth,
          valueText: resolved.borderWidth.toStringAsFixed(1),
          child: _ThemedSlider(
            value: resolved.borderWidth,
            min: 0,
            max: 3,
            stepSize: 0.1,
            onChanged: (v) =>
                updateOverrides(overrides.copyWith(borderWidth: () => v)),
          ),
        ),
        _iosDivider(context, indent: 14),
        _ColorRow(
          label: l10n.messageStyleSettingsPageTextColor,
          color: resolved.text.withValues(alpha: 1),
          onTap: () => _pickColor(
            context,
            title: l10n.messageStyleSettingsPageTextColor,
            initial: resolved.text.withValues(alpha: 1),
            onPicked: (color) {
              final argb = _opaqueArgb(color);
              updateOverrides(
                editingDark
                    ? overrides.copyWith(textArgbDark: () => argb)
                    : overrides.copyWith(textArgbLight: () => argb),
              );
            },
          ),
        ),
        _iosDivider(context, indent: 14),
        _SliderRow(
          label: l10n.messageStyleSettingsPageCornerRadius,
          valueText: resolved.radius.round().toString(),
          child: _ThemedSlider(
            value: resolved.radius,
            min: 0,
            max: 28,
            stepSize: 1,
            onChanged: (v) =>
                updateOverrides(overrides.copyWith(cornerRadius: () => v)),
          ),
        ),
      ],
    );

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        child: Column(
          children: [
            stylePicker,
            const SizedBox(height: 12),
            layoutCard,
            const SizedBox(height: 12),
            _SegmentedToggle(
              segments: [
                (label: l10n.messageStyleSettingsPageLight, icon: Lucide.Sun),
                (label: l10n.messageStyleSettingsPageDark, icon: Lucide.Moon),
              ],
              index: editingDark ? 1 : 0,
              onChanged: (index) => setState(() => _editingDark = index == 1),
            ),
            if (!isDefault) ...[
              const SizedBox(height: 12),
              _SegmentedToggle(
                segments: [
                  (
                    label: l10n.messageStyleSettingsPageRoleUser,
                    icon: customCards ? null : Lucide.User,
                  ),
                  (
                    label: l10n.messageStyleSettingsPageRoleAssistant,
                    icon: customCards ? null : Lucide.Bot,
                  ),
                  if (customCards)
                    (
                      label: l10n.messageStyleSettingsPageRoleThinkingTool,
                      icon: null,
                    ),
                ],
                index: editingTarget.index,
                onChanged: (index) => setState(
                  () => _editingTarget = ChatBubbleStyleTarget.values[index],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                child: Text(
                  l10n.messageStyleSettingsPageRoleAssistantHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.35,
                    color: cs.onSurface.withValues(alpha: 0.56),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            preview,
            const SizedBox(height: 12),
            geometry,
            if (isDefault)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
                child: Text(
                  l10n.messageStyleSettingsPageDefaultHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: cs.onSurface.withValues(alpha: 0.56),
                  ),
                ),
              )
            else ...[
              const SizedBox(height: 12),
              params,
            ],
          ],
        ),
      ),
    );
  }

  (ThemeData, ThemeData) _previewThemes(BuildContext context) {
    final current = Theme.of(context);
    final settings = context.read<SettingsProvider>();
    final custom = settings.selectedCustomTheme;
    final key =
        '${current.brightness.name}|${settings.themePaletteId}|${custom?.id}|${settings.usePureBackground}|${settings.useLayeredSurfaces}';
    if (_cachedLightTheme != null &&
        _cachedDarkTheme != null &&
        _previewThemeKey == key) {
      return (_cachedLightTheme!, _cachedDarkTheme!);
    }

    final palette =
        settings.themePaletteId == ThemePalettes.customPaletteId &&
            custom != null
        ? buildCustomThemePalette(custom)
        : ThemePalettes.byId(settings.themePaletteId);
    final light = current.brightness == Brightness.light
        ? current
        : buildLightThemeForScheme(
            palette.light,
            pureBackground: settings.usePureBackground,
            layeredSurfaces: settings.useLayeredSurfaces,
          );
    final dark = current.brightness == Brightness.dark
        ? current
        : buildDarkThemeForScheme(
            palette.dark,
            pureBackground: settings.usePureBackground,
            layeredSurfaces: settings.useLayeredSurfaces,
          );
    _cachedLightTheme = light;
    _cachedDarkTheme = dark;
    _previewThemeKey = key;
    return (light, dark);
  }

  Future<void> _pickColor(
    BuildContext context, {
    required String title,
    required Color initial,
    required ValueChanged<Color> onPicked,
  }) async {
    final result = await showAppColorPicker(
      context,
      title: title,
      initial: initial,
    );
    if (!mounted || result == null) return;
    onPicked(result);
  }
}

double _styleOpacity(
  ChatMessageBackgroundStyle style,
  ChatBubbleStyleOverrides overrides,
) {
  return switch (style) {
    ChatMessageBackgroundStyle.frosted => overrides.frostedOpacity ?? 0.66,
    ChatMessageBackgroundStyle.solid => overrides.solidOpacity ?? 1.0,
    ChatMessageBackgroundStyle.defaultStyle => overrides.solidOpacity ?? 1.0,
  };
}

int _opaqueArgb(Color color) => color.withValues(alpha: 1).toARGB32();

Future<bool> _confirmReset(BuildContext context) async {
  final l10n = AppLocalizations.of(context)!;
  final cs = Theme.of(context).colorScheme;
  final isDark = Theme.of(context).brightness == Brightness.dark;
  final ok = await showGeneralDialog<bool>(
    context: context,
    barrierDismissible: true,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: cs.scrim.withValues(alpha: 0.25),
    pageBuilder: (ctx, _, __) {
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => Navigator.of(ctx).maybePop(false),
        child: Material(
          type: MaterialType.transparency,
          child: Center(
            child: GestureDetector(
              onTap: () {},
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 360),
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    color: cs.surface,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                      side: BorderSide(
                        color: isDark
                            ? cs.onSurface.withValues(alpha: 0.08)
                            : cs.outlineVariant.withValues(alpha: 0.25),
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 16),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          l10n.messageStyleSettingsPageResetConfirm,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: AppFontWeights.medium,
                          ),
                        ),
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: IosTileButton(
                                icon: Lucide.X,
                                label: l10n.messageStyleSettingsPageCancel,
                                onTap: () => Navigator.of(ctx).maybePop(false),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: IosTileButton(
                                icon: Lucide.RotateCcw,
                                label: l10n.messageStyleSettingsPageReset,
                                backgroundColor: cs.primary,
                                foregroundColor: cs.primary,
                                onTap: () => Navigator.of(ctx).maybePop(true),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    },
  );
  return ok ?? false;
}

class _StyleRow extends StatelessWidget {
  const _StyleRow({
    required this.style,
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
  });

  final ChatMessageBackgroundStyle style;
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IosCardPress(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      padding: EdgeInsets.zero,
      baseColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(
          children: [
            _StyleSwatch(style: style),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 15,
                      color: cs.onSurface.withValues(alpha: 0.9),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      color: cs.onSurface.withValues(alpha: 0.52),
                    ),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Lucide.Check, size: 18, color: cs.primary)
            else
              const SizedBox(width: 18, height: 18),
          ],
        ),
      ),
    );
  }
}

class _AvatarCaptionField extends StatefulWidget {
  const _AvatarCaptionField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String value;
  final ValueChanged<String> onChanged;

  @override
  State<_AvatarCaptionField> createState() => _AvatarCaptionFieldState();
}

class _AvatarCaptionFieldState extends State<_AvatarCaptionField> {
  late final _controller = TextEditingController(text: widget.value);

  @override
  void didUpdateWidget(covariant _AvatarCaptionField oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.value != oldWidget.value && widget.value != _controller.text) {
      _controller.text = widget.value;
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IosFormTextField(
    label: widget.label,
    controller: _controller,
    inlineLabel: true,
    fieldWidth: 100,
    inputFormatters: [
      LengthLimitingTextInputFormatter(SettingsProvider.avatarCaptionLimit),
    ],
    onChanged: widget.onChanged,
  );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({
    required this.label,
    this.subtitle = '',
    required this.value,
    required this.onChanged,
  });

  final String label;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    color: cs.onSurface.withValues(alpha: 0.9),
                  ),
                ),
                if (subtitle.isNotEmpty) const SizedBox(height: 2),
                if (subtitle.isNotEmpty)
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      height: 1.25,
                      color: cs.onSurface.withValues(alpha: 0.52),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IosSwitch(value: value, onChanged: onChanged, semanticLabel: label),
        ],
      ),
    );
  }
}

class _StyleSwatch extends StatelessWidget {
  const _StyleSwatch({required this.style});

  final ChatMessageBackgroundStyle style;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final Color fill;
    final Color border;
    switch (style) {
      case ChatMessageBackgroundStyle.defaultStyle:
        fill = cs.primary.withValues(alpha: isDark ? 0.22 : 0.14);
        border = cs.primary.withValues(alpha: 0.18);
      case ChatMessageBackgroundStyle.frosted:
        fill = cs.surfaceContainerHigh.withValues(alpha: 0.62);
        border = cs.outlineVariant.withValues(alpha: 0.42);
      case ChatMessageBackgroundStyle.solid:
        fill = cs.surfaceContainerHigh;
        border = cs.outlineVariant.withValues(alpha: 0.55);
    }
    return Container(
      width: 28,
      height: 28,
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: border, width: 0.8),
      ),
    );
  }
}

class _SegmentedToggle extends StatelessWidget {
  const _SegmentedToggle({
    required this.segments,
    required this.index,
    required this.onChanged,
  });

  final List<({String label, IconData? icon})> segments;
  final int index;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.appColors.surfaceCard,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.appColors.hairline, width: 0.6),
      ),
      child: SizedBox(
        height: 40,
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: Stack(
            children: [
              AnimatedAlign(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                alignment: AlignmentDirectional(
                  2 * index / (segments.length - 1) - 1,
                  0,
                ),
                child: FractionallySizedBox(
                  widthFactor: 1 / segments.length,
                  heightFactor: 1,
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: context.appColors.surfaceCard,
                      borderRadius: BorderRadius.circular(8),
                      boxShadow: isDark
                          ? const []
                          : [
                              BoxShadow(
                                color: cs.shadow.withValues(alpha: 0.08),
                                blurRadius: 6,
                                offset: const Offset(0, 1),
                              ),
                            ],
                    ),
                    child: const SizedBox.expand(),
                  ),
                ),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < segments.length; i++)
                    Expanded(
                      child: _SegmentedToggleHit(
                        label: segments[i].label,
                        icon: segments[i].icon,
                        selected: i == index,
                        onTap: () {
                          if (i == index) return;
                          Haptics.soft();
                          onChanged(i);
                        },
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SegmentedToggleHit extends StatelessWidget {
  const _SegmentedToggleHit({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData? icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon case final icon?) ...[
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: Icon(
                  icon,
                  size: 16,
                  color: selected
                      ? cs.primary
                      : cs.onSurface.withValues(alpha: 0.52),
                ),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  height: 1.1,
                  fontWeight: selected
                      ? AppFontWeights.semibold
                      : AppFontWeights.regular,
                  color: selected
                      ? cs.onSurface
                      : cs.onSurface.withValues(alpha: 0.55),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ColorRow extends StatelessWidget {
  const _ColorRow({
    required this.label,
    required this.color,
    required this.onTap,
  });

  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return IosCardPress(
      onTap: onTap,
      borderRadius: BorderRadius.zero,
      padding: EdgeInsets.zero,
      baseColor: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 11, 12, 11),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  color: cs.onSurface.withValues(alpha: 0.9),
                ),
              ),
            ),
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                  width: 0.6,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({
    required this.label,
    required this.valueText,
    required this.child,
  });

  final String label;
  final String valueText;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontSize: 15,
                    color: cs.onSurface.withValues(alpha: 0.9),
                  ),
                ),
              ),
              Text(
                valueText,
                style: TextStyle(
                  fontSize: 13,
                  color: cs.onSurface.withValues(alpha: 0.68),
                ),
              ),
            ],
          ),
          child,
        ],
      ),
    );
  }
}

class _ThemedSlider extends StatelessWidget {
  const _ThemedSlider({
    required this.value,
    required this.min,
    required this.max,
    required this.stepSize,
    required this.onChanged,
  });

  final double value;
  final double min;
  final double max;
  final double stepSize;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    return SfSliderTheme(
      data: SfSliderThemeData(
        activeTrackHeight: 8,
        inactiveTrackHeight: 8,
        overlayRadius: 14,
        activeTrackColor: cs.primary,
        inactiveTrackColor: cs.onSurface.withValues(
          alpha: isDark ? 0.25 : 0.20,
        ),
        tooltipBackgroundColor: cs.primary,
        tooltipTextStyle: TextStyle(
          color: cs.onPrimary,
          fontWeight: AppFontWeights.semibold,
        ),
        activeTickColor: cs.onSurface.withValues(alpha: isDark ? 0.45 : 0.35),
        inactiveTickColor: cs.onSurface.withValues(alpha: isDark ? 0.30 : 0.25),
        activeMinorTickColor: cs.onSurface.withValues(
          alpha: isDark ? 0.34 : 0.28,
        ),
        inactiveMinorTickColor: cs.onSurface.withValues(
          alpha: isDark ? 0.24 : 0.20,
        ),
      ),
      child: SfSlider(
        value: value.clamp(min, max),
        min: min,
        max: max,
        stepSize: stepSize,
        enableTooltip: true,
        shouldAlwaysShowTooltip: false,
        tooltipShape: const SfPaddleTooltipShape(),
        thumbIcon: Container(
          width: 20,
          height: 20,
          decoration: BoxDecoration(
            color: cs.primary,
            shape: BoxShape.circle,
            boxShadow: isDark
                ? []
                : [
                    BoxShadow(
                      color: cs.shadow.withValues(alpha: 0.08),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
          ),
        ),
        onChanged: (v) => onChanged((v as double).clamp(min, max)),
      ),
    );
  }
}

class _PreviewPanel extends StatelessWidget {
  const _PreviewPanel({
    required this.theme,
    required this.editingDark,
    required this.editingTarget,
    required this.style,
    required this.userOverrides,
    required this.assistantOverrides,
    required this.thinkingToolOverrides,
  });

  final ThemeData theme;
  final bool editingDark;
  final ChatBubbleStyleTarget editingTarget;
  final ChatMessageBackgroundStyle style;
  final ChatBubbleStyleOverrides userOverrides;
  final ChatBubbleStyleOverrides assistantOverrides;
  final ChatBubbleStyleOverrides? thinkingToolOverrides;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      color: Colors.transparent,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: cs.outlineVariant.withValues(alpha: isDark ? 0.12 : 0.10),
          width: 0.6,
        ),
      ),
      child: SizedBox(
        height:
            202 +
            context.select<SettingsProvider, double>(
              (s) =>
                  s.bubbleVerticalPadding * 4 +
                  s.bubbleGap * 2 +
                  (s.chatAvatarBesideMessage ? 0 : s.chatAvatarSize * 2 + 12),
            ),
        child: Theme(
          key: ValueKey<bool>(editingDark),
          data: theme,
          child: _PreviewScene(
            style: style,
            userOverrides: userOverrides,
            assistantOverrides: assistantOverrides,
            thinkingToolOverrides: thinkingToolOverrides,
            editingTarget: editingTarget,
          ),
        ),
      ),
    );
  }
}

class _PreviewScene extends StatelessWidget {
  const _PreviewScene({
    required this.style,
    required this.userOverrides,
    required this.assistantOverrides,
    required this.thinkingToolOverrides,
    required this.editingTarget,
  });

  final ChatMessageBackgroundStyle style;
  final ChatBubbleStyleOverrides userOverrides;
  final ChatBubbleStyleOverrides assistantOverrides;
  final ChatBubbleStyleOverrides? thinkingToolOverrides;
  final ChatBubbleStyleTarget editingTarget;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context)!;
    final brightness = Theme.of(context).brightness;
    final userResolved = resolveBubbleStyle(
      cs,
      brightness,
      style,
      userOverrides,
    );
    final assistantResolved = resolveBubbleStyle(
      cs,
      brightness,
      style,
      assistantOverrides,
    );
    final cardOverrides = thinkingToolOverrides;
    final cardResolved = cardOverrides == null
        ? assistantResolved
        : resolveBubbleStyle(cs, brightness, style, cardOverrides);
    final cardStrong = _previewStrong(context, cardResolved);
    final dimInactive = style != ChatMessageBackgroundStyle.defaultStyle;
    Widget maybeDim({required bool active, required Widget child}) {
      if (!dimInactive || active) return child;
      return Opacity(opacity: 0.45, child: child);
    }

    final settings = context.watch<SettingsProvider>();
    final gap = settings.bubbleGap;
    Widget sample(bool user) {
      final size = settings.chatAvatarSize;
      final avatarImage = Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(
            settings.squareChatAvatars ? settings.chatAvatarRadius : size / 2,
          ),
        ),
        child: Icon(
          user ? Lucide.User : Lucide.Bot,
          size: size * .5,
          color: cs.primary,
        ),
      );
      final target = user
          ? ChatBubbleStyleTarget.user
          : ChatBubbleStyleTarget.assistant;
      final bare =
          !user &&
          !settings.assistantBodyBubbleVisible &&
          style != ChatMessageBackgroundStyle.defaultStyle;
      const fontSize = 14.0;
      const lineHeight = 1.4;
      final bubble = maybeDim(
        active: editingTarget == target,
        child: buildSharedChatSurface(
          context,
          target: target,
          defaultColor: user
              ? cs.primary.withValues(
                  alpha: brightness == Brightness.dark ? .15 : .08,
                )
              : cs.surfaceContainerHigh,
          bare: bare,
          tailPosition: settings.bubbleTailsVisible
              ? (user
                    ? settings.userBubbleTailPosition
                    : settings.assistantBubbleTailPosition)
              : null,
          borderRadius: BorderRadius.circular(12),
          padding: EdgeInsets.symmetric(
            horizontal: settings.bubbleHorizontalPadding,
            vertical: settings.bubbleVerticalPadding,
          ),
          child: Text(
            user
                ? l10n.messageStyleSettingsPagePreviewUser
                : l10n.messageStyleSettingsPagePreviewAssistant,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: fontSize,
              height: lineHeight,
              color: style == ChatMessageBackgroundStyle.defaultStyle
                  ? cs.onSurface
                  : (user ? userResolved : assistantResolved).text,
            ),
          ),
        ),
      );
      if (!settings.showUserAvatar) {
        return Align(
          alignment: user ? Alignment.centerRight : Alignment.centerLeft,
          child: bubble,
        );
      }
      final avatar = defaultTargetPlatform == TargetPlatform.iOS
          ? AvatarCaption(
              avatar: avatarImage,
              user: user,
              enabled: settings.avatarCaptionsEnabled,
              maxCaptionWidth: size,
              caption: user
                  ? settings.userAvatarCaption
                  : settings.assistantAvatarCaption,
            )
          : avatarImage;
      if (settings.chatAvatarBesideMessage) {
        final anchoredAvatar = ChatBubbleAnchor(
          offset:
              size / 2 + (avatar is AvatarCaption ? avatar.avatarTopInset : 0),
          child: avatar,
        );
        return Padding(
          padding: user
              ? EdgeInsets.only(left: size + 6)
              : EdgeInsets.only(
                  right: settings.assistantBubbleLayoutEnabled ? size + 6 : 0,
                ),
          child: Row(
            mainAxisAlignment: user
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              if (!user) ...[anchoredAvatar, const SizedBox(width: 6)],
              Flexible(
                child: ChatBubbleAnchor(
                  offset:
                      (bare ? 0 : settings.bubbleVerticalPadding) +
                      MediaQuery.textScalerOf(context).scale(fontSize) *
                          lineHeight /
                          2,
                  child: bubble,
                ),
              ),
              if (user) ...[const SizedBox(width: 6), anchoredAvatar],
            ],
          ),
        );
      }
      return Column(
        crossAxisAlignment: user
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [avatar, const SizedBox(height: 6), bubble],
      );
    }

    return ChatFrostedBackdrop(
      backdrop: Stack(
        fit: StackFit.expand,
        children: [
          ColoredBox(color: cs.surface),
          const MobileBackgroundLayer(),
        ],
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                sample(true),
                if (defaultTargetPlatform != TargetPlatform.iOS ||
                    editingTarget ==
                        ChatBubbleStyleTarget.thinkingToolCard) ...[
                  SizedBox(height: gap),
                  maybeDim(
                    active:
                        editingTarget ==
                        (cardOverrides == null
                            ? ChatBubbleStyleTarget.assistant
                            : ChatBubbleStyleTarget.thinkingToolCard),
                    child: _PreviewSurface(
                      style: style,
                      resolved: cardResolved,
                      defaultColor: cs.primaryContainer.withValues(
                        alpha: brightness == Brightness.dark ? 0.25 : 0.30,
                      ),
                      padding: const EdgeInsets.fromLTRB(12, 9, 12, 9),
                      child: Row(
                        children: [
                          ReasoningIcons.thinkingCardIcon(
                            size: 16,
                            color: cardStrong,
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              l10n.messageStyleSettingsPagePreviewThinking,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: AppFontWeights.emphasis,
                                color: cardStrong,
                              ),
                            ),
                          ),
                          Icon(
                            Lucide.ChevronRight,
                            size: 16,
                            color: cardStrong,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
                SizedBox(height: gap),
                sample(false),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

Color _previewStrong(BuildContext context, ResolvedBubbleStyle resolved) {
  final theme = Theme.of(context);
  final cs = theme.colorScheme;
  final style = context.read<SettingsProvider>().chatMessageBackgroundStyle;
  if (style == ChatMessageBackgroundStyle.defaultStyle) {
    return cs.secondary;
  }
  final isDark = theme.brightness == Brightness.dark;
  return resolved.text.withValues(alpha: isDark ? 0.88 : 0.78);
}

class _PreviewSurface extends StatelessWidget {
  const _PreviewSurface({
    required this.style,
    required this.resolved,
    required this.padding,
    required this.child,
    this.defaultColor,
  });

  final ChatMessageBackgroundStyle style;
  final ResolvedBubbleStyle resolved;
  final EdgeInsetsGeometry padding;
  final Widget child;
  final Color? defaultColor;

  @override
  Widget build(BuildContext context) {
    final padded = Padding(padding: padding, child: child);
    switch (style) {
      case ChatMessageBackgroundStyle.frosted:
        return FrostedSurface(
          style: resolved,
          borderRadius: BorderRadius.circular(resolved.radius),
          child: padded,
        );
      case ChatMessageBackgroundStyle.solid:
        final radius = BorderRadius.circular(resolved.radius);
        return DecoratedBox(
          decoration: BoxDecoration(
            color: resolved.background,
            borderRadius: radius,
            border: Border.all(
              color: resolved.border,
              width: resolved.borderWidth,
            ),
          ),
          child: padded,
        );
      case ChatMessageBackgroundStyle.defaultStyle:
        if (defaultColor == null) return padded;
        return DecoratedBox(
          decoration: BoxDecoration(
            color: defaultColor,
            borderRadius: BorderRadius.circular(16),
          ),
          child: padded,
        );
    }
  }
}

Widget _iosDivider(BuildContext context, {double indent = 14}) {
  final cs = Theme.of(context).colorScheme;
  return Divider(
    height: 6,
    thickness: 0.6,
    indent: indent,
    endIndent: 12,
    color: cs.outlineVariant.withValues(alpha: 0.18),
  );
}
