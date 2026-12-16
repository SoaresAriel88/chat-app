// lib/hooks/chat_provider.dart

import 'package:flutter/material.dart';
import '../types/chat.dart';
import '../services/socket_client.dart';
import '../services/api_client.dart';
import '../services/chat_attachment_service.dart';
import '../utils/current_user_helper.dart';

class ChatProvider extends ChangeNotifier {
  final ChatAttachmentService _attachmentService = ChatAttachmentService();
  bool _initialized = false;

  User? _currentUser;
  List<Conversation> _conversations = [];
  Conversation? _activeConversation;
  List<Message> _messages = [];
  List<User> _onlineUsers = [];
  bool _isConnected = false;
  bool _isLoadingMessages = false;
  bool _isUploadingAttachment = false;
  String? _typingUser;

  User? get currentUser => _currentUser;
  List<Conversation> get conversations => _conversations;
  Conversation? get activeConversation => _activeConversation;
  List<Message> get messages => _messages;
  List<User> get onlineUsers => _onlineUsers;
  bool get isConnected => _isConnected;
  bool get isLoadingMessages => _isLoadingMessages;
  bool get isUploadingAttachment => _isUploadingAttachment;
  String? get typingUser => _typingUser;

  String _normalizeId(String? id) => (id ?? '').trim().toLowerCase();

