import 'package:cloud_firestore/cloud_firestore.dart';

class ChatRoom {
  final String id;
  final String type; // 'global', 'sport_specific', 'team'
  final String refId; // points to team_id or sport_name
  final String name;
  final String? photoUrl;
  final List<String> participants;
  final Map<String, dynamic>? lastMessage;
  final Map<String, int> unreadCount;
  final DateTime updatedAt;

  ChatRoom({
    required this.id,
    required this.type,
    required this.refId,
    required this.name,
    this.photoUrl,
    required this.participants,
    this.lastMessage,
    required this.unreadCount,
    required this.updatedAt,
  });

  factory ChatRoom.fromMap(Map<String, dynamic> map, String id) {
    return ChatRoom(
      id: id,
      type: map['type'] as String,
      refId: map['ref_id'] as String,
      name: map['name'] as String,
      photoUrl: map['photo_url'] as String?,
      participants: List<String>.from(map['participants'] ?? []),
      lastMessage: map['last_message'] != null ? Map<String, dynamic>.from(map['last_message']) : null,
      unreadCount: map['unread_count'] != null ? Map<String, int>.from(map['unread_count']) : {},
      updatedAt: (map['updated_at'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'type': type,
      'ref_id': refId,
      'name': name,
      'photo_url': photoUrl,
      'participants': participants,
      'last_message': lastMessage,
      'unread_count': unreadCount,
      'updated_at': FieldValue.serverTimestamp(),
    };
  }
}

class ChatMessage {
  final String id;
  final String senderId;
  final String senderName;
  final String? senderPhoto;
  final String type; // 'text', 'image', 'voice', 'video'
  final String content;
  final String? mediaUrl;
  final DateTime timestamp;
  final List<String> readBy;

  ChatMessage({
    required this.id,
    required this.senderId,
    required this.senderName,
    this.senderPhoto,
    required this.type,
    required this.content,
    this.mediaUrl,
    required this.timestamp,
    required this.readBy,
  });

  factory ChatMessage.fromMap(Map<String, dynamic> map, String id) {
    return ChatMessage(
      id: id,
      senderId: map['sender_id'] as String,
      senderName: map['sender_name'] as String,
      senderPhoto: map['sender_photo'] as String?,
      type: map['type'] as String,
      content: map['content'] as String,
      mediaUrl: map['media_url'] as String?,
      timestamp: (map['timestamp'] as Timestamp?)?.toDate() ?? DateTime.now(),
      readBy: List<String>.from(map['read_by'] ?? []),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'sender_id': senderId,
      'sender_name': senderName,
      'sender_photo': senderPhoto,
      'type': type,
      'content': content,
      'media_url': mediaUrl,
      'timestamp': FieldValue.serverTimestamp(),
      'read_by': readBy,
    };
  }
}
