import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/api_client.dart';
import '../hooks/chat_provider.dart';
import '../utils/current_user_helper.dart';
import '../types/chat.dart';
import 'dart:convert';
import '../services/notification_service.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  Map<String, dynamic> _decodeJwtPayload(String token) {
    try {
      final parts = token.split('.');
      if (parts.length != 3) return {};
      final payload = base64Url.normalize(parts[1]);
      final decoded = utf8.decode(base64Url.decode(payload));
      return jsonDecode(decoded) as Map<String, dynamic>;
    } catch (e) {
      debugPrint('⚠️ Erro ao decodificar JWT: $e');
      return {};
    }
  }

  String? _tenantSlug;
  List<dynamic> _tenants = [];

  bool _isLoading = false;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _loadTenants();
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _loadTenants() async {
    try {
      final response = await ApiClient.api.get(
        '/tenants',
        queryParameters: {'_': DateTime.now().millisecondsSinceEpoch},
      );
      final data = response.data as List;

      setState(() {
        _tenants = data;
        if (_tenants.isNotEmpty) {
          _tenantSlug = _tenants[0]['slug'] as String;
        }
      });
    } catch (error) {
      debugPrint('ERRO AO CARREGAR TENANTS: $error');

      setState(() {
        _errorMessage = error.toString();
      });
    }
  }

  Future<void> _handleLoginSubmit() async {
    setState(() {
      _errorMessage = '';
    });

    if (_tenantSlug == null || _tenantSlug!.isEmpty) {
      setState(() {
        _errorMessage = 'Selecione uma empresa.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await ApiClient.api.post(
        '/auth/login',
        data: {
          'email': _emailController.text.trim(),
          'password': _passwordController.text,
          'tenantSlug': _tenantSlug,
        },
      );

      debugPrint('DEBUG LOGIN >> response.data completo: ${response.data}');

      // 1. Pega o token retornado pela API
      final String token =
          (response.data['accessToken'] ?? response.data['token'] ?? '')
              .toString();

      if (token.isEmpty) {
        throw Exception('Token não retornado pelo servidor.');
      }

      // 2. O backend NÃO retorna um objeto "user" no login — só o JWT.
      // Os dados reais do usuário (id, email, tenantId) vêm decodificados das claims do token.
      final claims = _decodeJwtPayload(token);
      debugPrint('DEBUG LOGIN >> claims do JWT: $claims');

      // 3. Se algum dia o backend passar a incluir "user" na resposta, isso continua funcionando.
      final userRaw = response.data['user'] as Map<String, dynamic>? ?? {};

      // 4. Monta o mapa seguro: prioriza dados de "user" (se existir), cai para as claims do JWT.
      final Map<String, dynamic> safeUserMap = {
        'id': (userRaw['id'] ?? userRaw['userId'] ?? claims['sub'] ?? '0')
            .toString(),
        'name':
            (userRaw['name'] ??
                    userRaw['userName'] ??
                    (claims['email'] != null
                        ? claims['email'].toString().split('@').first
                        : 'Usuário'))
                .toString(),
        'tenantId':
            (userRaw['tenantId'] ??
                    userRaw['tenant_id'] ??
                    claims['tenantId'] ??
                    _tenantSlug ??
                    '')
                .toString(),
        'status': userRaw['status']?.toString(),
      };

      final secureUser = User.fromJson(safeUserMap);

      await CurrentUserHelper.saveCurrentUser(secureUser, token);

      if (!mounted) return;

      final chatProvider = Provider.of<ChatProvider>(context, listen: false);
      chatProvider.initChat();
      
      await NotificationService.initialize();

      Navigator.pushReplacementNamed(context, '/chat');
    } catch (error, stacktrace) {
      debugPrint("ERRO CRÍTICO NO FLUXO DE LOGIN: $error");
      debugPrint("STACKTRACE: $stacktrace");

      setState(() {
        _errorMessage = 'E-mail ou senha inválidos ou erro de conexão.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Container(
            constraints: const BoxConstraints(maxWidth: 400),
            padding: const EdgeInsets.all(32.0),
            decoration: BoxDecoration(
              color: const Color(0xFF111827),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Login',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Entre para acessar o chat real-time.',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
                const SizedBox(height: 24),

                const Text(
                  'Empresa',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  key: ValueKey(_tenants.length),
                  initialValue: _tenantSlug,
                  dropdownColor: const Color(0xFF020617),
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('Selecione uma empresa'),
                  items: _tenants.map<DropdownMenuItem<String>>((tenant) {
                    return DropdownMenuItem<String>(
                      value: tenant['slug'] as String,
                      child: Text(tenant['name'] as String),
                    );
                  }).toList(),
                  onChanged: (value) {
                    setState(() {
                      _tenantSlug = value;
                    });
                  },
                ),

                const SizedBox(height: 16),

                const Text(
                  'Email',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('seuemail@gmail.com'),
                ),
                const SizedBox(height: 16),

                const Text(
                  'Senha',
                  style: TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('Sua senha'),
                ),
                const SizedBox(height: 16),

                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/forgot-password'),
                    child: const Text(
                      'Esqueci minha senha',
                      style: TextStyle(color: Color(0xFF60A5FA)),
                    ),
                  ),
                ),
                const SizedBox(height: 8),

                if (_errorMessage.isNotEmpty) ...[
                  Text(
                    _errorMessage,
                    style: const TextStyle(
                      color: Color(0xFFF87171),
                      fontSize: 14,
                    ),
                  ),
                  const SizedBox(height: 16),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleLoginSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      disabledBackgroundColor: const Color(0xFF1F2937),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : const Text(
                            'Entrar',
                            style: TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                  ),
                ),
                const SizedBox(height: 16),

                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/register'),
                    child: const Text(
                      'Não tem uma conta? Cadastre-se',
                      style: TextStyle(color: Color(0xFF2563EB)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    return InputDecoration(
      hintText: hint,
      hintStyle: const TextStyle(color: Color(0xFF6B7280)),
      filled: true,
      fillColor: const Color(0xFF020617),
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      enabledBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF374151)),
        borderRadius: BorderRadius.circular(8),
      ),
      focusedBorder: OutlineInputBorder(
        borderSide: const BorderSide(color: Color(0xFF2563EB)),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}
