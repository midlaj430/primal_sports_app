import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/theme/app_theme.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import 'chat_room_screen.dart';
import 'package:intl/intl.dart';

class ChatListScreen extends ConsumerWidget {
  const ChatListScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final currentUser = ref.watch(authStateProvider).value;
    if (currentUser == null) return const Center(child: Text('Please log in'));

    final chatRoomsAsync = ref.watch(chatRoomsProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Chats', style: GoogleFonts.outfit(fontWeight: FontWeight.bold)),
      ),
      body: chatRoomsAsync.when(
        loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange)),
        error: (err, stack) => Center(child: Text('Error loading chats: $err', style: const TextStyle(color: Colors.redAccent))),
        data: (rooms) {
          if (rooms.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.chat_bubble_outline, size: 80, color: Colors.white24),
                  const SizedBox(height: 16),
                  Text('No Chats Yet', style: GoogleFonts.outfit(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
                  const SizedBox(height: 8),
                  const Text('Join a team or a league\nto start chatting with others.', textAlign: TextAlign.center, style: TextStyle(color: Colors.white60)),
                ],
              ),
            );
          }

          return ListView.separated(
            itemCount: rooms.length,
            separatorBuilder: (context, index) => const Divider(color: Colors.white12, height: 1),
            itemBuilder: (context, index) {
              final room = rooms[index];
              final unreadCount = room.unreadCount[currentUser.uid] ?? 0;
              final lastMessageText = room.lastMessage?['text'] ?? 'No messages yet';
              final lastMessageTime = room.updatedAt;

              return ListTile(
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                leading: CircleAvatar(
                  radius: 24,
                  backgroundColor: AppTheme.cardBackground,
                  backgroundImage: room.photoUrl != null && room.photoUrl!.isNotEmpty ? NetworkImage(room.photoUrl!) : null,
                  child: room.photoUrl == null || room.photoUrl!.isEmpty ? const Icon(Icons.groups, color: Colors.white54) : null,
                ),
                title: Text(room.name, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 16)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(
                    lastMessageText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: unreadCount > 0 ? Colors.white : Colors.white54, fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal),
                  ),
                ),
                trailing: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      _formatMessageTime(lastMessageTime),
                      style: TextStyle(color: unreadCount > 0 ? AppTheme.accentOrange : Colors.white38, fontSize: 12, fontWeight: unreadCount > 0 ? FontWeight.bold : FontWeight.normal),
                    ),
                    if (unreadCount > 0)
                      Container(
                        margin: const EdgeInsets.only(top: 6),
                        padding: const EdgeInsets.all(6),
                        decoration: const BoxDecoration(
                          color: AppTheme.accentOrange,
                          shape: BoxShape.circle,
                        ),
                        child: Text(
                          unreadCount > 99 ? '99+' : unreadCount.toString(),
                          style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                        ),
                      ),
                  ],
                ),
                onTap: () {
                   Navigator.push(
                     context,
                     MaterialPageRoute(
                       builder: (context) => ChatRoomScreen(chatRoom: room),
                     ),
                   );
                },
              );
            },
          );
        },
      ),
    );
  }

  String _formatMessageTime(DateTime time) {
    final now = DateTime.now();
    if (time.year == now.year && time.month == now.month && time.day == now.day) {
      return DateFormat('h:mm a').format(time); // e.g., 2:30 PM
    } else if (time.year == now.year && time.month == now.month && time.day == now.day - 1) {
      return 'Yesterday';
    } else {
      return DateFormat('MMM dd').format(time); // e.g., Oct 24
    }
  }
}
