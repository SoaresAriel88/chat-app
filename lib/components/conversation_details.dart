// lib/components/conversation_details.dart

import 'package:flutter/material.dart';
import '../types/chat.dart';
import 'avatar.dart';

class ConversationDetails extends StatelessWidget {
  final Conversation? conversation;
  final List<User> participants;

  const ConversationDetails({
    super.key,
    required this.conversation,
    required this.participants,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: const Color(0xFF0F172A), // Fundo azul escuro padrão
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            
            // CARD SUPERIOR: Perfil Geral da Sala
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Avatar(name: conversation?.name ?? 'Chat', status: 'online'),
                  const SizedBox(height: 12),
                  Text(
                    conversation?.name ?? 'Conversation',
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    conversation?.description ?? 'Informações rápidas da sala atual.',
                    style: const TextStyle(fontSize: 14, color: Color(0xFF9CA3AF)),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // CARD CENTRAL: Lista de Participantes
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Título da Seção com Ícone
                  const Row(
                    children: [
                      Icon(Icons.people_outline, size: 18, color: Color(0xFF9CA3AF)),
                      SizedBox(width: 8),
                      Text(
                        'Participantes',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Mapeamento dos Participantes (Substitui o .map com ListTile nativo)
                  ...participants.map((participant) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: ListTile(
                        contentPadding: EdgeInsets.zero, // Remove paddings internos desnecessários
                        leading: Avatar(name: participant.name, status: participant.status),
                        title: Text(
                          participant.name,
                          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        subtitle: Text(
                          participant.status ?? 'online',
                          style: const TextStyle(fontSize: 12, color: Color(0xFF9CA3AF)),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // CARD INFERIOR: Rodapé Informativo
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16.0),
              decoration: BoxDecoration(
                color: const Color(0xFF111827),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                children: [
                  Row(
                    children: [
                      Icon(Icons.shield_outlined, size: 18, color: Color(0xFF9CA3AF)),
                      SizedBox(width: 10),
                      Text('Mensagens salvas no histórico', style: TextStyle(fontSize: 14, color: Color(0xFF9CA3AF))),
                    ],
                  ),
                  SizedBox(height: 12),
                  Row(
                    children: [
                      Icon(Icons.notifications_none, size: 18, color: Color(0xFF9CA3AF)),
                      SizedBox(width: 10),
                      Text('Realtime via Socket.IO', style: TextStyle(fontSize: 14, color: Color(0xFF9CA3AF))),
                    ],
                  ),
                ],
              ),
            ),

          ],
        ),
      ),
    );
  }
}
