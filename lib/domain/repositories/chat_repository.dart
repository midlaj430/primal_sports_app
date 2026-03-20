import '../entities/chat.dart';

abstract class ChatRepository {
  /// Stream of all chat rooms a user is participating in
  Stream<List<ChatRoom>> getUserChatRooms(String userId);

  /// Get or create a chat room
  Future<String> getOrCreateTeamChatRoom(String teamId, String teamName, String? teamLogo, List<String> teamMembers);
  
  /// Stream messages for a specific chat room
  Stream<List<ChatMessage>> getChatMessages(String chatRoomId);
  
  /// Send a message
  Future<void> sendMessage(String chatRoomId, ChatMessage message);
  
  /// Mark messages as read
  Future<void> markMessagesAsRead(String chatRoomId, String userId);

  /// Upload a media file (image/video/audio) and return its download URL
  Future<String> uploadChatMedia(String chatRoomId, String filePath, String fileName);
}
