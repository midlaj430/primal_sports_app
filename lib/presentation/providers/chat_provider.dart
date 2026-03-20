import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/repositories/chat_repository_impl.dart';
import '../../domain/entities/chat.dart';
import '../../domain/repositories/chat_repository.dart';
import 'auth_provider.dart';
import 'storage_provider.dart';

final chatRepositoryProvider = Provider<ChatRepository>((ref) {
  final storageRepository = ref.watch(storageRepositoryProvider);
  return ChatRepositoryImpl(storageRepository: storageRepository);
});


// Stream of all chat rooms for the current user
final chatRoomsProvider = StreamProvider.autoDispose<List<ChatRoom>>((ref) {
  final chatRepository = ref.watch(chatRepositoryProvider);
  final user = ref.watch(authStateProvider).value;
  if (user == null) return const Stream.empty();
  return chatRepository.getUserChatRooms(user.uid);
});

// Stream of messages for a specific chat room
final chatMessagesProvider = StreamProvider.family<List<ChatMessage>, String>((ref, chatRoomId) {
  final chatRepository = ref.watch(chatRepositoryProvider);
  return chatRepository.getChatMessages(chatRoomId);
});
