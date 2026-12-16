import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

import '../environment.dart';

class ApiClient {
  static final Dio api = Dio(
    BaseOptions(
      baseUrl: Environment.apiUrl,
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  static void init() {
    api.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final prefs = await SharedPreferences.getInstance();
          final token = prefs.getString('accessToken');

          if (token != null &&
              !options.headers.containsKey('Authorization')) {
            options.headers['Authorization'] = 'Bearer $token';
          }

          return handler.next(options);
        },

        onError: (DioException error, handler) async {
          if (error.response?.statusCode == 401) {
            final prefs = await SharedPreferences.getInstance();

            await prefs.remove('accessToken');
            await prefs.remove('user');

            debugPrint("Sessão expirada no Flutter!");
          }

          return handler.next(error);
        },
      ),
    );
  }

  static Future<void> saveDeviceToken(String token) async {
    await api.post(
      '/users/device-token',
      data: {
        'token': token,
        'platform': 'android',
      },
    );
  }
}