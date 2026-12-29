import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
// ignore: depend_on_referenced_packages
import 'package:path_provider_platform_interface/path_provider_platform_interface.dart';
import 'package:provider/provider.dart';

import 'package:Kelivo/core/database/chat_database_repository.dart';
import 'package:Kelivo/core/models/assistant.dart';
import 'package:Kelivo/core/models/chat_input_data.dart';
import 'package:Kelivo/core/models/chat_message.dart';
import 'package:Kelivo/core/models/conversation.dart';
import 'package:Kelivo/core/providers/assistant_provider.dart';
import 'package:Kelivo/core/providers/user_provider.dart';
import 'package:Kelivo/core/services/chat/chat_service.dart';
import 'package:Kelivo/features/home/controllers/chat_controller.dart';
import 'package:Kelivo/features/home/controllers/chat_actions.dart';
import 'package:Kelivo/features/home/controllers/home_view_model.dart';
import 'package:Kelivo/features/home/controllers/nianlun_binding.dart';
import 'package:Kelivo/l10n/app_localizations.dart';

import '../../support/business_test_harness.dart';

class _FakePathProviderPlatform extends PathProviderPlatform {
  _FakePathProviderPlatform(this.path);
  final String path;
  @override
  Future<String?> getApplicationDocumentsPath() async => path;
  @override
  Future<String?> getApplicationSupportPath() async => path;
  @override
  Future<String?> getApplicationCachePath() async => '$path/cache';
  @override
  Future<String?> getTemporaryPath() async => '$path/tmp';
}

/// 假的年轮服务器：记录收到的请求，按脚本返回留言。
class _FakeServer {
  final requests = <http.Request>[];
  List<Map<String, Object?>> pending = [];
  List<Map<String, Object?>> wakeRequests = [];
  final acked = <int>[];
  Completer<void>? nextPutGate;

  MockClient get client => MockClient((request) async {
    requests.add(request);
    expect(request.headers['Authorization'], 'Bearer tok');
    final path = request.url.path;
    if (request.method == 'GET' && path.endsWith('/wake-requests')) {
      return http.Response(jsonEncode({'requests': wakeRequests}), 200);
    }
    if (request.method == 'POST' && path.endsWith('/complete')) {
      return http.Response('{}', 200);
    }
    if (request.method == 'GET' && path.endsWith('/deliveries')) {
      return http.Response(
        jsonEncode({'window_id': 'w1', 'deliveries': pending}),
        200,
        headers: {'content-type': 'application/json; charset=utf-8'},
      );
    }
    if (request.method == 'POST' && path.endsWith('/deliveries/ack')) {
      final ids = (jsonDecode(request.body)['ids'] as List).cast<int>();
      acked.addAll(ids);
      return http.Response(jsonEncode({'acked': ids.length}), 200);
    }
    if (request.method == 'PUT' && path.startsWith('/nl/api/client/windows/')) {
      final gate = nextPutGate;
      nextPutGate = null;
      if (gate != null) await gate.future;
      return http.Response(jsonEncode({'status': 'saved'}), 200);
    }
    return http.Response('not found', 404);
  });
}

class _WakeRuntime extends Fake implements HomeViewModel {
  _WakeRuntime(this.generate);

  final Future<ChatMessage> Function(Conversation, ValueChanged<String>?)
  generate;

  @override
  Future<ChatActionResult> sendScheduledMessage({
    required ChatInputData input,
    required Conversation conversation,
    required Assistant assistant,
    ({String providerKey, String modelId})? modelOverride,
    ValueChanged<String>? onGenerationStarted,
    bool scheduledNotify = true,
    bool scheduledPreview = true,
  }) async => ChatActionResult.success(
    await generate(conversation, onGenerationStarted),
  );
}

