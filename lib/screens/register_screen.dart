
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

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
    _nameController.dispose();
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
      debugPrint(error.toString());
      setState(() {
        _errorMessage = 'Não foi possível carregar as empresas.';
      });
    }
  }

  Future<void> _handleRegisterSubmit() async {
    setState(() {
      _errorMessage = '';
    });

    if (_tenantSlug == null || _tenantSlug!.isEmpty) {
      setState(() {
        _errorMessage = 'Selecione uma empresa.';
      });
      return;
    }

    if (_nameController.text.trim().isEmpty || 
        _emailController.text.trim().isEmpty || 
        _passwordController.text.isEmpty) {
      setState(() {
        _errorMessage = 'Preencha todos os campos.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      await ApiClient.api.post('/users/register', data: {
        'name': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
        'tenantSlug': _tenantSlug,
      });
    
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('verificationEmail', _emailController.text.trim());
      await prefs.setString('verificationTenantSlug', _tenantSlug!);
    
      if (!mounted) return;

      Navigator.pushNamed(context, '/verify-email');
    } catch (error) {
      debugPrint(error.toString());
      setState(() {
        _errorMessage = 'Não foi possível criar sua conta.';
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
                  'Cadastro',
                  style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Crie sua conta para acessar o chat real-time.',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
                const SizedBox(height: 24),

                // Seletor Dropdown de Empresa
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

                // Campo Nome
                const Text('Nome', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _nameController,
                  keyboardType: TextInputType.text,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('Seu nome'),
                ),
                const SizedBox(height: 16),

                // Campo E-mail
                const Text('Email', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('seuemail@gmail.com'),
                ),
                const SizedBox(height: 16),

                // Campo Senha
                const Text('Senha', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _passwordController,
                  obscureText: true,
                  style: const TextStyle(color: Colors.white),
                  decoration: _inputDecoration('Mínimo de 6 caracteres'),
                ),
                const SizedBox(height: 24),

                if (_errorMessage.isNotEmpty) ...[
                  Text(_errorMessage, style: const TextStyle(color: Color(0xFFF87171), fontSize: 14)),
                  const SizedBox(height: 16),
                ],

                // Botão Submit
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isLoading ? null : _handleRegisterSubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      disabledBackgroundColor: const Color(0xFF1F2937),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isLoading
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Criar conta', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 16),

                // Link Voltar para o Login
                Center(
                  child: TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/login'),
                    child: const Text('Já tem uma conta? Entrar', style: TextStyle(color: Color(0xFF60A5FA))),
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
