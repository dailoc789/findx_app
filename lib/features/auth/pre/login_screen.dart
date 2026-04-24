import 'package:duan_demo/app/routes.dart';
import 'package:duan_demo/features/auth/widgets/background.dart';
import 'package:duan_demo/features/auth/widgets/button.dart';
import 'package:duan_demo/features/auth/widgets/divider.dart';
import 'package:duan_demo/features/auth/widgets/input.dart';
import 'package:duan_demo/features/auth/widgets/logo.dart';
import 'package:duan_demo/features/auth/widgets/social_button.dart';
import 'package:flutter/material.dart';

import '../data/auth_service.dart';


class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  final AuthService _authService = AuthService();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _checkCurrentUser();
  }

  Future<void> _checkCurrentUser() async {
    final user = await _authService.getCurrentUser();
    if (!mounted) return;

    if (user != null) {
      Navigator.pushReplacementNamed(context, AppRoutes.home);
    }
  }

  bool _validate() {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();

    if (email.isEmpty) {
      _showMessage('Email không được để trống');
      return false;
    }

    if (!email.contains('@')) {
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

  Future<void> _handleLogin() async {
    if (!_validate()) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final result = await _authService.login(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      if (!mounted) return;

      _showMessage(result['message'] ?? 'Có lỗi xảy ra');

      if (result['success'] == true) {
        Navigator.pushReplacementNamed(context, AppRoutes.home);
      }
    } catch (e) {
      _showMessage('Đăng nhập thất bại');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  void dispose() {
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
                padding: const EdgeInsets.symmetric(
                  horizontal: 22,
                  vertical: 18,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 18),
                    const FindxLogo(),
                    const SizedBox(height: 18),
                    Text(
                      'Chào mừng bạn đến với FindX!',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: Colors.white.withOpacity(0.92),
                            fontWeight: FontWeight.w600,
                          ),
                    ),
                    const SizedBox(height: 22),
                    RoundedInput(
                      hintText: 'Email',
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                    ),
                    const SizedBox(height: 12),
                    RoundedInput(
                      hintText: 'Mật khẩu',
                      controller: _passwordController,
                      obscureText: true,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton(
                        onPressed: () {
                          _showMessage('Chức năng quên mật khẩu chưa triển khai');
                        },
                        style: TextButton.styleFrom(
                          foregroundColor: Colors.white.withOpacity(0.9),
                        ),
                        child: const Text('Quên mật khẩu?'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    PrimaryButton(
                      text: _isLoading ? 'Đang xử lý...' : 'Đăng Nhập',
                      onPressed: _isLoading ? () {} : _handleLogin,
                    ),
                    const SizedBox(height: 10),
                    PrimaryButton(
                      text: 'Đăng Ký',
                      isOutlined: true,
                      onPressed: () {
                        Navigator.pushNamed(context, AppRoutes.register);
                      },
                    ),
                    const SizedBox(height: 18),
                    const OrDivider(text: 'Hoặc tiếp tục với'),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: SocialButton(
                            label: 'Google',
                            onPressed: () {
                              _showMessage('Google login chưa triển khai');
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SocialButton(
                            label: 'Facebook',
                            onPressed: () {
                              _showMessage('Facebook login chưa triển khai');
                            },
                          ),
                        ),
                      ],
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
