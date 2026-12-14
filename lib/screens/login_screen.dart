import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:university_services/core/api.dart';
import 'package:university_services/core/app_theme.dart';
import 'package:university_services/core/helpers.dart';
import 'package:university_services/core/widgets/primary_gradient_button.dart';
import 'package:university_services/widgets/university_mascot_widget.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({Key? key}) : super(key: key);

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mascotKey = GlobalKey<UniversityMascotWidgetState>();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;

  // 429 countdown (contract §7, §10): the action stays disabled until it ends.
  late final RetryCooldown _cooldown = RetryCooldown(onTick: () {
    if (mounted) setState(() {});
  });

  /// Banner text: the live 429 countdown wins over any other error.
  String? get _bannerMessage =>
      _cooldown.isActive ? retryAfterMessage(_cooldown.remaining) : _errorMessage;
  Map<String, String> _fieldErrors = {};

  @override
  void initState() {
    super.initState();
    // Greet the student with a wave right after the screen builds
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mascotKey.currentState?.wave();
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _cooldown.dispose();
    super.dispose();
  }

  Future<void> _handleLogin() async {
    setState(() {
      _errorMessage = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final email = _emailController.text.trim();
    final password = _passwordController.text;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await Api.post(
        '/login',
        body: {'email': email, 'password': password},
        auth: false,
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final token = data['token'];
        if (token is String && token.isNotEmpty) {
          await Api.saveToken(token);
          if (!mounted) return;
          setState(() {
            _isLoading = false;
          });

          // Celebrate login success briefly before navigating
          _mascotKey.currentState?.celebrate();
          await Future.delayed(const Duration(milliseconds: 400));

          if (!mounted) return;
          Navigator.pushReplacementNamed(context, '/home');
          return;
        } else {
          setState(() {
            _errorMessage = messageForCode('server_error');
            _isLoading = false;
          });
          return;
        }
      }

      final code = Api.errorCode(response);

      if (response.statusCode == 401) {
        setState(() {
          _errorMessage = messageForCode(code);
          _isLoading = false;
        });
      } else if (response.statusCode == 422) {
        final decoded = Api.decode(response);
        setState(() {
          _fieldErrors = fieldErrors(decoded);
          if (!_fieldErrors.containsKey('email') &&
              !_fieldErrors.containsKey('password')) {
            _errorMessage = messageForCode(
              code,
              fallback: decoded['message']?.toString(),
            );
          } else {
            _errorMessage = null;
          }
          _isLoading = false;
        });
      } else if (response.statusCode == 429) {
        // §10: disable the action and wait the Retry-After seconds.
        final started = _cooldown.start(Api.retryAfterSeconds(response));
        setState(() {
          _errorMessage = started ? null : messageForCode(code);
          _isLoading = false;
        });
      } else {
        setState(() {
          _errorMessage = response.statusCode >= 500
              ? messageForCode('server_error')
              : messageForCode(
                  code,
                  fallback: Api.decode(response)['message']?.toString(),
                );
          _isLoading = false;
        });
      }
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر الاتصال بالخادم. تأكد من أن الخادم يعمل.';
        _isLoading = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر الاتصال بالخادم. تأكد من أن الخادم يعمل.';
        _isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'تعذر الاتصال بالخادم. تأكد من أن الخادم يعمل.';
        _isLoading = false;
      });
    } finally {
      if (mounted && _isLoading) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 24.0,
                vertical: 24.0,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Animated University Mascot Header
                    Center(
                      child: SizedBox(
                        width: 150,
                        height: 150,
                        child: UniversityMascotWidget(
                          key: _mascotKey,
                          isThinking: _isLoading,
                          primaryColor: AppColors.surface,
                          secondaryColor: AppColors.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'مرحباً بك مجدداً',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.headlineMedium
                          ?.copyWith(fontSize: 26),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'تسجيل الدخول لمتابعة طلباتك الجامعية',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.bodyMedium,
                    ),
                    const SizedBox(height: 32),

                    // Email Field
                    TextFormField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      textInputAction: TextInputAction.next,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'البريد الإلكتروني',
                        errorText: _fieldErrors['email'],
                        prefixIcon: const Icon(Icons.email_outlined, size: 20),
                      ),
                      onChanged: (_) {
                        if (_fieldErrors.containsKey('email')) {
                          setState(() => _fieldErrors.remove('email'));
                        }
                      },
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'الرجاء إدخال البريد الإلكتروني';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Password Field
                    TextFormField(
                      controller: _passwordController,
                      obscureText: _obscurePassword,
                      textInputAction: TextInputAction.done,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور',
                        errorText: _fieldErrors['password'],
                        prefixIcon: const Icon(Icons.lock_outline, size: 20),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscurePassword
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                            size: 20,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscurePassword = !_obscurePassword;
                            });
                          },
                        ),
                      ),
                      onChanged: (_) {
                        if (_fieldErrors.containsKey('password')) {
                          setState(() => _fieldErrors.remove('password'));
                        }
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال كلمة المرور';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Error Banner
                    if (_bannerMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.error
                              .withValues(alpha: 0.08),
                          border: Border.fromBorderSide(AppBorders.outline),
                          borderRadius: BorderRadius.circular(AppRadius.card),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: Theme.of(context).colorScheme.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _bannerMessage!,
                                style: Theme.of(context).textTheme.bodyMedium
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .error,
                                    ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],

                    // Login Button
                    PrimaryGradientButton(
                      label: 'تسجيل الدخول',
                      icon: Icons.login,
                      height: 52,
                      onPressed: (_isLoading || _cooldown.isActive) ? null : _handleLogin,
                      isLoading: _isLoading,
                    ),
                    const SizedBox(height: 24),

                    // Register Link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'ليس لديك حساب؟',
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                        TextButton(
                          onPressed: () {
                            Navigator.pushNamed(context, '/register');
                          },
                          style: TextButton.styleFrom(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            minimumSize: Size.zero,
                            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          ),
                          child: const Text('إنشاء حساب جديد'),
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
