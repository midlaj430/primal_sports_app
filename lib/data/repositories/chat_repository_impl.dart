import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../domain/entities/chat.dart';
import '../../domain/repositories/chat_repository.dart';
import '../../domain/repositories/storage_repository.dart';

class ChatRepositoryImpl implements ChatRepository {
  final FirebaseFirestore _firestore;
  final StorageRepository _storageRepository;

  ChatRepositoryImpl({
    FirebaseFirestore? firestore,
    required StorageRepository storageRepository,
  })  : _firestore = firestore ?? FirebaseFirestore.instance,
        _storageRepository = storageRepository;

  @override
  Stream<List<ChatRoom>> getUserChatRooms(String userId) {
    return _firestore
        .collection('chats')
        .where('participants', arrayContains: userId)
        .orderBy('updated_at', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatRoom.fromMap(doc.data(), doc.id)).toList();
    });
  }

  @override
  Future<String> getOrCreateTeamChatRoom(String teamId, String teamName, String? teamLogo, List<String> teamMembers) async {
    // Check if team chat already exists
    final querySnapshot = await _firestore
        .collection('chats')
        .where('type', isEqualTo: 'team')
        .where('ref_id', isEqualTo: teamId)
        .limit(1)
        .get();

    if (querySnapshot.docs.isNotEmpty) {
      // Chat room exists, return its ID
      // Update participants if there's any change
      final doc = querySnapshot.docs.first;
      final existingParticipants = List<String>.from(doc['participants'] ?? []);
      
      bool participantsChanged = false;
      for (final member in teamMembers) {
         if (!existingParticipants.contains(member)) {
            participantsChanged = true;
            break;
         }
      }
      
      if (existingParticipants.length != teamMembers.length || participantsChanged) {
         await doc.reference.update({
            'participants': teamMembers,
         });
      }

      return doc.id;
    }

    // Chat room doesn't exist, create it
    final newChatRef = _firestore.collection('chats').doc();
    final newChat = ChatRoom(
      id: newChatRef.id,
      type: 'team',
      refId: teamId,
      name: '$teamName Locker Room',
      photoUrl: teamLogo,
      participants: teamMembers,
      unreadCount: { for (var e in teamMembers) e : 0 },
      updatedAt: DateTime.now(),
    );

    await newChatRef.set(newChat.toMap());
    return newChatRef.id;
  }

  @override
  Stream<List<ChatMessage>> getChatMessages(String chatRoomId) {
    return _firestore
        .collection('chats')
        .doc(chatRoomId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) => ChatMessage.fromMap(doc.data(), doc.id)).toList();
    });
  }

  @override
  Future<void> sendMessage(String chatRoomId, ChatMessage message) async {
    final batch = _firestore.batch();
    
    // Add the message to the subcollection
    final messageRef = _firestore.collection('chats').doc(chatRoomId).collection('messages').doc();
    batch.set(messageRef, message.toMap());

    // Update the parent chat room with the last message and timestamp
    final chatRef = _firestore.collection('chats').doc(chatRoomId);
    
    // Read the current chat room to increment unread counts
    final chatDoc = await chatRef.get();
    if (chatDoc.exists) {
       final participants = List<String>.from(chatDoc['participants'] ?? []);
       final unreadCount = Map<String, int>.from(chatDoc['unread_count'] ?? {});
       
       for (final participant in participants) {
          if (participant != message.senderId) {
             unreadCount[participant] = (unreadCount[participant] ?? 0) + 1;
          }
       }
       
       batch.update(chatRef, {
         'last_message': {
           'text': message.content,
           'sender_name': message.senderName,
           'timestamp': FieldValue.serverTimestamp(),
         },
         'updated_at': FieldValue.serverTimestamp(),
         'unread_count': unreadCount,
       });
    }

    await batch.commit();
  }

  @override
  Future<void> markMessagesAsRead(String chatRoomId, String userId) async {
    final chatRef = _firestore.collection('chats').doc(chatRoomId);
    final chatDoc = await chatRef.get();
    
    if (chatDoc.exists) {
       final unreadCount = Map<String, int>.from(chatDoc['unread_count'] ?? {});
       if ((unreadCount[userId] ?? 0) > 0) {
          unreadCount[userId] = 0;
          await chatRef.update({
             'unread_count': unreadCount,
          });
       }
    }
  }

  @override
  Future<String> uploadChatMedia(String chatRoomId, String filePath, String fileName) async {
    return await _storageRepository.uploadFile(
      file: File(filePath),
      path: 'chats/$chatRoomId/$fileName',
      bucket: 'primal_assets',
    );
  }
}


