import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/chat.dart';

/// Private messages between two users. The app uses [FirestoreChatService];
/// tests and the offline sample app use [LocalChatService].
///
/// Firestore layout:
/// * `chats/{conversationId}`: the two users, the last message and when
///   each user last read the chat (see [Conversation]).
/// * `chats/{conversationId}/messages/{id}`: the messages (see
///   [ChatMessage]).
abstract class ChatService {
  /// The chats [userId] is in, newest first, sent again on every change.
  Stream<List<Conversation>> watchConversations(String userId);

  /// The messages of a chat, oldest first, sent again on every change.
  Stream<List<ChatMessage>> watchMessages(String conversationId);

  /// Sends [text] from [senderId] to [receiverId]. The chat is created
  /// with the first message.
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
  });

  /// Remembers that [userId] has read the chat up to now.
  Future<void> markRead(String conversationId, String userId);
}

class FirestoreChatService implements ChatService {
  FirestoreChatService({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection('chats');

  @override
  Stream<List<Conversation>> watchConversations(String userId) {
    return _chats
        .where('userIds', arrayContains: userId)
        .snapshots()
        .map((QuerySnapshot<Map<String, dynamic>> snapshot) {
          final List<Conversation> chats = <Conversation>[
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in snapshot.docs)
              Conversation.fromMap(doc.id, _withDates(doc.data())),
          ];
          // Sorted here, so Firestore does not need an extra index.
          chats.sort(
            (Conversation a, Conversation b) =>
                b.updatedAt.compareTo(a.updatedAt),
          );
          return chats;
        });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _chats
        .doc(conversationId)
        .collection('messages')
        .orderBy('sentAt')
        .snapshots()
        .map(
          (QuerySnapshot<Map<String, dynamic>> snapshot) => <ChatMessage>[
            for (final QueryDocumentSnapshot<Map<String, dynamic>> doc
                in snapshot.docs)
              ChatMessage.fromMap(doc.id, _withDates(doc.data())),
          ],
        );
  }

  @override
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    final String id = Conversation.idFor(senderId, receiverId);
    final DocumentReference<Map<String, dynamic>> chat = _chats.doc(id);
    final DocumentReference<Map<String, dynamic>> message = chat
        .collection('messages')
        .doc();
    final List<String> userIds = Conversation.usersOf(senderId, receiverId);

    // Both are saved together, so the list never shows a message that
    // is not in the chat.
    final WriteBatch batch = _db.batch();
    batch.set(message, <String, dynamic>{
      'senderId': senderId,
      'text': text,
      'sentAt': FieldValue.serverTimestamp(),
    });
    batch.set(chat, <String, dynamic>{
      'userIds': userIds,
      'lastText': text,
      'lastSenderId': senderId,
      'updatedAt': FieldValue.serverTimestamp(),
      'readAt': <String, dynamic>{senderId: FieldValue.serverTimestamp()},
    }, SetOptions(merge: true));
    await batch.commit();
  }

  @override
  Future<void> markRead(String conversationId, String userId) {
    return _chats.doc(conversationId).set(<String, dynamic>{
      'userIds': Conversation.usersIn(conversationId),
      'readAt': <String, dynamic>{userId: FieldValue.serverTimestamp()},
    }, SetOptions(merge: true));
  }

  /// Firestore returns dates as Timestamps; the models expect DateTime.
  /// A date that is still being saved (a pending server time) is null,
  /// so it becomes "now".
  static Map<String, dynamic> _withDates(Map<String, dynamic> data) {
    Object? convert(Object? value) {
      if (value is Timestamp) return value.toDate();
      if (value is Map) {
        return <String, dynamic>{
          for (final MapEntry<dynamic, dynamic> entry in value.entries)
            '${entry.key}': convert(entry.value),
        };
      }
      return value;
    }

    return <String, dynamic>{
      for (final MapEntry<String, dynamic> entry in data.entries)
        entry.key: convert(entry.value),
    };
  }
}

/// Keeps the chats in memory. Used by tests and when the app runs without
/// Firebase.
class LocalChatService implements ChatService {
  LocalChatService({DateTime Function()? clock})
    : _clock = clock ?? DateTime.now;

  final DateTime Function() _clock;
  final Map<String, Conversation> _chats = <String, Conversation>{};
  final Map<String, List<ChatMessage>> _messages =
      <String, List<ChatMessage>>{};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  int _nextId = 0;

  /// Every message sent so far, for tests.
  List<ChatMessage> messagesIn(String conversationId) =>
      List<ChatMessage>.unmodifiable(
        _messages[conversationId] ?? const <ChatMessage>[],
      );

  Stream<T> _watch<T>(T Function() read) async* {
    yield read();
    await for (final void _ in _changes.stream) {
      yield read();
    }
  }

  @override
  Stream<List<Conversation>> watchConversations(String userId) {
    return _watch(() {
      final List<Conversation> chats = <Conversation>[
        for (final Conversation chat in _chats.values)
          if (chat.userIds.contains(userId)) chat,
      ];
      chats.sort(
        (Conversation a, Conversation b) => b.updatedAt.compareTo(a.updatedAt),
      );
      return chats;
    });
  }

  @override
  Stream<List<ChatMessage>> watchMessages(String conversationId) {
    return _watch(() => messagesIn(conversationId));
  }

  @override
  Future<void> sendMessage({
    required String senderId,
    required String receiverId,
    required String text,
  }) async {
    final String id = Conversation.idFor(senderId, receiverId);
    final DateTime now = _clock();
    (_messages[id] ??= <ChatMessage>[]).add(
      ChatMessage(
        id: 'm${_nextId++}',
        senderId: senderId,
        text: text,
        sentAt: now,
      ),
    );
    final Conversation? old = _chats[id];
    _chats[id] = Conversation(
      id: id,
      userIds: Conversation.usersOf(senderId, receiverId),
      updatedAt: now,
      lastText: text,
      lastSenderId: senderId,
      readAt: <String, DateTime>{...?old?.readAt, senderId: now},
    );
    _changes.add(null);
  }

  @override
  Future<void> markRead(String conversationId, String userId) async {
    final Conversation? chat = _chats[conversationId];
    if (chat == null) return;
    _chats[conversationId] = Conversation(
      id: chat.id,
      userIds: chat.userIds,
      updatedAt: chat.updatedAt,
      lastText: chat.lastText,
      lastSenderId: chat.lastSenderId,
      readAt: <String, DateTime>{...chat.readAt, userId: _clock()},
    );
    _changes.add(null);
  }
}
