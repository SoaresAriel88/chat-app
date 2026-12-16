// lib/components/message_list.dart

import 'package:flutter/material.dart';
import '../types/chat.dart';
import './message_bubble.dart'; 

class MessageList extends StatelessWidget {
  final List<Message> messages;
  final bool isLoading;
  final String? typingUser;

  const MessageList({
    super.key,
    required this.messages,
    required this.isLoading,
    this.typingUser,
  });

  @override
  Widget build(BuildContext context) {
    // 1. TELA DE CARREGAMENTO (ActivityIndicator nativo do Flutter)
    if (isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(color: Color(0xFF2563EB)),
            SizedBox(height: 12),
            Text(
              'Carregando histórico da conversa...',
              style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
            ),
          ],
        ),
      );
    }

    // 2. TELA DE CHAT VAZIO
    if (messages.isEmpty && typingUser == null) {
      return Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.chat_outlined, size: 40, color: Color(0xFF4B5563)),
              const SizedBox(height: 12),
              const Text(
                'Nenhuma mensagem ainda',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              const Text(
                'Envie a primeira mensagem para testar o Socket.IO.',
                style: TextStyle(fontSize: 14, color: Color(0xFF9CA3AF)),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      children: [
        // FEED ROLÁVEL DE ALTO RENDIMENTO INVERTIDO
        Expanded(
          child: ListView.builder(
            // CORREÇÃO: Usa a lista 'messages' original diretamente. 
            // O 'reverse: true' já se encarrega de colocar o último item no rodapé da tela.
            itemCount: messages.length,
            reverse: true, 
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            itemBuilder: (context, index) {
              final message = messages[index];
              
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: MessageBubble(message: message),
              );
            },
          ),
        ),

        // INDICADOR DE DIGITANDO (Aparece na base fixa, logo acima da barra de input)
        if (typingUser != null)
          Align(
            alignment: Alignment.centerLeft,
            child: Container(
              margin: const EdgeInsets.only(left: 16, bottom: 8, top: 4),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0x801F2937), // Cinza translúcido
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$typingUser está digitando...',
                style: const TextStyle(color: Color(0xFF9CA3AF), fontSize: 13, fontStyle: FontStyle.italic),
              ),
            ),
          ),
      ],
    );
  }
}
