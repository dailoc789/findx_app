import 'package:duan_demo/features/auth/widgets/background.dart';
import 'package:duan_demo/features/auth/widgets/button.dart';
import 'package:duan_demo/features/auth/widgets/input.dart';
import 'package:duan_demo/features/auth/widgets/logo.dart';
import 'package:flutter/material.dart';
import '../data/auth_service.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  final AuthService _authService = AuthService();
  bool _isLoading = false;

  bool _validate() {
    final name = _nameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (name.isEmpty) {
      _showMessage('Tên không được để trống');
      return false;
    }

    if (email.isEmpty || !email.contains('@')) {
      _showMessage('Email không hợp lệ');
      return false;
    }

    if (password.isEmpty) {
      _showMessage('Mật khẩu không được để trống');
      return false;
    }

    if (password.length < 6) {
      _showMessage('Mật khẩu phải từ 6 ký tự');
      return false;
    }

    return true;
  }

  Future<void> _handleRegister() async {
    if (!_validate()) return;

    setState(() => _isLoading = true);

    final result = await _authService.register(
      name: _nameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
    );

    setState(() => _isLoading = false);

    if (!mounted) return;

    _showMessage(result['message']);

    if (result['success'] == true) {
      Navigator.pop(context);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: FindxBackground(
        child: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 18),
                    const FindxLogo(),
                    const SizedBox(height: 18),
                    Text(
                      'Tạo tài khoản',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                    const SizedBox(height: 24),

                    RoundedInput(
                      hintText: 'Họ và tên',
                      controller: _nameController,
                    ),
                    const SizedBox(height: 12),

                    RoundedInput(
                      hintText: 'Email',
                      controller: _emailController,
                    ),
                    const SizedBox(height: 12),

                    RoundedInput(
                      hintText: 'Mật khẩu',
                      controller: _passwordController,
                      obscureText: true,
                    ),
                    const SizedBox(height: 18),

                    PrimaryButton(
                      text: _isLoading ? 'Đang xử lý...' : 'Tạo Tài Khoản',
                      onPressed: _isLoading ? () {} : _handleRegister,
                    ),
                    const SizedBox(height: 10),

                    PrimaryButton(
                      text: 'Quay Lại',
                      isOutlined: true,
                      onPressed: () {
                        Navigator.pop(context);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}