import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';
import 'package:dio/dio.dart';


class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _isPageLoading = true;
  String _errorMessage = '';

  String? _resetToken;

  @override
  void initState() {
    super.initState();
    _loadResetToken();
  }

  @override
  void dispose() {
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _loadResetToken() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('resetPasswordToken');
      
      if (token == null) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/forgot-password');
        return;
      }
      
      setState(() {
        _resetToken = token;
        _isPageLoading = false;
      });
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/forgot-password');
    }
  }

  Future<void> _handleResetSubmit() async {
    setState(() {
      _errorMessage = '';
    });

    if (_resetToken == null) {
      setState(() {
        _errorMessage = 'Token de recuperação não encontrado.';
      });
      return;
    }

    if (_passwordController.text.length < 6) {
      setState(() {
        _errorMessage = 'A nova senha deve ter pelo menos 6 caracteres.';
      });
      return;
    }

    if (_passwordController.text != _confirmPasswordController.text) {
      setState(() {
        _errorMessage = 'As senhas não são iguais.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Faz a alteração de senha enviando o token no corpo ou cabeçalho customizado
      await ApiClient.api.post(
        '/auth/reset-password',
        data: {
          'newPassword': _passwordController.text,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $_resetToken',
          },
        ),
      );

      // Limpa os caches e dados temporários de redefinição salvos no SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('resetPasswordToken');
      await prefs.remove('resetPasswordEmail');
      await prefs.remove('resetPasswordTenantSlug');

      if (!mounted) return;

      // NAVEGAÇÃO DE FECHAMENTO: Apaga todas as telas anteriores da pilha e manda pro Login
      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (error) {
      debugPrint('ERRO AO REDEFINIR SENHA: $error');
      setState(() {
        _errorMessage = 'Não foi possível redefinir a senha.';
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
    if (_isPageLoading) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(color: Color(0xFF2563EB)),
        ),
      );
    }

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
                  'Redefinir senha',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Digite e confirme sua nova senha.',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
                const SizedBox(height: 24),

                // Campo Nova Senha
                const Text('Nova senha', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('Mínimo de 6 caracteres'),
                ),
                const SizedBox(height: 16),

                // Campo Confirmar Senha
                const Text('Confirmar nova senha', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('Digite novamente'),
                ),
                const SizedBox(height: 24),

                if (_errorMessage.isNotEmpty) ...[
                  Text(_errorMessage, style: const TextStyle(color: Color(0xFFF87171), fontSize: 14)),
                  const SizedBox(height: 16),
                ],

                // Botão de Submit
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleResetSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      disabledBackgroundColor: const Color(0xFF1F2937),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Alterar senha', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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
      enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFF374151)), borderRadius: BorderRadius.circular(8)),
      focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFF2563EB)), borderRadius: BorderRadius.circular(8)),
    );
  }
}
