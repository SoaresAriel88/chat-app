// lib/screens/chat_page_screen.dart

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ADICIONADO PARA O LOGOUT
import '../hooks/chat_provider.dart';
import '../services/api_client.dart'; // ADICIONADO PARA LIMPAR O INTERCEPTOR

// Importações dos seus futuros Widgets Customizados
import '../components/chat_header.dart';
import '../components/message_input.dart';
import '../components/message_list.dart';
import '../components/conversation_sidebar.dart';

class ChatPageScreen extends StatefulWidget {
  const ChatPageScreen({super.key});

  @override
  State<ChatPageScreen> createState() => _ChatPageScreenState();
}

class _ChatPageScreenState extends State<ChatPageScreen> {
  // Estado condicional simples para controlar o abrir/fechar da barra lateral de chats
  bool _isSidebarOpen = false;

  @override
  void initState() {
    super.initState();
    // Dispara a inicialização automática do Socket.IO e busca as conversas da API HTTP
    WidgetsBinding.instance.addPostFrameCallback((_) {
      Provider.of<ChatProvider>(context, listen: false).initChat();
    });
  }

  // LÓGICA DE LOGOUT ADICIONADA AQUI
  Future<void> _handleLogout() async {
    final prefs = await SharedPreferences.getInstance();

    // Apaga os dados salvos no celular do usuário
    await prefs.remove('accessToken');
    await prefs.remove('user');

    if (!mounted) return;

    // Reseta as configurações do cliente HTTP (injetando cabeçalho vazio)
    ApiClient.init();

    // Manda de volta para a tela de login limpando a pilha de navegação anterior
    Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
  }

  @override
  Widget build(BuildContext context) {
    // Escuta em tempo real as propriedades expostas pelo Provedor Central do Chat
    final chatProvider = Provider.of<ChatProvider>(context);
    // Pega as dimensões físicas da tela do dispositivo (largura) de forma responsiva
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: const Color(0xFF020617), // Cor de fundo consistente
      // SafeArea protege as bordas superiores (bateria) e inferiores (notch) do aparelho móvel
      body: SafeArea(
        child: Column(
          children: [
            // 1. BARRA SUPERIOR CUSTOMIZADA
            Container(
              height: 56,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: const BoxDecoration(
                color: Color(0xFF111827), // Fundo cinza escuro (#111827)
                border: Border(
                  bottom: BorderSide(color: Color(0xFF1F2937), width: 1),
                ),
              ),
              child: Row(
                children: [
                  // Botão Hambúrguer que altera o estado para deslizar a Sidebar
                  IconButton(
                    icon: const Icon(Icons.menu, color: Colors.white, size: 24),
                    onPressed: () {
                      setState(() {
                        _isSidebarOpen = !_isSidebarOpen;
                      });
                    },
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      chatProvider.activeConversation?.name ?? 'Chats',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  // BOTÃO DE LOGOUT ENCAIXADO NO CANTO DIREITO DA ROW SUPERIOR
                  IconButton(
                    icon: const Icon(
                      Icons.logout,
                      color: Color(0xFFF87171),
                      size: 22,
                    ), // Ícone vermelho suave
                    tooltip: 'Sair da Conta',
                    onPressed: _handleLogout,
                  ),
                ],
              ),
            ),

            // 2. CONTAINER CENTRAL DO FLUXO DO CHAT
            Expanded(
              child: Stack(
                children: [
                  // Painel Central Principal (Sempre ativo por baixo)
                  Column(
                    children: [
                      // Cabeçalho Interno da Conversa Ativa
                      ChatHeader(
                        conversation: chatProvider.activeConversation,
                        participants: chatProvider.onlineUsers,
                      ),

                      // Histórico Rolável de Balões de Mensagens em Tempo Real
                      Expanded(
                        child: MessageList(
                          messages: chatProvider.messages,
                          isLoading: chatProvider.isLoadingMessages,
                          typingUser: chatProvider.typingUser,
                        ),
                      ),

                      // Barra Inferior de Digitação, Microfone e Anexos
                      MessageInput(
                        disabled: chatProvider.activeConversation == null,
                        onSendMessage: chatProvider.sendMessage,
                        onTypingStart: chatProvider.startTyping,
                        onTypingStop: chatProvider.stopTyping,
                        onSelectAttachment: (file) async {
                          await chatProvider.sendAttachment(file);
                        },

                      ),
                    ],
                  ),

                  // 3. MENU LATERAL FLUTUANTE CUSTOMIZADO (SIDEBAR)
                  if (_isSidebarOpen) ...[
                    // Camada de Sombra e Toque para fechar ao clicar fora
                    Positioned.fill(
                      child: Row(
                        children: [
                          // Área Interna Ocupando 75% da Largura do Smartphone
                          Container(
                            width: screenWidth * 0.75,
                            height: double.infinity,
                            decoration: const BoxDecoration(
                              color: Color(
                                0xFF0F172A,
                              ), // Fundo azul escuro (#0f172a)
                              border: Border(
                                right: BorderSide(
                                  color: Color(0xFF1F2937),
                                  width: 1,
                                ),
                              ),
                            ),
                            child: ConversationSidebar(
                              conversations: chatProvider.conversations,
                              activeConversationId:
                                  chatProvider.activeConversation?.id,
                              isConnected: chatProvider.isConnected,
                              isUsingMockData: false,
                              onSelectConversation: (conversation) {
                                chatProvider.selectConversation(conversation);
                                setState(() {
                                  _isSidebarOpen =
                                      false; // Fecha a gaveta sozinho ao trocar de chat
                                });
                              },
                              onCreateConversation: (name) async {
                                final success = await chatProvider.createRoom(
                                  name,
                                );

                                if (!mounted) return;

                                if (success) {
                                  setState(() {
                                    _isSidebarOpen = false;
                                  });
                                } else {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Erro ao criar conversa'),
                                    ),
                                  );
                                }
                              },
                            ),
                          ),

                          // Lado Direito Transparente: Clicar aqui recolhe o menu
                          Expanded(
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _isSidebarOpen = false;
                                });
                              },
                              child: Container(
                                color: Colors.black.withValues(
                                  alpha: 0.4,
                                ), // Escurece o chat de fundo de forma elegante
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