  void initChat() async {
    if (_initialized) {
      debugPrint('⚠️ ChatProvider já inicializado');
      return;
    }

    _initialized = true;

    _currentUser = await CurrentUserHelper.getCurrentUser();

    ApiClient.init();

    await SocketClient.connectSocket();

    _isConnected = SocketClient.socket.connected;

    SocketClient.socket.on('connect', (_) {
      debugPrint('🚀 Socket conectado. ID: ${SocketClient.socket.id}');

      _isConnected = true;
      notifyListeners();
    });

    SocketClient.socket.on('disconnect', (_) {
      _isConnected = false;
      _onlineUsers = [];
      _typingUser = null;
      notifyListeners();
    });
    int messageEventCount = 0;
    void onMessageReceived(dynamic data) {
      messageEventCount++;

      debugPrint('📥 EVENTO chat:new_message recebido ${messageEventCount}x');
      debugPrint('📥 Mensagem recebida via Socket: $data');

      try {
        final Map<String, dynamic> messageMap = data is Map<String, dynamic>
            ? data
            : Map<String, dynamic>.from(data);

        final newMessage = Message.fromJson(messageMap);

        /*
      Atualiza a sidebar SEM depender da conversa aberta.
      Isso é o que faz aparecer:
      
      Sala Geral
      "Olá tudo bem?"
      🔴 1
    */

        final conversationIndex = _conversations.indexWhere(
          (conversation) => conversation.id == newMessage.conversationId,
        );

        if (conversationIndex != -1) {
          final oldConversation = _conversations[conversationIndex];

          final isCurrentConversation =
              _activeConversation?.id == newMessage.conversationId;

          _conversations[conversationIndex] = Conversation(
            id: oldConversation.id,
            name: oldConversation.name,
            tenantId: oldConversation.tenantId,

            description: newMessage.content,

            unreadCount: isCurrentConversation
                ? 0
                : (oldConversation.unreadCount ?? 0) + 1,

            lastMessage: LastMessage(
              content: newMessage.content ?? '',
              createdAt: newMessage.createdAt,
              authorName: newMessage.author?.name ?? 'Usuário',
            ),
          );

          // move conversa para cima igual WhatsApp
          final updatedConversation = _conversations.removeAt(
            conversationIndex,
          );

          _conversations.insert(0, updatedConversation);
        }

        // Se não é a conversa aberta, não coloca na tela atual
        if (_activeConversation != null &&
            newMessage.conversationId != _activeConversation!.id) {
          notifyListeners();
          return;
        }

        if (_normalizeId(newMessage.authorId) ==
            _normalizeId(_currentUser?.id)) {
          final tempIndex = _messages.indexWhere(
            (msg) =>
                msg.id.startsWith('temp-') && msg.content == newMessage.content,
          );

          if (tempIndex != -1) {
            _messages[tempIndex] = newMessage;
            notifyListeners();
            return;
          }
        }

        final alreadyExists = _messages.any((msg) => msg.id == newMessage.id);

        if (!alreadyExists) {
          _messages.insert(0, newMessage);
        }

        notifyListeners();
      } catch (e) {
        debugPrint('⚠️ Erro ao converter mensagem em tempo real: $e');
      }
    }

    SocketClient.socket.on('chat:new_message', onMessageReceived);
    SocketClient.socket.on('chat:message', onMessageReceived);
    SocketClient.socket.on('message', onMessageReceived);

    SocketClient.socket.on('chat:online_users', (data) {
      debugPrint('USUÁRIOS ONLINE RECEBIDOS: $data');
      try {
        final payload = data as Map<String, dynamic>;
        if (_activeConversation != null &&
            payload['room'] == _activeConversation!.id) {
          final rawUsers = payload['users'] ?? payload['data'] ?? [];
          final usersList = (rawUsers as List)
              .map((u) => User.fromJson(u as Map<String, dynamic>))
              .toList();
          _onlineUsers = usersList;
          notifyListeners();
        }
      } catch (e) {
        debugPrint('⚠️ Erro ao parsear lista de usuários online: $e');
      }
    });

    // NOVO: sala criada por qualquer usuário do tenant (via HTTP POST /conversations
    // ou via socket chat:create_room) chega aqui em tempo real, pois todo socket
    // autenticado entra automaticamente na room `tenant:${tenantId}` no connect.
    SocketClient.socket.on('chat:room_created', (data) {
      debugPrint('🏠 Nova sala criada recebida via Socket: $data');
      try {
        final payload = data as Map<String, dynamic>;
        final newRoom = Conversation.fromJson(payload);

        final alreadyExists = _conversations.any((c) => c.id == newRoom.id);
        if (!alreadyExists) {
          _conversations.insert(0, newRoom);
          notifyListeners();
        }
      } catch (e) {
        debugPrint('⚠️ Erro ao processar sala criada via Socket: $e');
      }
    });

    SocketClient.socket.on('chat:user_typing', (data) {
      try {
        final payload = data as Map<String, dynamic>;
        if (_activeConversation != null &&
            payload['room'] == _activeConversation!.id) {
          _typingUser = payload['authorName'] ?? payload['author'] ?? 'Alguém';
          notifyListeners();
        }
      } catch (_) {}
    });

    SocketClient.socket.on('chat:user_stop_typing', (data) {
      try {
        final payload = data as Map<String, dynamic>;
        if (_activeConversation != null &&
            payload['room'] == _activeConversation!.id) {
          _typingUser = null;
          notifyListeners();
        }
      } catch (_) {}
    });

    await loadConversations();
  }

  Future<void> loadConversations() async {
    try {
      final response = await ApiClient.api.get('/conversations');
      List<dynamic> dataList = [];

      if (response.data is List) {
        dataList = response.data as List;
      } else if (response.data is Map && response.data['data'] != null) {
        dataList = response.data['data'] as List;
      }

      _conversations = dataList
          .map((c) => Conversation.fromJson(c as Map<String, dynamic>))
          .toList();

      if (_conversations.isNotEmpty && _activeConversation == null) {
        selectConversation(_conversations[0]);
      }
    } catch (e) {
      debugPrint('❌ Erro ao carregar conversas via HTTP: $e');
    }
    notifyListeners();
  }

