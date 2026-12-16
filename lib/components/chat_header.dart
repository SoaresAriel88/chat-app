// lib/components/chat_header.dart

import 'package:flutter/material.dart';
import '../types/chat.dart';
import 'avatar.dart';

class ChatHeader extends StatelessWidget {
  final Conversation? conversation;
  final List<User> participants;

  const ChatHeader({
    super.key,
    required this.conversation,
    required this.participants,
  });

  @override
  Widget build(BuildContext context) {
    // Caso não haja nenhuma conversa selecionada ainda (Tela vazia inicial)
    if (conversation == null) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: const BoxDecoration(
          color: Color(0xFF111827),
          border: Border(
            bottom: BorderSide(color: Color(0xFF1F2937), width: 1),
          ),
        ),
        child: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Selecione uma conversa',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
            ),
            SizedBox(height: 2),
            Text(
              'Escolha uma conversa para começar.',
              style: TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: const BoxDecoration(
        color: Color(0xFF111827), // Mesma cor escura do cabeçalho web/mobile
        border: Border(
          bottom: BorderSide(color: Color(0xFF1F2937), width: 1),
        ),
      ),
      child: Row(
        children: [
          
          // Grupo do Avatar e Nome da Conversa (Usa o componente Avatar que criamos)
          Avatar(name: conversation!.name, status: 'online'),
          const SizedBox(width: 12),
          
          // Expanded garante que os textos ocupem o espaço do centro sem empurrar os botões para fora
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  conversation!.name,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis, // Adiciona o corte elegante com ... se o nome for gigante
                ),
                const SizedBox(height: 2),
                Text(
                  '${participants.length} participante(s) · ID: ${conversation!.id}',
                  style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),

          // Ícones de Ação da Conversa (Substitui os botões com ícones do Lucide)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                icon: const Icon(Icons.phone, size: 18, color: Color(0xFF9CA3AF)),
                onPressed: () {}, // Ação futura de chamada de voz
                tooltip: 'Chamada',
              ),
              IconButton(
                icon: const Icon(Icons.videocam, size: 18, color: Color(0xFF9CA3AF)),
                onPressed: () {}, // Ação futura de chamada de vídeo
                tooltip: 'Vídeo',
              ),
              IconButton(
                icon: const Icon(Icons.info_outline, size: 18, color: Color(0xFF9CA3AF)),
                onPressed: () {}, // Ação de detalhes da sala
                tooltip: 'Informações',
              ),
            ],
          ),

        ],
      ),
    );
  }
}
