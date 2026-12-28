import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:Kelivo/core/models/chat_message.dart';
import 'package:Kelivo/core/providers/settings_provider.dart';
import 'package:Kelivo/core/providers/user_provider.dart';
import 'package:Kelivo/features/chat/widgets/bubble_outline.dart';
import 'package:Kelivo/features/chat/widgets/chat_message_widget.dart';
import 'package:Kelivo/l10n/app_localizations.dart';
import '../../../support/business_test_harness.dart';

void main() {
  testWidgets('each split user bubble gets a tail and only the last has time', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final preferences = createBusinessTestPreferences();
    final settings = SettingsProvider(preferences);
    await settings.loaded;
    addTearDown(settings.dispose);
    await settings.setUserBubbleSplitParagraphs(true);
    await settings.setBubbleTailsVisible(true);
    await settings.setShowModelTimestamp(true);
    final message = ChatMessage(
      id: 'split-user',
      role: 'user',
      conversationId: 'chat',
      content: 'First paragraph\n\nSecond paragraph',
      timestamp: DateTime(2026, 12, 28, 13, 45),
    );
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider.value(value: settings),
          ChangeNotifierProvider(
            create: (_) => UserProvider(preferences: preferences),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: ChatMessageWidget(
                compactIosChat: true,
                message: message,
                showUserAvatar: false,
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    for (var i = 0; i < 2; i++) {
      final bubble = find.byKey(ValueKey('user-bubble:split-user:$i'));
      expect(bubble, findsOneWidget);
      final outline = find.descendant(
        of: bubble,
        matching: find.byWidgetPredicate(
          (widget) =>
              widget is DecoratedBox &&
              widget.decoration is ShapeDecoration &&
              (widget.decoration as ShapeDecoration).shape is BubbleOutline,
        ),
      );
      expect(outline, findsOneWidget);
    }
    expect(find.byKey(const ValueKey('bubble-time')), findsOneWidget);
    expect(find.text('13:45'), findsOneWidget);
    expect(
      tester.getCenter(find.byKey(const ValueKey('bubble-time'))).dy,
      greaterThan(
        tester
            .getBottomLeft(
              find.byKey(const ValueKey('user-bubble:split-user:0')),
            )
            .dy,
      ),
    );
    expect(tester.takeException(), isNull);
  });
}
