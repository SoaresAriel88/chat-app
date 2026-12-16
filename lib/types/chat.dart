class User {
  final String id;
  final String tenantId;
  final String name;
  final String? status;

  User({
    required this.id,
    required this.tenantId,
    required this.name,
    this.status,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      tenantId: (json['tenantId'] ?? json['tenant_id'] ?? '').toString(),
      name: (json['name'] ?? json['username'] ?? 'Usuário').toString(),
      status: json['status']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {'id': id, 'tenantId': tenantId, 'name': name, 'status': status};
  }
}

class Conversation {
  final String id;
  final String name;
  final String? description;
  final String tenantId;
  final int? unreadCount;
  final LastMessage? lastMessage;

  Conversation({
    required this.id,
    required this.name,
    this.description,
    required this.tenantId,
    this.unreadCount,
    this.lastMessage,
  });

  factory Conversation.fromJson(Map<String, dynamic> json) {
    return Conversation(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Conversa').toString(),
      description: json['description']?.toString(),
      tenantId: (json['tenantId'] ?? '').toString(),

      unreadCount: json['unreadCount'] is int
          ? json['unreadCount']
          : int.tryParse(json['unreadCount']?.toString() ?? ''),

      lastMessage: json['lastMessage'] != null
          ? LastMessage.fromJson(json['lastMessage'])
          : null,
    );
  }
}

class LastMessage {
  final String content;
  final String createdAt;
  final String authorName;

  LastMessage({
    required this.content,
    required this.createdAt,
    required this.authorName,
  });

  factory LastMessage.fromJson(Map<String, dynamic> json) {
    return LastMessage(
      content: json['content']?.toString() ?? '',
      createdAt: json['createdAt']?.toString() ?? '',
      authorName: json['authorName']?.toString() ?? '',
    );
  }
}

class Message {
  final String id;
  final String tenantId;
  final String conversationId;
  final String authorId;
  final String type;
  final String? content;
  final String? fileUrl;
  final String? fileName;
  final String? mimeType;
  final int? fileSize;
  final int? audioDuration;
  final String createdAt;
  final User? author;

  Message({
    required this.id,
    required this.tenantId,
    required this.conversationId,
    required this.authorId,
    required this.type,
    this.content,
    this.fileUrl,
    this.fileName,
    this.mimeType,
    this.fileSize,
    this.audioDuration,
    required this.createdAt,
    this.author,
  });

  factory Message.fromJson(Map<String, dynamic> json) {
    return Message(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      tenantId: (json['tenantId'] ?? json['tenant_id'] ?? '').toString(),
      conversationId: (json['conversationId'] ?? json['conversation_id'] ?? '')
          .toString(),
      authorId:
          (json['authorId'] ??
                  json['author_id'] ??
                  json['senderId'] ??
                  json['userId'] ??
                  '')
              .toString(),
      type: (json['type'] ?? 'TEXT').toString(),
      content: json['content']?.toString(),
      fileUrl: json['fileUrl']?.toString(),
      fileName: json['fileName']?.toString(),
      mimeType: json['mimeType']?.toString(),
      fileSize: json['fileSize'] is int
          ? json['fileSize'] as int
          : int.tryParse(json['fileSize']?.toString() ?? ''),
      audioDuration: json['audioDuration'] is int
          ? json['audioDuration'] as int
          : int.tryParse(json['audioDuration']?.toString() ?? ''),
      createdAt:
          (json['createdAt'] ??
                  json['created_at'] ??
                  DateTime.now().toIso8601String())
              .toString(),
      author: json['author'] != null
          ? User.fromJson(json['author'] as Map<String, dynamic>)
          : (json['user'] != null
                ? User.fromJson(json['user'] as Map<String, dynamic>)
                : null),
    );
  }
}

/// Representa um arquivo escolhido no dispositivo (imagem, documento ou áudio
/// gravado) antes do upload. Vive aqui — não em message_input.dart — porque
/// tanto a UI quanto o ChatProvider precisam dele, e provider não deve
/// depender de widget.
class MobileFile {
  final String uri;
  final String name;
  final String type;

  MobileFile({required this.uri, required this.name, required this.type});
}
