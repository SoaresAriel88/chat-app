
import 'dart:async'; 
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_client.dart';

class VerifyEmailScreen extends StatefulWidget {
  const VerifyEmailScreen({super.key});

  @override
  State<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends State<VerifyEmailScreen> {
  final TextEditingController _otpController = TextEditingController();
  
  int _secondsToResend = 60;
  Timer? _timer; 

  bool _isVerifying = false;
  bool _isResending = false;
  bool _isPageLoading = true;

  String _errorMessage = '';
  String _successMessage = '';

  String? _email;
  String? _tenantSlug;

  @override
  void initState() {
    super.initState();
    _loadVerificationData();
  }

  @override
  void dispose() {
    _timer?.cancel(); 
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _loadVerificationData() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final storedEmail = prefs.getString('verificationEmail');
      final storedSlug = prefs.getString('verificationTenantSlug');

      if (storedEmail == null || storedSlug == null) {
        if (!mounted) return;
        Navigator.pushReplacementNamed(context, '/register');
        return;
      }

      setState(() {
        _email = storedEmail;
        _tenantSlug = storedSlug;
        _isPageLoading = false;
      });

      _startTimer(); 
    } catch (e) {
      debugPrint(e.toString());
      if (!mounted) return;
      Navigator.pushReplacementNamed(context, '/register');
    }
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() {
      _secondsToResend = 60;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsToResend <= 1) {
        timer.cancel();
        setState(() {
          _secondsToResend = 0;
        });
      } else {
        setState(() {
          _secondsToResend--;
        });
      }
    });
  }

  Future<void> _handleVerifySubmit() async {
    setState(() {
      _errorMessage = '';
      _successMessage = '';
    });

    if (_email == null || _tenantSlug == null) {
      setState(() {
        _errorMessage = 'Os dados da verificação não foram encontrados.';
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
      _isVerifying = true;
    });

    try {
      await ApiClient.api.post('/users/verify-otp', data: {
        'email': _email,
        'otpCode': _otpController.text.trim(),
        'tenantSlug': _tenantSlug,
      });

      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('verificationEmail');
      await prefs.remove('verificationTenantSlug');

      if (!mounted) return;

      Navigator.pushNamedAndRemoveUntil(context, '/login', (route) => false);
    } catch (error) {
      debugPrint(error.toString());
      setState(() {
        _errorMessage = 'Código inválido, expirado ou bloqueado.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isVerifying = false;
        });
      }
    }
  }

  Future<void> _handleResendOtp() async {
    if (_email == null || _tenantSlug == null || _secondsToResend > 0) return;

    setState(() {
      _errorMessage = '';
      _successMessage = '';
      _isResending = true;
    });

    try {
      await ApiClient.api.post('/users/resend-otp', data: {
        'email': _email,
        'tenantSlug': _tenantSlug,
      });

      _startTimer(); 
      setState(() {
        _successMessage = 'Um novo código foi enviado para seu e-mail.';
      });
    } catch (error) {
      debugPrint(error.toString());
      setState(() {
        _errorMessage = 'Não foi possível reenviar o código agora.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isResending = false;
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
                  'Verifique seu e-mail',
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                const Text(
                  'Enviamos um código de 6 números para:',
                  style: TextStyle(color: Color(0xFF9CA3AF), fontSize: 14),
                ),
                const SizedBox(height: 6),
                Text(
                  _email ?? '',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
                ),
                const SizedBox(height: 24),

                const Text('Código de verificação', style: TextStyle(color: Colors.white, fontSize: 16)),
                const SizedBox(height: 12),
                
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
                if (_successMessage.isNotEmpty) ...[
                  Text(_successMessage, style: const TextStyle(color: Color(0xFF4ADE80), fontSize: 14)),
                  const SizedBox(height: 16),
                ],

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: _isVerifying ? null : _handleVerifySubmit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      disabledBackgroundColor: const Color(0xFF1F2937),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isVerifying
                        ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Text('Verificar código', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: (_secondsToResend > 0 || _isResending) ? null : _handleResendOtp,
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(color: Color(0xFF374151)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    ),
                    child: _isResending
                        ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Color(0xFF60A5FA), strokeWidth: 2))
                        : Text(
                            _secondsToResend > 0
                                ? 'Reenviar código em ${_secondsToResend}s'
                                : 'Reenviar código',
                            style: TextStyle(
                              color: _secondsToResend > 0 ? const Color(0xFF6B7280) : const Color(0xFF60A5FA),
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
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
}
