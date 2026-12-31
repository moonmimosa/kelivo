import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:Kelivo/core/models/chat_message.dart';
import 'package:Kelivo/core/providers/settings_provider.dart';
import 'package:Kelivo/core/providers/user_provider.dart';
import 'package:Kelivo/features/chat/widgets/avatar_caption.dart';
import 'package:Kelivo/features/chat/widgets/bubble_details.dart';
import 'package:Kelivo/features/chat/widgets/bubble_outline.dart';
import 'package:Kelivo/features/chat/widgets/chat_message_widget.dart';
import 'package:Kelivo/l10n/app_localizations.dart';
import '../../../support/business_test_harness.dart';

void main() {
  testWidgets(
    'iOS side avatars align with the first line and preserve bubble width',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final preferences = createBusinessTestPreferences();
      final settings = SettingsProvider(preferences);
      await settings.loaded;
      addTearDown(settings.dispose);
      await settings.setChatMessageBackgroundStyle(
        ChatMessageBackgroundStyle.solid,
      );
      await settings.setShowAssistantBodyBubble(true);
      await settings.setAssistantBubbleSplitParagraphs(true);
      await settings.setShowModelTimestamp(false);
      await settings.setEnableAssistantMarkdown(false);
      await settings.setEnableUserMarkdown(false);
      final paragraph =
          'A long message that wraps across the whole bubble. ' * 3;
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
                child: Column(
                  children: [
                    for (final role in ['user', 'assistant'])
                      ChatMessageWidget(
                        compactIosChat: true,
                        message: ChatMessage(
                          id: role,
                          role: role,
                          conversationId: 'chat',
                          content: role == 'assistant'
                              ? '$paragraph\n\n$paragraph'
                              : paragraph,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final user = find.byKey(const ValueKey('user-bubble:user:0'));
      final assistant = find.byWidgetPredicate(
        (widget) =>
            widget is BubbleDetails && widget.message.role == 'assistant',
      );
      final userAbove = tester.getRect(user);
      final assistantAbove = tester.getRect(assistant.first);
      expect(find.byKey(const ValueKey('user-avatar-caption')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('assistant-avatar-caption')),
        findsOneWidget,
      );

      await settings.setChatAvatarBesideMessage(true);
      await tester.pumpAndSettle();
      expect(assistant, findsNWidgets(2));
      for (final bubble in [user, assistant.first, assistant.last]) {
        final rect = tester.getRect(bubble);
        expect(rect.left, greaterThanOrEqualTo(74));
        expect(rect.right, lessThanOrEqualTo(316));
      }
      final bubbles = [user, assistant.first, assistant.last];
      for (final (caption, bubble) in [
        (find.widgetWithText(AvatarCaption, '♡').first, user),
        (find.widgetWithText(AvatarCaption, '♡').last, assistant.first),
      ]) {
        final avatar = tester.widget<AvatarCaption>(caption).avatar;
        final avatarRect = tester.getRect(find.byWidget(avatar));
        final badge = find.descendant(
          of: caption,
          matching: find.byWidgetPredicate(
            (widget) => widget is CustomPaint && widget.painter != null,
          ),
        );
        final badgeRect = tester.getRect(badge);
        expect(avatarRect.top - badgeRect.top, closeTo(15, .01));
        // The notch sits near the leading edge: right side for user
        // pendants, left side for assistant pendants.
        final tailOnRight = tester.widget<AvatarCaption>(caption).user;
        expect(
          (Canvas canvas) => tester
              .widget<CustomPaint>(badge)
              .painter!
              .paint(canvas, badgeRect.size),
          paints..path(
            includes: [Offset(tailOnRight ? badgeRect.width - 8 : 6, 19)],
            excludes: [
              Offset(
                tailOnRight ? badgeRect.width * .2 : badgeRect.width * .8,
                19,
              ),
            ],
          ),
        );
        final text = find.descendant(
          of: bubble,
          matching: find.byType(RichText),
        );
        final lineHeight = tester
            .renderObject<RenderParagraph>(text)
            .preferredLineHeight;
        expect(tester.getSize(text).height, greaterThan(2 * lineHeight));
        expect(
          avatarRect.center.dy,
          closeTo(tester.getTopLeft(text).dy + lineHeight / 2, 1),
        );
      }
      final widthsWithoutTime = bubbles
          .map((bubble) => tester.getSize(bubble).width)
          .toList();
      expect(widthsWithoutTime, everyElement(closeTo(234, .01)));

      await settings.setShowModelTimestamp(true);
      await tester.pumpAndSettle();
      expect(
        bubbles.map((bubble) => tester.getSize(bubble).width),
        widthsWithoutTime,
      );
      final time = find.byKey(const ValueKey('bubble-time'));
      expect(time, findsNWidgets(2));
      expect(
        tester.getRect(time.first).right,
        lessThan(tester.getRect(user).left),
      );
      expect(
        find.descendant(of: assistant.last, matching: time),
        findsOneWidget,
      );
      await settings.setShowModelTimestamp(false);
      await tester.pumpAndSettle();

      await settings.setEnableUserMarkdown(true);
      await tester.pumpAndSettle();
      expect(tester.getSize(user).width, closeTo(widthsWithoutTime[1], .01));
      await settings.setEnableUserMarkdown(false);
      await tester.pumpAndSettle();

      await settings.setShowAssistantBodyBubble(false);
      await tester.pumpAndSettle();
      expect(assistant, findsOneWidget);
      expect(tester.getRect(assistant).right, closeTo(362, .01));

      await settings.setShowAssistantBodyBubble(true);
      await settings.setChatAvatarBesideMessage(false);
      await tester.pumpAndSettle();
      expect(tester.getRect(user), userAbove);
      expect(tester.getRect(assistant.first), assistantAbove);
      await settings.setAvatarCaptionsEnabled(false);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('user-avatar-caption')), findsNothing);
      expect(
        find.byKey(const ValueKey('assistant-avatar-caption')),
        findsNothing,
      );
      final reloaded = SettingsProvider(preferences);
      addTearDown(reloaded.dispose);
      await reloaded.loaded;
      expect(reloaded.avatarCaptionsEnabled, isFalse);
      expect(reloaded.userAvatarCaption, '♡');
      expect(reloaded.assistantAvatarCaption, '♡');
      expect(tester.takeException(), isNull);
    },
    variant: TargetPlatformVariant.only(TargetPlatform.iOS),
  );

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
