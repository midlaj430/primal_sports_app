import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'firebase_options.dart';
import 'presentation/widgets/auth_gate.dart';
import 'core/theme/app_theme.dart';

// Background message handler for FCM
@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  print("Handling a background message: \${message.messageId}");
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  await Supabase.initialize(
    url: 'https://btaufwfhwotyhedmhwvm.supabase.co',
    anonKey: 'eyJhbGciOiJIUzI1NiIsInR5cCI6IkpXVCJ9.eyJpc3MiOiJzdXBhYmFzZSIsInJlZiI6ImJ0YXVmd2Zod290eWhlZG1od3ZtIiwicm9sZSI6ImFub24iLCJpYXQiOjE3NzM2NTM5NTAsImV4cCI6MjA4OTIyOTk1MH0.2R4DROfBvqEhtwoaIm9w9dxl_NDcmA6YB6fhsgzGEk4',
  );
  
  // Set up background handler
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  
  if (kIsWeb) {
    // Workaround for Web Firestore Offline errors
    try {
       await FirebaseFirestore.instance.enableNetwork();
    } catch (e) {
       print("Error setting firestore settings: $e");
    }
  }

  // Request permissions for iOS
  await FirebaseMessaging.instance.requestPermission(
    alert: true,
    badge: true,
    sound: true,
  );

  runApp(
    const ProviderScope(
      child: PrimalSportsApp(),
    ),
  );
}

class PrimalSportsApp extends StatelessWidget {
  const PrimalSportsApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Primal Sports',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.darkTheme,
      home: const AuthGate(),
    );
  }
}
