
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../types/chat.dart';

class CurrentUserHelper {
  static Future<void> saveCurrentUser(User user, String token) async {
    final prefs = await SharedPreferences.getInstance();
    
    String userJson = jsonEncode(user.toJson());
    
    await prefs.setString('user', userJson);
    await prefs.setString('accessToken', token);
  }

  static Future<User?> getCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    String? userJson = prefs.getString('user');

    if (userJson == null) return null;

    Map<String, dynamic> userMap = jsonDecode(userJson) as Map<String, dynamic>;
    return User.fromJson(userMap);
  }

  static Future<void> clearCurrentUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user');
    await prefs.remove('accessToken');
    await prefs.remove('tenantSlug');
  }
}
