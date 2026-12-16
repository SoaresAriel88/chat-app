// lib/screens/verify_reset_password_screen.dart

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';

class VerifyResetPasswordScreen extends StatefulWidget {
  const VerifyResetPasswordScreen({super.key});

  @override
  State<VerifyResetPasswordScreen> createState() => _VerifyResetPasswordScreenState();
}

class _VerifyResetPasswordScreenState extends State<VerifyResetPasswordScreen> {
  final TextEditingController _otpController = TextEditingController();

  bool _isLoading = false;
  bool _isPageLoading = true;
  String _errorMessage = '';

  String? _email;
  String? _tenantSlug;

  @override
  void initState() {
    super.initState();
    _loadResetData();
  }

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _loadResetData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedEmail = prefs.getString('resetPasswordEmail');
      final storedSlug = prefs.getString('resetPasswordTenantSlug');

      if (storedEmail == null || storedSlug == null) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/forgot-password');
        return;
      }

      setState(() {
        _email = storedEmail;
        _tenantSlug = storedSlug;
        _isPageLoading = false;
      });
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/forgot-password');
    }
  }

  Future<void> _handleVerifySubmit() async {
    setState(() {
      _errorMessage = '';
    });

    if (_email == null || _tenantSlug == null) {
      setState(() {
        _errorMessage = 'Os dados da recuperação de senha não foram encontrados.';
      });
      return;
    }

    if (_otpController.text.trim().length != 6) {
      setState(() {
        _errorMessage = 'Digite o código de 6 números.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Faz a validação do OTP de redefinição de senha na API
      final response = await ApiClient.api.post('/auth/verify-reset-password-otp', data: {
        'email': _email,
        'tenantSlug': _tenantSlug,
        'resetPasswordOtp': _otpController.text.trim(),
      });

      final token = response.data['token'] as String;

      // Salva o token de redefinição para ser consumido na tela final
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('resetPasswordToken', token);

      if (!mounted) return;

      // Avança para a tela final de digitação da nova senha
      Navigator.pushNamed(context, '/reset-password');
    } catch (error) {
      debugPrint(error.toString());
      setState(() {
        _errorMessage = 'Código inválido, expirado ou bloqueado.';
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
                  'Verifique o código',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enviamos um código de recuperação para:',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  _email ?? '',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 24),

                const Text('Código de recuperação', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 12),
                
                // Input OTP Numérico Otimizado
                TextFormField(
                  controller: _otpController,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 24, letterSpacing: 8),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '000000',
                    hintStyle: const TextStyle(color: Color(0xFF374151), letterSpacing: 8),
                    filled: true,
                    fillColor: const Color(0xFF020617),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    enabledBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFF374151)), borderRadius: BorderRadius.circular(8)),
                    focusedBorder: OutlineInputBorder(borderSide: const BorderSide(color: Color(0xFF2563EB)), borderRadius: BorderRadius.circular(8)),
                  ),
                  onChanged: (value) {
                    final cleanValue = value.replaceAll(RegExp(r'\D'), '');
                    if (value != cleanValue) {
                      _otpController.text = cleanValue;
                      _otpController.selection = TextSelection.fromPosition(TextPosition(offset: cleanValue.length));
                    }
                  },
                ),
                const SizedBox(height: 24),

                if (_errorMessage.isNotEmpty) ...[
                  Text(_errorMessage, style: const TextStyle(color: Color(0xFFF87171), fontSize: 14)),
                  const SizedBox(height: 16),
                ],

                // Botão de Verificar Código
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleVerifySubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      disabledBackgroundColor: const Color(0xFF1F2937),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Verificar código', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
