import 'package:flutter/foundation.dart';
import 'package:socket_io_client/socket_io_client.dart' as io;
import 'package:shared_preferences/shared_preferences.dart';
import '../environment.dart';

class SocketClient {
  static io.Socket? _socket;

  static io.Socket get socket {
    if (_socket == null) {
      init();
    }
    return _socket!;
  }

  static void init() {
    _socket = io.io(
      Environment.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket']) 
          .disableAutoConnect()        
          .build(),
    );

    _setupListeners();
  }

  static void _setupListeners() {
    _socket?.onConnect((_) => debugPrint('🚀 Socket conectado com sucesso no Flutter!'));
    _socket?.onDisconnect((_) => debugPrint('❌ Socket desconectado!'));
    _socket?.onConnectError((data) => debugPrint('⚠️ Erro de conexão do Socket: $data'));
    _socket?.onError((data) => debugPrint('🚨 Erro crítico no Socket: $data'));
  }

  static Future<void> connectSocket() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('accessToken');

    if (token == null || token.isEmpty) {
      debugPrint("Abortando conexão do Socket: Token não encontrado.");
      return;
    }

    if (_socket != null) {
      _socket!.disconnect();
      _socket!.destroy(); 
    }

    debugPrint("Conectando Socket ao endereço: ${Environment.socketUrl}");

    _socket = io.io(
      Environment.socketUrl,
      io.OptionBuilder()
          .setTransports(['websocket'])
          .disableAutoConnect()
          .enableForceNew()   
          .disableMultiplex()   
          .setAuth({'token': token}) 
          .setExtraHeaders({
            'Authorization': 'Bearer $token', 
          })
          .build(),
    );

    _setupListeners();
    _socket!.connect();
  }

  static void disconnectSocket() {
    _socket?.disconnect();
  }
}
      