import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'firebase_options.dart';

import 'services/api_client.dart';
import 'services/socket_client.dart';
import 'services/notification_service.dart';
import 'services/local_notification_service.dart';

import 'hooks/chat_provider.dart';

import 'screens/login_screen.dart';
import 'screens/register_screen.dart';
import 'screens/verify_email_screen.dart';
import 'screens/forgot_password_screen.dart';
import 'screens/verify_reset_password_screen.dart';
import 'screens/reset_password_screen.dart';
import 'screens/chat_page_screen.dart';


Future<void> firebaseMessagingBackgroundHandler(
    RemoteMessage message,
) async {

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  print('📩 Mensagem recebida em background');
  print('Título: ${message.notification?.title}');
  print('Corpo: ${message.notification?.body}');
}


void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );


  FirebaseMessaging.onBackgroundMessage(
    firebaseMessagingBackgroundHandler,
  );


await LocalNotificationService.initialize();

ApiClient.init();

await NotificationService.initialize();

SocketClient.init();


  final prefs = await SharedPreferences.getInstance();

  final String? token =
      prefs.getString('accessToken');


  runApp(
    ChangeNotifierProvider(
      create: (_) => ChatProvider(),
      child: MyApp(
        initialRoute:
            token != null
                ? '/chat'
                : '/login',
      ),
    ),
  );
}


class MyApp extends StatelessWidget {

  final String initialRoute;

  const MyApp({
    super.key,
    required this.initialRoute,
  });


  @override
  Widget build(BuildContext context) {

    return MaterialApp(
      title: 'Chat Real-Time',
      debugShowCheckedModeBanner: false,

      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0F172A),
      ),

      initialRoute: initialRoute,

      routes: {

        '/login': (context) => const LoginScreen(),

        '/register': (context) => const RegisterScreen(),

        '/verify-email': (context) =>
            const VerifyEmailScreen(),

        '/forgot-password': (context) =>
            const ForgotPasswordScreen(),

        '/verify-reset-password': (context) =>
            const VerifyResetPasswordScreen(),

        '/reset-password': (context) =>
            const ResetPasswordScreen(),

        '/chat': (context) =>
            const ChatPageScreen(),

      },
    );
  }
}