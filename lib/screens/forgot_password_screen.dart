
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();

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
      debugPrint(error.toString());
      setState(() {
        _errorMessage = 'Não foi possível carregar as empresas.';
      });
    }
  }

  Future<void> _handleForgotSubmit() async {
    setState(() {
      _errorMessage = '';
    });

    if (_tenantSlug == null || _tenantSlug!.isEmpty) {
      setState(() {
        _errorMessage = 'Selecione uma empresa.';
      });
      return;
    }

    if (_emailController.text.trim().isEmpty) {
      setState(() {
        _errorMessage = 'Por favor, insira o seu e-mail.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await ApiClient.api.post('/auth/forgot-password', data: {
        'email': _emailController.text.trim(),
        'tenantSlug': _tenantSlug,
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('resetPasswordEmail', _emailController.text.trim());
      await prefs.setString('resetPasswordTenantSlug', _tenantSlug!);

      if (!mounted) return;

      Navigator.pushNamed(context, '/verify-reset-password');
    } catch (error) {
      debugPrint(error.toString());
      setState(() {
        _errorMessage =
            'Não foi possível enviar o código. Verifique o e-mail e a empresa.';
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
                  'Esqueci minha senha',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Informe seu e-mail para receber um código de recuperação.',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
                const SizedBox(height: 24),

                const Text('Empresa', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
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

                const Text('E-mail', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('seuemail@gmail.com'),
                ),
                const SizedBox(height: 24),

                if (_errorMessage.isNotEmpty) ...[
                  Text(_errorMessage, style: const TextStyle(color: Color(0xFFF87171), fontSize: 14)),
                  const SizedBox(height: 16),
                ],

                // Botão de Ação
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleForgotSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      disabledBackgroundColor: const Color(0xFF1F2937),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Enviar código', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 16),

                // Voltar para o Login
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/login'),
                    child: const Text('Lembrou sua senha? Voltar para o login', style: TextStyle(color: Color(0xFF60A5FA))),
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
