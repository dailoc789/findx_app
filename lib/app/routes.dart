import 'package:duan_demo/features/auth/pre/home_screen.dart';
import 'package:duan_demo/features/auth/pre/login_screen.dart';
import 'package:duan_demo/features/auth/pre/register.dart';
import 'package:flutter/material.dart';


class AppRoutes {
  static const String login = '/login';
  static const String register = '/register';
  static const String home = '/home';

  static Map<String, WidgetBuilder> get routes => {
        login: (_) => const LoginScreen(),
        register: (_) => const RegisterScreen(),
        home: (_) => const HomeScreen(),
      };
}