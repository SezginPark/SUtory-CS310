import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sutory/data/sample_data.dart';
import 'package:sutory/models/chat.dart';
import 'package:sutory/screens/chat_screen.dart';
import 'package:sutory/screens/messages_screen.dart';
import 'package:sutory/services/chat_service.dart';

import 'widget_test.dart'
    show logIn, pumpApp, showAllCommunities, tapName, tapVisible;

/// The signed-in user. These tests run without Firebase, so after [logIn]
/// the app keeps the placeholder user of the sample data.
const String me = SampleData.currentUserId;

/// A sample user who posts in Marketplace.
const String dealer = 'u_calc_dealer';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues(<String, Object>{}));

  group('Conversation', () {
    test('two users get the same chat in either order', () {
      expect(Conversation.idFor('b', 'a'), Conversation.idFor('a', 'b'));
      expect(Conversation.usersIn(Conversation.idFor('b', 'a')), <String>[
        'a',
        'b',
      ]);
    });

    test('a message is unread until the receiver opens the chat', () {
      final DateTime sent = DateTime(2026, 12, 20, 10);
      final Conversation chat = Conversation(
        id: Conversation.idFor('a', 'b'),
        userIds: const <String>['a', 'b'],
        updatedAt: sent,
        lastText: 'hi',
        lastSenderId: 'a',
        readAt: <String, DateTime>{'a': sent},
      );
      expect(chat.isUnreadFor('a'), isFalse);
      expect(chat.isUnreadFor('b'), isTrue);
      expect(chat.otherUserId('a'), 'b');

      final Conversation read = Conversation.fromMap(chat.id, <String, dynamic>{
        ...chat.toMap(),
        'readAt': <String, dynamic>{
          'a': sent,
          'b': sent.add(const Duration(minutes: 1)),
        },
      });
      expect(read.isUnreadFor('b'), isFalse);
    });
  });

  group('LocalChatService', () {
    test('sends messages and lists the chat for both users', () async {
      final LocalChatService service = LocalChatService();
      await service.sendMessage(senderId: 'a', receiverId: 'b', text: 'hi');
      await service.sendMessage(senderId: 'b', receiverId: 'a', text: 'hey');

      final String id = Conversation.idFor('a', 'b');
      final List<ChatMessage> messages = await service
          .watchMessages(id)
          .first;
      expect(messages.map((ChatMessage m) => m.text), <String>['hi', 'hey']);

      final List<Conversation> forA = await service
          .watchConversations('a')
          .first;
      expect(forA.single.lastText, 'hey');
      expect(forA.single.isUnreadFor('a'), isTrue);
      expect(await service.watchConversations('c').first, isEmpty);

      await service.markRead(id, 'a');
      final List<Conversation> afterRead = await service
          .watchConversations('a')
          .first;
      expect(afterRead.single.isUnreadFor('a'), isFalse);
    });
  });

  group('direct messages', () {
    testWidgets('message someone from their profile', (
      WidgetTester tester,
    ) async {
      final LocalChatService chats = LocalChatService();
      await pumpApp(tester, chatService: chats);
      await logIn(tester);
      // The calculator seller from Marketplace.
      await showAllCommunities(tester);
      await tapName(tester, '@calc_dealer');

      await tapVisible(tester, find.text('Message'));
      expect(find.byType(ChatScreen), findsOneWidget);
      expect(find.textContaining('Say hi to @calc_dealer'), findsOneWidget);

      await tester.enterText(
        find.byKey(const ValueKey<String>('chat-input')),
        'Hi, is the calculator still for sale?',
      );
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(
        find.text('Hi, is the calculator still for sale?'),
        findsOneWidget,
      );
      expect(
        chats.messagesIn(Conversation.idFor(me, dealer)).single.senderId,
        me,
      );

      // The chat is listed under Messages with the last message.
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Messages'));
      await tester.pumpAndSettle();
      expect(find.byType(MessagesScreen), findsOneWidget);
      expect(find.text('@calc_dealer'), findsOneWidget);
      expect(
        find.text('You: Hi, is the calculator still for sale?'),
        findsOneWidget,
      );
    });

    testWidgets('an answer shows as unread until the chat is opened', (
      WidgetTester tester,
    ) async {
      final LocalChatService chats = LocalChatService();
      await pumpApp(tester, chatService: chats);
      await logIn(tester);
      Finder messagesBadge(String text) => find.descendant(
        of: find.byTooltip('Messages'),
        matching: find.text(text),
      );
      expect(messagesBadge('1'), findsNothing);

      await chats.sendMessage(
        senderId: dealer,
        receiverId: me,
        text: 'Yes, 500 TL',
      );
      await tester.pumpAndSettle();
      expect(messagesBadge('1'), findsOneWidget);

      await tester.tap(find.byTooltip('Messages'));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('unread-dot')), findsOneWidget);

      await tester.tap(find.text('@calc_dealer'));
      await tester.pumpAndSettle();
      expect(find.text('Yes, 500 TL'), findsOneWidget);

      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey<String>('unread-dot')), findsNothing);
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(messagesBadge('1'), findsNothing);
    });

    testWidgets('inappropriate messages are not sent', (
      WidgetTester tester,
    ) async {
      final LocalChatService chats = LocalChatService();
      await pumpApp(tester, chatService: chats);
      await logIn(tester);
      await showAllCommunities(tester);
      await tapName(tester, '@calc_dealer');
      await tapVisible(tester, find.text('Message'));

      await tester.enterText(
        find.byKey(const ValueKey<String>('chat-input')),
        'you are a bastard',
      );
      await tester.tap(find.byTooltip('Send'));
      await tester.pumpAndSettle();
      expect(chats.messagesIn(Conversation.idFor(me, dealer)), isEmpty);
      expect(
        find.text('Please remove inappropriate words before posting.'),
        findsOneWidget,
      );
    });
  });
}
