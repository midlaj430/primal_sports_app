import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import '../../core/theme/app_theme.dart';
import '../../domain/entities/chat.dart';
import '../providers/auth_provider.dart';
import '../providers/chat_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:audioplayers/audioplayers.dart';

class ChatRoomScreen extends ConsumerStatefulWidget {
  final ChatRoom chatRoom;

  const ChatRoomScreen({super.key, required this.chatRoom});

  @override
  ConsumerState<ChatRoomScreen> createState() => _ChatRoomScreenState();
}

class _ChatRoomScreenState extends ConsumerState<ChatRoomScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  final AudioRecorder _audioRecorder = AudioRecorder();
  
  bool _isUploading = false;
  bool _isRecording = false;

  @override
  void initState() {
    super.initState();
    // Mark messages as read when the screen is opened
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(authStateProvider).value;
      if (user != null) {
        ref.read(chatRepositoryProvider).markMessagesAsRead(widget.chatRoom.id, user.uid);
      }
    });
  }

  @override
  void dispose() {
    _messageController.dispose();
    _audioRecorder.dispose();
    super.dispose();
  }

  Future<void> _startRecording() async {
    try {
      if (await Permission.microphone.request().isGranted) {
        final dir = await getTemporaryDirectory();
        final path = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.m4a';
        await _audioRecorder.start(const RecordConfig(encoder: AudioEncoder.aacLc), path: path);
        setState(() => _isRecording = true);
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Microphone permission required')));
      }
    } catch (e) {
       if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Error starting record: $e')));
    }
  }

  Future<void> _stopRecordingAndSend() async {
    try {
      final path = await _audioRecorder.stop();
      setState(() => _isRecording = false);
      if (path == null) return;

      final user = ref.read(authStateProvider).value;
      if (user == null) return;

      setState(() => _isUploading = true);
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${user.uid}.m4a';
      final String downloadUrl = await ref.read(chatRepositoryProvider).uploadChatMedia(widget.chatRoom.id, path, fileName);

      final newMessage = ChatMessage(
        id: '',
        senderId: user.uid,
        senderName: user.name ?? 'Unknown',
        senderPhoto: user.photoUrl,
        type: 'voice',
        content: '🎵 Voice message',
        mediaUrl: downloadUrl,
        timestamp: DateTime.now(),
        readBy: [user.uid],
      );

      await ref.read(chatRepositoryProvider).sendMessage(widget.chatRoom.id, newMessage);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to send voice message: $e'), backgroundColor: Colors.redAccent));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _pickAndSendImage() async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 70);
    if (image == null) return;

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    setState(() => _isUploading = true);

    try {
      final String fileName = '${DateTime.now().millisecondsSinceEpoch}_${user.uid}.jpg';
      final String downloadUrl = await ref.read(chatRepositoryProvider).uploadChatMedia(widget.chatRoom.id, image.path, fileName);

      final newMessage = ChatMessage(
        id: '',
        senderId: user.uid,
        senderName: user.name ?? 'Unknown',
        senderPhoto: user.photoUrl,
        type: 'image',
        content: '📸 Image', // A placeholder text for the push notification/last message
        mediaUrl: downloadUrl,
        timestamp: DateTime.now(),
        readBy: [user.uid],
      );

      await ref.read(chatRepositoryProvider).sendMessage(widget.chatRoom.id, newMessage);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to send image: $e'), backgroundColor: Colors.redAccent));
      }
    } finally {
      if (mounted) setState(() => _isUploading = false);
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;
    
    _messageController.clear(); // Clear input early for better UX

    final user = ref.read(authStateProvider).value;
    if (user == null) return;

    final newMessage = ChatMessage(
       id: '', // Will be generated by Firestore
       senderId: user.uid,
       senderName: user.name ?? 'Unknown',
       senderPhoto: user.photoUrl,
       type: 'text',
       content: text,
       timestamp: DateTime.now(),
       readBy: [user.uid],
    );

    try {
       await ref.read(chatRepositoryProvider).sendMessage(widget.chatRoom.id, newMessage);
    } catch (e) {
       if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Failed to send message: $e'), backgroundColor: Colors.redAccent));
       }
    }
  }

  @override
  Widget build(BuildContext context) {
    final messagesAsync = ref.watch(chatMessagesProvider(widget.chatRoom.id));
    final currentUser = ref.watch(authStateProvider).value;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppTheme.cardBackground,
              backgroundImage: widget.chatRoom.photoUrl != null && widget.chatRoom.photoUrl!.isNotEmpty ? NetworkImage(widget.chatRoom.photoUrl!) : null,
              child: widget.chatRoom.photoUrl == null || widget.chatRoom.photoUrl!.isEmpty ? const Icon(Icons.groups, size: 20, color: Colors.white54) : null,
            ),
            const SizedBox(width: 12),
            Expanded(
               child: Text(widget.chatRoom.name, style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.bold), overflow: TextOverflow.ellipsis),
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () {
               // Show group info (members, etc.)
            },
          )
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: messagesAsync.when(
               loading: () => const Center(child: CircularProgressIndicator(color: AppTheme.accentOrange)),
               error: (err, _) => Center(child: Text('Error loading messages: $err')),
               data: (messages) {
                  if (messages.isEmpty) {
                     return const Center(child: Text('No messages yet. Say hello!', style: TextStyle(color: Colors.white54)));
                  }
                  return ListView.builder(
                     reverse: true, // Show latest messages at the bottom natively
                     padding: const EdgeInsets.all(16),
                     itemCount: messages.length,
                     itemBuilder: (context, index) {
                        final message = messages[index];
                        final isMe = currentUser?.uid == message.senderId;
                        return _buildMessageBubble(message, isMe);
                     },
                  );
               },
            ),
          ),
          _buildMessageInput(),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(ChatMessage message, bool isMe) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        mainAxisAlignment: isMe ? MainAxisAlignment.end : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[
            CircleAvatar(
              radius: 12,
              backgroundColor: AppTheme.cardBackground,
              backgroundImage: message.senderPhoto != null ? NetworkImage(message.senderPhoto!) : null,
              child: message.senderPhoto == null ? const Icon(Icons.person, size: 14, color: Colors.white54) : null,
            ),
            const SizedBox(width: 8),
          ],
          Flexible(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              decoration: BoxDecoration(
                color: isMe ? AppTheme.accentOrange : AppTheme.cardBackground,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(16),
                  topRight: const Radius.circular(16),
                  bottomLeft: Radius.circular(isMe ? 16 : 0),
                  bottomRight: Radius.circular(isMe ? 0 : 16),
                ),
              ),
              child: Column(
                crossAxisAlignment: isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                children: [
                  if (!isMe)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(message.senderName, style: TextStyle(color: AppTheme.accentOrange.withValues(alpha: 0.8), fontSize: 12, fontWeight: FontWeight.bold)),
                    ),
                  if (message.type == 'image' && message.mediaUrl != null)
                     Padding(
                       padding: const EdgeInsets.only(bottom: 8.0),
                       child: ClipRRect(
                          borderRadius: BorderRadius.circular(12),
                          child: ConstrainedBox(
                             constraints: const BoxConstraints(maxHeight: 250),
                             child: Image.network(message.mediaUrl!, fit: BoxFit.cover),
                          ),
                       ),
                     )
                  else if (message.type == 'voice' && message.mediaUrl != null)
                     AudioMessageBubble(audioUrl: message.mediaUrl!, isMe: isMe)
                  else
                    Text(
                      message.content,
                      style: TextStyle(color: isMe ? Colors.white : Colors.white70, fontSize: 15),
                    ),
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                       Text(
                         DateFormat('h:mm a').format(message.timestamp),
                         style: TextStyle(color: isMe ? Colors.white70 : Colors.white54, fontSize: 10),
                       ),
                       if (isMe) ...[
                          const SizedBox(width: 4),
                          const Icon(Icons.done_all, size: 12, color: Colors.white70), // Simplified read receipt logic
                       ]
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMessageInput() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: const BoxDecoration(
        color: AppTheme.cardBackground,
        border: Border(top: BorderSide(color: Colors.white12)),
      ),
      child: SafeArea(
        child: Row(
          children: [
             if (_isUploading)
               const Padding(
                 padding: EdgeInsets.all(12.0),
                 child: SizedBox(
                   width: 24,
                   height: 24,
                   child: CircularProgressIndicator(strokeWidth: 2, color: AppTheme.accentOrange),
                 ),
               )
             else
               IconButton(
                 icon: const Icon(Icons.image, color: Colors.white54),
                 onPressed: _pickAndSendImage,
               ),
             if (!_isRecording)
               Expanded(
                 child: TextField(
                   controller: _messageController,
                   textCapitalization: TextCapitalization.sentences,
                   maxLines: null,
                   style: const TextStyle(color: Colors.white),
                   decoration: InputDecoration(
                     hintText: 'Type a message...',
                     hintStyle: const TextStyle(color: Colors.white38),
                     border: OutlineInputBorder(
                       borderRadius: BorderRadius.circular(24),
                       borderSide: BorderSide.none,
                     ),
                     filled: true,
                     fillColor: AppTheme.darkBackground,
                     contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                   ),
                   onSubmitted: (_) => _sendMessage(),
                 ),
               )
             else
               const Expanded(
                 child: Padding(
                   padding: EdgeInsets.symmetric(horizontal: 16.0),
                   child: Text('Recording audio...', style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold)),
                 ),
               ),
             const SizedBox(width: 8),
             if (_isRecording)
                CircleAvatar(
                  backgroundColor: Colors.redAccent,
                  child: IconButton(
                    icon: const Icon(Icons.stop, color: Colors.white, size: 20),
                    onPressed: _stopRecordingAndSend,
                  ),
                )
             else
                Row(
                  children: [
                    IconButton(
                       icon: const Icon(Icons.mic, color: Colors.white54),
                       onPressed: _startRecording,
                    ),
                    CircleAvatar(
                      backgroundColor: AppTheme.accentOrange,
                      child: IconButton(
                        icon: const Icon(Icons.send, color: Colors.white, size: 20),
                        onPressed: _sendMessage,
                      ),
                    ),
                  ],
                )
          ],
        ),
      ),
    );
  }
}

