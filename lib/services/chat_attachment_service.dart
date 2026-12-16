import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:http_parser/http_parser.dart';

import '../types/chat.dart';
import 'api_client.dart';

class ChatAttachmentService {
  Future<Message> uploadAttachment({
    required String conversationId,
    required MobileFile file,
  }) async {
    final formData = FormData.fromMap({
      'file': await MultipartFile.fromFile(
        file.uri,
        filename: file.name,
        contentType: MediaType.parse(file.type),
      ),
    });

    final response = await ApiClient.api.post(
      '/chat/conversations/$conversationId/attachments',
      data: formData,
    );

    debugPrint('UPLOAD RESPONSE: ${response.data}');

    return Message.fromJson(response.data);
  }
}