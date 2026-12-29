import 'dart:async';

import 'package:Kelivo/core/models/chat_input_data.dart';
import 'package:Kelivo/core/providers/assistant_provider.dart';
import 'package:Kelivo/core/providers/settings_provider.dart';
import 'package:Kelivo/features/home/widgets/chat_input_bar.dart';
import 'package:Kelivo/icons/lucide_adapter.dart';
import 'package:Kelivo/l10n/app_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import '../../../support/business_test_harness.dart';

void main() {
  testWidgets('iOS drafts stay in their conversation and send in order', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final conversation = ValueNotifier('a');
    final draft = TextEditingController();
    final inputKey = GlobalKey();
    final submitted = <String>[];
    final settings = SettingsProvider(createBusinessTestPreferences());
    await settings.loaded;
    await settings.setEnterToSendOnMobile(true);
    addTearDown(settings.dispose);
    addTearDown(conversation.dispose);
    addTearDown(draft.dispose);

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider(
            create: (_) =>
                AssistantProvider(preferences: createBusinessTestPreferences()),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: conversation,
              builder: (context, owner, _) => ChatInputBar(
                key: inputKey,
                conversationId: owner,
                controller: draft,
                allowStagedBubbles: true,
                onSend: (input) async {
                  submitted.add(input.text);
                  return submitted.length == 1
                      ? ChatInputSubmissionResult.rejected
                      : ChatInputSubmissionResult.sent;
                },
              ),
            ),
          ),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('chat-stage-mode')), findsNothing);
    for (final text in ['First bubble', 'Second bubble']) {
      await tester.enterText(find.byType(EditableText), text);
      await tester.pumpAndSettle();
      final sendToDraft = find.byTooltip('Add draft bubble');
      expect(
        find.descendant(of: sendToDraft, matching: find.byIcon(Lucide.ArrowUp)),
        findsOneWidget,
      );
      await tester.tap(sendToDraft);
      await tester.pumpAndSettle();
      expect(find.text(text), findsOneWidget);
      expect(draft.text, isEmpty);
    }
    expect(submitted, isEmpty);
    conversation.value = 'b';
    await tester.pumpAndSettle();
    expect(find.text('First bubble'), findsNothing);
    conversation.value = 'a';
    await tester.pumpAndSettle();
    expect(find.text('First bubble'), findsOneWidget);
    final send = find.byKey(const ValueKey('chat-send-staged-bubbles'));
    expect(
      find.descendant(of: send, matching: find.text('all into your heart')),
      findsOneWidget,
    );
    final editor = find.byType(EditableText);
    await tester.showKeyboard(editor);
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(find.text('Second bubble'), findsOneWidget);
    await tester.enterText(editor, 'Third bubble');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tester.enterText(editor, 'Single bubble');
    await tester.testTextInput.receiveAction(TextInputAction.send);
    await tester.pumpAndSettle();
    expect(submitted, [
      'First bubble\n\nSecond bubble',
      'First bubble\n\nSecond bubble\n\nThird bubble',
      'Single bubble',
    ]);
    expect(send, findsNothing);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox.shrink());
  }, variant: TargetPlatformVariant.only(TargetPlatform.iOS));

  testWidgets(
    'switching conversations unlocks send while a submit is in flight',
    (tester) async {
      final submitted = <String>[];
      final firstSend = Completer<ChatInputSubmissionResult>();
      final inputKey = GlobalKey();
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      Future<ChatInputSubmissionResult> onSend(ChatInputData input) {
        submitted.add(input.text);
        if (submitted.length == 1) return firstSend.future;
        return Future.value(ChatInputSubmissionResult.sent);
      }

      Future<void> pumpBar(String conversationId) {
        return tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) =>
                    SettingsProvider(createBusinessTestPreferences()),
              ),
              ChangeNotifierProvider(
                create: (_) => AssistantProvider(
                  preferences: createBusinessTestPreferences(),
                ),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ChatInputBar(
                  key: inputKey,
                  conversationId: conversationId,
                  controller: controller,
                  focusNode: focusNode,
                  onSend: onSend,
                ),
              ),
            ),
          ),
        );
      }

      controller.text = 'from a';
      await pumpBar('conv-a');
      await tester.tap(find.byIcon(Lucide.ArrowUp));
      await tester.pump();
      expect(submitted, ['from a']);
      expect(controller.text, isEmpty);

      controller.text = 'from b';
      await pumpBar('conv-b');
      await tester.tap(find.byIcon(Lucide.ArrowUp));
      await tester.pump();
      expect(submitted, ['from a', 'from b']);
      expect(controller.text, isEmpty);

      firstSend.complete(ChatInputSubmissionResult.sent);
      await tester.pump();
      expect(controller.text, isEmpty);
    },
  );

  testWidgets(
    'a late rejected send does not restore the previous conversation draft',
    (tester) async {
      final firstSend = Completer<ChatInputSubmissionResult>();
      final inputKey = GlobalKey();
      final controller = TextEditingController();
      final focusNode = FocusNode();
      addTearDown(controller.dispose);
      addTearDown(focusNode.dispose);

      Future<void> pumpBar(String conversationId) {
        return tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(
                create: (_) =>
                    SettingsProvider(createBusinessTestPreferences()),
              ),
              ChangeNotifierProvider(
                create: (_) => AssistantProvider(
                  preferences: createBusinessTestPreferences(),
                ),
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ChatInputBar(
                  key: inputKey,
                  conversationId: conversationId,
                  controller: controller,
                  focusNode: focusNode,
                  onSend: (_) => firstSend.future,
                ),
              ),
            ),
          ),
        );
      }

      controller.text = 'from a';
      await pumpBar('conv-a');
      await tester.tap(find.byIcon(Lucide.ArrowUp));
      await tester.pump();
      expect(controller.text, isEmpty);

      controller.text = 'from b';
      await pumpBar('conv-b');
      firstSend.complete(ChatInputSubmissionResult.rejected);
      await tester.pump();
      expect(controller.text, 'from b');
    },
  );
}