class AudioMessageBubble extends StatefulWidget {
  final String audioUrl;
  final bool isMe;

  const AudioMessageBubble({super.key, required this.audioUrl, required this.isMe});

  @override
  State<AudioMessageBubble> createState() => _AudioMessageBubbleState();
}

class _AudioMessageBubbleState extends State<AudioMessageBubble> {
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isPlaying = false;
  Duration _duration = Duration.zero;
  Duration _position = Duration.zero;

  @override
  void initState() {
    super.initState();
    _audioPlayer.onPlayerStateChanged.listen((state) {
      if (mounted) setState(() => _isPlaying = state == PlayerState.playing);
    });
    _audioPlayer.onDurationChanged.listen((newDuration) {
      if (mounted) setState(() => _duration = newDuration);
    });
    _audioPlayer.onPositionChanged.listen((newPosition) {
      if (mounted) setState(() => _position = newPosition);
    });
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }

  String _formatDuration(Duration d) {
    final minutes = d.inMinutes.remainder(60);
    final seconds = d.inSeconds.remainder(60);
    return '$minutes:${seconds.toString().padLeft(2, "0")}';
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.isMe ? Colors.white : Colors.white70;

    return Container(
      width: 200,
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          IconButton(
            icon: Icon(_isPlaying ? Icons.pause : Icons.play_arrow, color: color),
            onPressed: () async {
              if (_isPlaying) {
                await _audioPlayer.pause();
              } else {
                await _audioPlayer.play(UrlSource(widget.audioUrl));
              }
            },
          ),
          Expanded(
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
                trackHeight: 2,
              ),
              child: Slider(
                value: _position.inSeconds.toDouble(),
                max: _duration.inSeconds > 0 ? _duration.inSeconds.toDouble() : 1.0,
                activeColor: color,
                inactiveColor: color.withOpacity(0.3),
                onChanged: (val) {
                  _audioPlayer.seek(Duration(seconds: val.toInt()));
                },
              ),
            ),
          ),
          Text(
            _formatDuration(_position.inSeconds > 0 ? _position : _duration),
            style: TextStyle(color: color, fontSize: 12),
          ),
        ],
      ),
    );
  }
}