  Future<void> selectConversation(Conversation conversation) async {
    if (_activeConversation != null &&
        _activeConversation!.id != conversation.id) {
      SocketClient.socket.emit('chat:leave_room', {
        'room': _activeConversation!.id,
      });
    }

    _activeConversation = conversation;
    final index = _conversations.indexWhere((c) => c.id == conversation.id);

    if (index != -1) {
      final old = _conversations[index];

      _conversations[index] = Conversation(
        id: old.id,
        name: old.name,
        tenantId: old.tenantId,
        description: old.description,
        lastMessage: old.lastMessage,
        unreadCount: 0,
      );
    }
    _typingUser = null;
    _onlineUsers = [];
    _isLoadingMessages = true;
    notifyListeners();

    SocketClient.socket.emit('chat:join_room', {'room': conversation.id});

    try {
      final response = await ApiClient.api.get(
        '/conversations/${conversation.id}/messages',
      );

      List<dynamic> dataList = [];
      if (response.data is List) {
        dataList = response.data as List;
      } else if (response.data is Map && response.data['messages'] != null) {
        dataList = response.data['messages'] as List;
      } else if (response.data is Map && response.data['data'] != null) {
        dataList = response.data['data'] as List;
      }

      final List<Message> loadedMessages = [];
      for (var m in dataList) {
        try {
          loadedMessages.add(Message.fromJson(m as Map<String, dynamic>));
        } catch (msgError) {
          debugPrint(
            "⚠️ Uma das mensagens do histórico falhou ao carregar (tipo inválido): $msgError. Payload: $m",
          );
        }
      }

      _messages = loadedMessages.reversed.toList();
    } catch (e) {
      debugPrint('❌ Erro ao carregar histórico HTTP: $e');
      _messages = [];
    } finally {
      _isLoadingMessages = false;
      notifyListeners();
    }
  }

  void sendMessage(String content) {
    if (_activeConversation == null || content.trim().isEmpty) return;

    final payload = {
      'room': _activeConversation!.id,
      'content': content.trim(),
      'type': 'TEXT',
    };

    SocketClient.socket.emit('chat:send_message', payload);

    final localMessage = Message(
      id: 'temp-${DateTime.now().microsecondsSinceEpoch}-${_messages.length}',
      tenantId: _currentUser?.tenantId ?? '',
      conversationId: _activeConversation!.id,
      authorId: _currentUser?.id ?? '0',
      type: 'TEXT',
      content: content.trim(),
      createdAt: DateTime.now().toIso8601String(),
      author: _currentUser,
    );

    _messages.insert(0, localMessage);
    notifyListeners();
  }

  /// Faz upload de imagem, arquivo ou áudio gravado para a conversa ativa.
  /// Não insere bolha local otimista: a mensagem definitiva chega pelo
  /// socket (chat:new_message), emitido pelo backend assim que o upload
  /// termina — mesmo caminho que já trata mensagens de texto de outros
  /// usuários, então reaproveita o dedup existente.
  Future<void> sendAttachment(MobileFile file) async {
    if (_activeConversation == null) return;

    _isUploadingAttachment = true;
    notifyListeners();

    try {
      await _attachmentService.uploadAttachment(
        conversationId: _activeConversation!.id,
        file: file,
      );
    } catch (e) {
      debugPrint('❌ Erro ao enviar anexo: $e');
      rethrow;
    } finally {
      _isUploadingAttachment = false;
      notifyListeners();
    }
  }

  /// Cria uma sala via HTTP. A propagação em tempo real para os outros
  /// usuários do tenant (e para este cliente também) acontece pelo listener
  /// 'chat:room_created' registrado em initChat — não inserimos aqui para
  /// não duplicar.
  Future<bool> createRoom(String name) async {
    final trimmedName = name.trim();
    if (trimmedName.isEmpty) return false;

    try {
      await ApiClient.api.post('/conversations', data: {'name': trimmedName});
      return true;
    } catch (e) {
      debugPrint('❌ Erro ao criar sala: $e');
      return false;
    }
  }

  void startTyping() {
    if (_activeConversation == null) return;
    SocketClient.socket.emit('chat:typing_start', {
      'room': _activeConversation!.id,
    });
  }

  void stopTyping() {
    if (_activeConversation == null) return;
    SocketClient.socket.emit('chat:typing_stop', {
      'room': _activeConversation!.id,
    });
  }

  void cleanProvider() {
    SocketClient.disconnectSocket();
    _currentUser = null;
    _conversations = [];
    _activeConversation = null;
    _messages = [];
    notifyListeners();
  }
}
