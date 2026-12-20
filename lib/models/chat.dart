import 'firestore_fields.dart';

/// One private message in a [Conversation].
class ChatMessage {
  const ChatMessage({
    required this.id,
    required this.senderId,
    required this.text,
    required this.sentAt,
  });

  final String id;
  final String senderId;
  final String text;
  final DateTime sentAt;

  /// The message as a map for Firestore
  /// (`chats/{conversationId}/messages/{id}`).
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'senderId': senderId,
      'text': text,
      'sentAt': sentAt,
    };
  }

  factory ChatMessage.fromMap(String id, Map<String, dynamic>? map) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    return ChatMessage(
      id: id,
      senderId: readString(data['senderId']),
      text: readString(data['text']),
      sentAt: readDate(data['sentAt']),
    );
  }
}

/// A private chat between two users, as shown in the Messages list.
class Conversation {
  const Conversation({
    required this.id,
    required this.userIds,
    required this.updatedAt,
    this.lastText = '',
    this.lastSenderId = '',
    this.readAt = const <String, DateTime>{},
  });

  /// See [idFor].
  final String id;

  /// The two users in the chat.
  final List<String> userIds;

  /// When the last message was sent.
  final DateTime updatedAt;

  /// The last message, shown under the username in the list.
  final String lastText;
  final String lastSenderId;

  /// When each user last had the chat open.
  final Map<String, DateTime> readAt;

  /// Put between the two user ids in [id]. Firebase user ids are letters
  /// and digits only, so it never appears inside one.
  static const String separator = '--';

  /// The same id for the two users in either order, so they always end up
  /// in the same chat. The security rules also read the users from it.
  static String idFor(String a, String b) => usersOf(a, b).join(separator);

  /// The two users, always in the same order.
  static List<String> usersOf(String a, String b) => <String>[a, b]..sort();

  /// The two users of the chat with this [id].
  static List<String> usersIn(String id) => id.split(separator);

  /// The user [me] is chatting with.
  String otherUserId(String me) {
    return userIds.firstWhere((String id) => id != me, orElse: () => me);
  }

  /// Whether [userId] has a message from the other user they have not
  /// seen yet.
  bool isUnreadFor(String userId) {
    if (lastSenderId.isEmpty || lastSenderId == userId) return false;
    final DateTime? read = readAt[userId];
    return read == null || read.isBefore(updatedAt);
  }

  /// The chat as a map for Firestore (`chats/{id}`).
  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'userIds': userIds,
      'updatedAt': updatedAt,
      'lastText': lastText,
      'lastSenderId': lastSenderId,
      'readAt': readAt,
    };
  }

  factory Conversation.fromMap(String id, Map<String, dynamic>? map) {
    final Map<String, dynamic> data = map ?? const <String, dynamic>{};
    final Object? read = data['readAt'];
    return Conversation(
      id: id,
      userIds: readStrings(data['userIds']),
      updatedAt: readDate(data['updatedAt']),
      lastText: readString(data['lastText']),
      lastSenderId: readString(data['lastSenderId']),
      readAt: <String, DateTime>{
        if (read is Map)
          for (final MapEntry<dynamic, dynamic> entry in read.entries)
            if (entry.key is String) entry.key as String: readDate(entry.value),
      },
    );
  }
}