void main() {
  const enabled = Assistant(
    id: 'a',
    name: '小狗·测试',
    systemPrompt: '我是{assistant_name}。',
    chatModelProvider: 'p',
    chatModelId: 'deepseek-flash',
    nianlunEnabled: true,
    nianlunBaseUrl: 'https://n.test/nl/',
    nianlunToken: 'tok',
    nianlunWindowId: 'w1',
  );
  const other = Assistant(id: 'b', name: 'Other');

  late Directory tempDir;
  late BusinessTestHarness storage;
  late AssistantProvider assistants;
  late UserProvider user;
  late ChatService chat;
  late ChatController controller;
  late _FakeServer server;
  late NianlunBinding binding;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('kelivo_nianlun_test_');
    PathProviderPlatform.instance = _FakePathProviderPlatform(tempDir.path);
    storage = await createBusinessTestHarness(
      initial: {
        'assistants_v1': jsonEncode([enabled.toJson(), other.toJson()]),
      },
    );
    chat = ChatService(
      existingRepository: ChatDatabaseRepository(storage.database),
    );
    assistants = AssistantProvider(preferences: storage.preferences);
    user = UserProvider(preferences: storage.preferences);
    controller = ChatController(chatService: chat);
    server = _FakeServer();
  });

  tearDown(() async {
    binding.dispose();
    controller.dispose();
    assistants.dispose();
    user.dispose();
    await chat.close();
    try {
      await tempDir.delete(recursive: true);
    } catch (_) {}
  });

  Future<void> mount(WidgetTester tester, {HomeViewModel? runtime}) async {
    late BuildContext context;
    await tester.runAsync(() async {
      await chat.init();
      await assistants.loaded;
    });
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AssistantProvider>.value(value: assistants),
          ChangeNotifierProvider<UserProvider>.value(value: user),
          ChangeNotifierProvider<ChatService>.value(value: chat),
        ],
        child: MaterialApp(
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Builder(
            builder: (value) {
              context = value;
              return const SizedBox();
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    binding = NianlunBinding(
      context: context,
      chat: chat,
      chatController: controller,
      viewModel: runtime,
      httpClient: server.client,
    );
  }

  testWidgets(
    'a fixed wake conversation owns context, wake requests and deliveries',
    (tester) async {
      late Conversation fixed;
      final runtime = _WakeRuntime((conversation, onStarted) async {
        expect(conversation.id, fixed.id);
        final reply = await chat.addMessage(
          conversationId: conversation.id,
          role: 'assistant',
          content: '醒来后生成的回复',
        );
        onStarted!.call(reply.id);
        await binding.onAssistantMessageFinished(reply);
        return reply;
      });
      await mount(tester, runtime: runtime);
      await tester.runAsync(() async {
        fixed = await chat.createConversation(title: '固定窗口', assistantId: 'a');
        final open = await chat.createConversation(
          title: '当前窗口',
          assistantId: 'a',
        );
        controller.updateCurrentConversation(open);
        final pinned = enabled.copyWith(nianlunWakeConversationId: fixed.id);
        await assistants.updateAssistant(Assistant.fromJson(pinned.toJson()));
        final openReply = await chat.addMessage(
          conversationId: open.id,
          role: 'assistant',
          content: '其他窗口的内容',
        );

        await binding.syncConversation(open.id);
        await binding.onAssistantMessageFinished(openReply);
        expect(server.requests, isEmpty);
        await binding.syncCurrentConversation();
        final payload =
            jsonDecode(server.requests.single.body) as Map<String, dynamic>;
        expect(payload['conversation_id'], fixed.id);
        expect(payload['messages'], isEmpty);

        server.wakeRequests = [
          {
            'id': 3,
            'heartbeat_id': 2,
            'prompt': 'wake',
            'created_at': '2026-12-29 10:00:00',
          },
        ];
        server.pending = [
          {'id': 7, 'content': 'VPS 投递的回复'},
        ];
        await binding.poll(force: true);

        expect((await chat.loadMessages(fixed.id)).map((m) => m.content), [
          '醒来后生成的回复',
          'VPS 投递的回复',
        ]);
        expect((await chat.loadMessages(open.id)).map((m) => m.content), [
          openReply.content,
        ]);
        expect(controller.currentConversation?.id, open.id);
        expect(server.acked, [7]);
        final completion = server.requests.singleWhere(
          (r) => r.url.path.endsWith('/wake-requests/3/complete'),
        );
        expect(jsonDecode(completion.body)['outcome'], 'replied');
      });
    },
  );

  testWidgets(
    'an unavailable fixed conversation keeps replies queued until repinned',
    (tester) async {
      await mount(tester);
      await tester.runAsync(() async {
        final open = await chat.createConversation(
          title: '当前窗口',
          assistantId: 'a',
        );
        final fixed = await chat.createConversation(
          title: '固定窗口',
          assistantId: 'a',
        );
        controller.updateCurrentConversation(open);
        server.pending = [
          {'id': 7, 'content': '醒来后留的话'},
        ];
        await assistants.updateAssistant(
          enabled.copyWith(nianlunWakeConversationId: 'deleted'),
        );
        await binding.poll(force: true);
        expect(server.acked, isEmpty);
        expect(await chat.loadMessages(open.id), isEmpty);

        await assistants.updateAssistant(
          enabled.copyWith(nianlunWakeConversationId: fixed.id),
        );
        await binding.poll(force: true);
        expect((await chat.loadMessages(fixed.id)).single.content, '醒来后留的话');

        // A lost receipt after rebinding must not insert the same message again.
        await assistants.updateAssistant(
          enabled.copyWith(nianlunWakeConversationId: open.id),
        );
        await binding.poll(force: true);
        expect(server.acked, [7, 7]);
        expect(await chat.loadMessages(open.id), isEmpty);
      });
    },
  );

  testWidgets(
    'selecting a fixed chat uploads that window while another chat is open',
    (tester) async {
      await mount(tester);
      await tester.runAsync(() async {
        binding.start();
        final open = await chat.createConversation(
          title: '当前窗口',
          assistantId: 'a',
        );
        final fixed = await chat.createConversation(
          title: '固定窗口',
          assistantId: 'a',
        );
        controller.updateCurrentConversation(open);
        await assistants.updateAssistant(
          enabled.copyWith(nianlunWakeConversationId: fixed.id),
        );
        await binding.syncConversation(
          open.id,
        ); // Wait for the queued binding sync.

        final put = server.requests.singleWhere((r) => r.method == 'PUT');
        expect(jsonDecode(put.body)['conversation_id'], fixed.id);
        expect(controller.currentConversation?.id, open.id);
      });
    },
  );

  testWidgets('poll inserts his message into the assistant conversation '
      'once and acknowledges it', (tester) async {
    await mount(tester);
    await tester.runAsync(() async {
      final convo = await chat.createConversation(title: 't', assistantId: 'a');
      final otherConvo = await chat.createConversation(
        title: 'o',
        assistantId: 'b',
      );
      server.pending = [
        {
          'id': 7,
          'content': '改了一行诗。睡吧。',
          'created_at': '2026-10-17 12:00:00.000000',
          'heartbeat_id': 3,
        },
      ];

      await binding.poll(force: true);

      final messages = await chat.loadMessages(convo.id);
      final his = messages.where(
        (m) => m.id == NianlunBinding.deliveryMessageId('w1', 7),
      );
      expect(his, hasLength(1));
      expect(his.single.role, 'assistant');
      expect(his.single.content, '改了一行诗。睡吧。');
      expect(his.single.timestamp.toUtc(), DateTime.utc(2026, 10, 17, 12));
      expect(server.acked, [7]);
      expect(await chat.loadMessages(otherConvo.id), isEmpty);

      // 回执丢了：服务器再递一次同一条 → 不会插第二遍，但会再回执。
      await binding.poll(force: true);
      final again = await chat.loadMessages(convo.id);
      expect(
        again.where((m) => m.id == NianlunBinding.deliveryMessageId('w1', 7)),
        hasLength(1),
      );
      expect(server.acked, [7, 7]);
    });
  });

  testWidgets('poll creates a conversation when the assistant has none', (
    tester,
  ) async {
    await mount(tester);
    await tester.runAsync(() async {
      server.pending = [
        {'id': 1, 'content': '早。', 'created_at': null},
        {'id': 2, 'content': '   ', 'created_at': null},
      ];
      await binding.poll(force: true);
      final convos = chat
          .getAllConversations()
          .where((c) => c.assistantId == 'a')
          .toList();
      expect(convos, hasLength(1));
      final messages = await chat.loadMessages(convos.single.id);
      expect(messages.map((m) => m.content), ['早。']);
      expect(server.acked, [1, 2]); // 空白留言直接回执掉
    });
  });

  testWidgets('finished reply syncs persona and recent messages', (
    tester,
  ) async {
    await mount(tester);
    await tester.runAsync(() async {
      final convo = await chat.createConversation(title: 't', assistantId: 'a');
      await chat.addMessage(
        conversationId: convo.id,
        role: 'user',
        content: '今天好累',
      );
      final reply = await chat.addMessage(
        conversationId: convo.id,
        role: 'assistant',
        content: '<think>想想</think>先吃点东西。',
        modelId: 'deepseek-flash',
      );

      await binding.onAssistantMessageFinished(reply);

      final put = server.requests.singleWhere((r) => r.method == 'PUT');
      expect(put.url.toString(), 'https://n.test/nl/api/client/windows/w1');
      final body = jsonDecode(put.body) as Map<String, dynamic>;
      expect(body['system_prompt'], '我是小狗·测试。');
      expect(body['model_id'], 'deepseek-flash');
      expect(body['conversation_id'], convo.id);
      expect(body['assistant_name'], '小狗·测试');
      expect(body['source'], 'kelivo');
      expect(body['memory_context'], '');
      final sent = (body['messages'] as List).cast<Map<String, dynamic>>();
      expect(sent.map((m) => m['role']), ['user', 'assistant']);
      expect(sent.map((m) => m['content']), ['今天好累', '先吃点东西。']);
    });
  });

  testWidgets('finished reply is included when selected-history read lags', (
    tester,
  ) async {
    await mount(tester);
    await tester.runAsync(() async {
      final convo = await chat.createConversation(title: 't', assistantId: 'a');
      await chat.addMessage(
        conversationId: convo.id,
        role: 'user',
        content: '刚才说到哪里了？',
      );
      final reply = await chat.addMessage(
        conversationId: convo.id,
        role: 'assistant',
        content: '我们接着刚才的话题。',
      );

      // Model a stale selected-history read at completion time.
      await chat.deleteMessage(reply.id);
      await binding.onAssistantMessageFinished(reply);

      final put = server.requests.singleWhere((r) => r.method == 'PUT');
      final body = jsonDecode(put.body) as Map<String, dynamic>;
      final sent = (body['messages'] as List).cast<Map<String, dynamic>>();
      expect(sent.last['id'], reply.id);
      expect(sent.last['role'], 'assistant');
      expect(sent.last['content'], '我们接着刚才的话题。');
    });
  });

  testWidgets(
    'overlapping finished replies are both included in the latest sync',
    (tester) async {
      await mount(tester);
      await tester.runAsync(() async {
        final convo = await chat.createConversation(
          title: 't',
          assistantId: 'a',
        );
        await chat.addMessage(
          conversationId: convo.id,
          role: 'user',
          content: '你在吗',
        );
        final firstReply = await chat.addMessage(
          conversationId: convo.id,
          role: 'assistant',
          content: '我在。',
        );

        final gate = Completer<void>();
        server.nextPutGate = gate;
        final initialSync = binding.onAssistantMessageFinished(firstReply);
        Future<void> waitForPuts(int count) async {
          for (var i = 0; i < 100; i++) {
            if (server.requests.where((r) => r.method == 'PUT').length >=
                count) {
              return;
            }
            await Future<void>.delayed(const Duration(milliseconds: 10));
          }
        }

        late Future<void> replySync;
        try {
          await waitForPuts(1);
          expect(server.requests.where((r) => r.method == 'PUT'), hasLength(1));

          final reply = await chat.addMessage(
            conversationId: convo.id,
            role: 'assistant',
            content: '还想问什么？',
          );
          replySync = binding.onAssistantMessageFinished(reply);
          await Future<void>.delayed(const Duration(milliseconds: 10));
          // The finished-reply sync waits behind the in-flight snapshot.
          expect(server.requests.where((r) => r.method == 'PUT'), hasLength(1));
        } finally {
          if (!gate.isCompleted) gate.complete();
        }
        await initialSync;
        await replySync;

        final puts = server.requests.where((r) => r.method == 'PUT').toList();
        expect(puts, hasLength(2));
        final finalPayload = jsonDecode(puts.last.body) as Map<String, dynamic>;
        final messages = (finalPayload['messages'] as List)
            .cast<Map<String, dynamic>>();
        expect(messages.map((m) => m['content']), ['你在吗', '我在。', '还想问什么？']);
      });
    },
  );

  testWidgets('disabled assistants never touch the network', (tester) async {
    await mount(tester);
    await tester.runAsync(() async {
      await assistants.updateAssistant(enabled.copyWith(nianlunEnabled: false));
      final convo = await chat.createConversation(title: 't', assistantId: 'a');
      final reply = await chat.addMessage(
        conversationId: convo.id,
        role: 'assistant',
        content: 'hi',
      );
      await binding.onAssistantMessageFinished(reply);
      await binding.poll(force: true);
      expect(server.requests, isEmpty);
    });
  });
}
