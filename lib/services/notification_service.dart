import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';

import '../services/api_client.dart';
import '../services/local_notification_service.dart';


class NotificationService {

  static final FirebaseMessaging _messaging =
      FirebaseMessaging.instance;


  static Future<void> initialize() async {

    await _requestPermission();

    _listenMessages();

    await _saveToken();

    _listenTokenRefresh();

  }


  static Future<void> _requestPermission() async {

    final settings =
        await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );


    debugPrint(
      'Permissão de notificação: ${settings.authorizationStatus}',
    );

  }



  static Future<void> _saveToken() async {

    final token = await _messaging.getToken();


    if (token == null) {

      debugPrint(
        '❌ Não foi possível gerar o FCM Token',
      );

      return;
    }


    try {

      await ApiClient.saveDeviceToken(token);


      debugPrint(
        '✅ FCM Token enviado: $token',
      );


    } catch (e) {

      debugPrint(
        '❌ Erro ao enviar FCM Token: $e',
      );

    }

  }



  static void _listenTokenRefresh() {

    _messaging.onTokenRefresh.listen(
      (newToken) async {

        debugPrint(
          '🔄 Token FCM atualizado: $newToken',
        );


        try {

          await ApiClient.saveDeviceToken(
            newToken,
          );


          debugPrint(
            '✅ Novo token enviado para backend',
          );


        } catch(e){

          debugPrint(
            '❌ Erro ao atualizar token: $e',
          );

        }

      },
    );

  }



  static void _listenMessages() {


    FirebaseMessaging.onMessage.listen(
      (RemoteMessage message) async {


        debugPrint('======================');
        debugPrint('🔔 PUSH RECEBIDO');
        debugPrint(
          'Título: ${message.notification?.title}',
        );
        debugPrint(
          'Corpo: ${message.notification?.body}',
        );
        debugPrint(
          'Dados: ${message.data}',
        );
        debugPrint('======================');



        await LocalNotificationService.showNotification(

          title:
              message.notification?.title ??
              'Nova mensagem',


          body:
              message.notification?.body ??
              '',

        );


      },
    );


  }

}