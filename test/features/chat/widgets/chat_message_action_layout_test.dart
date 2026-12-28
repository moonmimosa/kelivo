import '../../../support/business_test_harness.dart';

import 'package:Kelivo/core/models/chat_message.dart';
import 'package:Kelivo/features/home/services/local_tools_service.dart';
import 'package:Kelivo/core/providers/settings_provider.dart';
import 'package:Kelivo/core/providers/tts_provider.dart';
import 'package:Kelivo/features/chat/widgets/chat_message_widget.dart';
import 'package:Kelivo/features/chat/widgets/timeline_visibility.dart';
import 'package:Kelivo/features/chat/widgets/token_detail_popup.dart';
import 'package:Kelivo/features/chat/widgets/token_display_widget.dart';
import 'package:Kelivo/features/home/services/ask_user_interaction_service.dart';
import 'package:Kelivo/features/home/services/tool_approval_service.dart';
import 'package:Kelivo/icons/lucide_adapter.dart';
import 'package:Kelivo/l10n/app_localizations.dart';
import 'package:Kelivo/shared/widgets/ios_tactile.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets(
    'iOS voice and reasoning stay in the conversation without an action row',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      var copies = 0;
      final settings = SettingsProvider(createBusinessTestPreferences());
      await settings.loaded;
      await settings.setEnableAssistantMarkdown(false);
      await settings.setChatAvatarBesideMessage(true);
      await settings.setShowModelTimestamp(true);
      addTearDown(settings.dispose);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider.value(value: settings),
            ChangeNotifierProvider(create: (_) => ToolApprovalService()),
            ChangeNotifierProvider(create: (_) => AskUserInteractionService()),
          ],
          child: MaterialApp(
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(
                child: ChatMessageWidget(
                  compactIosChat: true,
                  message: ChatMessage(
                    id: 'ios-reply',
                    role: 'assistant',
                    conversationId: 'chat',
                    content: 'Long press this reply',
                    totalTokens: 514,
                  ),
                  showModelIcon: true,
                  showThinkingCards: true,
                  showToolCards: false,
                  reasoningText: 'Reasoning available from the paw prints',
                  showTokenStats: true,
                  onCopy: () => copies++,
                  toolParts: [
                    ToolUIPart(
                      id: 'voice',
                      toolName: LocalToolNames.textToSpeech,
                      arguments: {'text': 'A voice message'},
                      content: 'success',
                      loading: false,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text('Reasoning available from the paw prints'),
        findsNothing,
      );
      final voice = find.byKey(const ValueKey('assistant-voice-playback'));
      expect(voice, findsOneWidget);
      expect(find.byKey(const ValueKey('bubble-time')), findsOneWidget);
      expect(find.byType(TokenDisplayWidget), findsNothing);
      final paws = find.byKey(const ValueKey('assistant-thinking-paws'));
      final avatar = find.byKey(
        const ValueKey('assistant-avatar-beside-bubble'),
      );
      expect(
        tester.getCenter(avatar).dy,
        closeTo(tester.getCenter(paws).dy, 1),
      );
      await tester.tap(paws);
      await tester.pumpAndSettle();
      expect(
        find.text('Reasoning available from the paw prints'),
        findsOneWidget,
      );
      Navigator.of(
        tester.element(find.text('Reasoning available from the paw prints')),
      ).pop();
      await tester.pumpAndSettle();
      await tester.longPress(voice);
      await tester.pumpAndSettle();
      final labels = AppLocalizations.of(tester.element(voice))!;
      await tester.tap(find.text(labels.chatMessageWidgetVoiceShowText));
      await tester.pumpAndSettle();
      expect(find.text('A voice message'), findsOneWidget);
      await tester.longPress(find.text('Long press this reply'));
      await tester.pumpAndSettle();
      expect(
        find.byKey(const ValueKey('assistant-actions-popup')),
        findsOneWidget,
      );
      expect(find.byType(TokenDisplayWidget), findsOneWidget);
      expect(find.byTooltip(labels.messageMoreSheetSelectCopy), findsNothing);
      await tester.tap(find.byIcon(Lucide.Copy));
      await tester.pumpAndSettle();
      expect(copies, 1);
      expect(find.byType(TokenDisplayWidget), findsNothing);
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

  for (final layout in [
    (width: 343.0, selectionGutter: 0.0, textScale: 1.0, tokens: 2705),
    (width: 390.0, selectionGutter: 44.0, textScale: 1.0, tokens: 2705),
    (width: 320.0, selectionGutter: 44.0, textScale: 2.0, tokens: 987654321),
    (width: 260.0, selectionGutter: 44.0, textScale: 1.0, tokens: null),
    (width: 1024.0, selectionGutter: 44.0, textScale: 2.0, tokens: 987654321),
  ]) {
    testWidgets(
      'message actions fit $layout and remain interactive',
      (tester) async {
        tester.view.physicalSize = const Size(1100, 1000);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        var copies = 0;
        var moreActions = 0;
        var previousVersions = 0;
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) =>
                    SettingsProvider(createBusinessTestPreferences()),
              ),
              ChangeNotifierProvider(
                create: (_) =>
                    TtsProvider(preferences: createBusinessTestPreferences()),
              ),
              ChangeNotifierProvider(create: (_) => ToolApprovalService()),
              ChangeNotifierProvider(
                create: (_) => AskUserInteractionService(),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(
                  context,
                ).copyWith(textScaler: TextScaler.linear(layout.textScale)),
                child: child!,
              ),
              home: Scaffold(
                body: Align(
                  alignment: Alignment.topLeft,
                  child: SizedBox(
                    width: layout.width,
                    child: SingleChildScrollView(
                      child: Padding(
                        padding: EdgeInsets.only(left: layout.selectionGutter),
                        child: ChatMessageWidget(
                          message: ChatMessage(
                            id: 'long-response',
                            role: 'assistant',
                            conversationId: 'chat',
                            content:
                                'A response with multiple versions and token statistics.',
                            totalTokens: layout.tokens,
                            promptTokens: 2000,
                            completionTokens: 705,
                            cachedTokens: 1800,
                            durationMs: 7800,
                          ),
                          showModelIcon: false,
                          versionIndex: 1,
                          versionCount: 2,
                          onCopy: () => copies++,
                          onMore: () => moreActions++,
                          onPrevVersion: () => previousVersions++,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        final footer = find.byKey(const ValueKey('assistant-actions'));
        final context = tester.element(footer);
        final settings = context.read<SettingsProvider>();
        final pointerKind = Theme.of(context).platform == TargetPlatform.macOS
            ? PointerDeviceKind.mouse
            : PointerDeviceKind.touch;
        if (layout.width == 343) {
          for (final item in [
            TokenFooterItem.inputOutput,
            TokenFooterItem.cache,
            TokenFooterItem.speed,
          ]) {
            await settings.toggleTokenFooterItem(item);
          }
        }
        await tester.ensureVisible(footer);
        await tester.pumpAndSettle();
        final bounds = const EdgeInsets.symmetric(
          horizontal: assistantMessageHorizontalPadding,
        ).deflateRect(tester.getRect(footer));
        Future<void> openDetailsAt(Offset point) async {
          await tester.tapAt(point, kind: pointerKind);
          await tester.pumpAndSettle();
          expect(find.byType(TokenDetailPopup), findsOneWidget);
          await tester.tapAt(const Offset(1090, 990), kind: pointerKind);
          await tester.pumpAndSettle();
          expect(find.byType(TokenDetailPopup), findsNothing);
        }

        final buttons = find.descendant(
          of: footer,
          matching: find.byType(IosIconButton),
        );
        for (final button in buttons.evaluate()) {
          final rect = tester.getRect(find.byWidget(button.widget));
          expect(rect.left, greaterThanOrEqualTo(bounds.left));
          expect(rect.right, lessThanOrEqualTo(bounds.right));
        }
        if (layout.tokens != null) {
          final stats = tester.getRect(find.byType(TokenDisplayWidget));
          // The text stays flush with the message while the hit area extends
          // into the gutter.
          expect(stats.left + 6, greaterThanOrEqualTo(bounds.left));
          expect(stats.right - 6, closeTo(bounds.right, 0.1));
          await openDetailsAt(stats.centerRight - const Offset(1, 0));
          if (layout.width == 1024) {
            // Wide layouts retain the compact row and right-aligned statistics.
            expect(
              stats.center.dy,
              closeTo(tester.getCenter(find.byIcon(Lucide.Copy)).dy, 0.1),
            );
          }
        }
        if (layout.tokens != null) {
          await settings.setTokenFooterPlacement(TokenFooterPlacement.below);
          await tester.pumpAndSettle();
          final stats = tester.getRect(find.byType(TokenDisplayWidget));
          expect(stats.left + 6, closeTo(bounds.left, .1));
          await openDetailsAt(stats.centerLeft + const Offset(1, 0));
          expect(
            stats.top,
            greaterThanOrEqualTo(
              tester.getRect(find.byIcon(Lucide.ChevronRight)).bottom,
            ),
          );
        }
        expect(find.text('2/2'), findsOneWidget);
        await tester.tap(find.byIcon(Lucide.Copy));
        await tester.tap(find.byIcon(Lucide.Ellipsis));
        await tester.tap(find.byIcon(Lucide.ChevronLeft));
        expect(copies, 1);
        expect(moreActions, 1);
        expect(previousVersions, 1);
        expect(tester.takeException(), isNull);
      },
      variant: TargetPlatformVariant({
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }),
    );
  }
}
