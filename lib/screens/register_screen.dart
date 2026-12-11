import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:university_services/core/api.dart';
import 'package:university_services/core/app_theme.dart';
import 'package:university_services/core/helpers.dart';
import 'package:university_services/core/widgets/primary_gradient_button.dart';
import 'package:university_services/widgets/university_mascot_widget.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({Key? key}) : super(key: key);

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _mascotKey = GlobalKey<UniversityMascotWidgetState>();
  final _nameController = TextEditingController();
  final _studentIdController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  Map<String, String> _fieldErrors = {};
  Timer? _cooldownTimer;
  int _cooldownSeconds = 0;

  @override
  void initState() {
    super.initState();
    // Greet the new student with a wave right after the screen builds
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _mascotKey.currentState?.wave();
    });
  }

  @override
  void dispose() {
    _cooldownTimer?.cancel();
    _nameController.dispose();
    _studentIdController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startCooldown(int seconds) {
    _cooldownTimer?.cancel();
    setState(() {
      _cooldownSeconds = seconds;
      _errorMessage =
          'تم تجاوز عدد المحاولات. حاول مرة أخرى بعد $_cooldownSeconds ثانية.';
    });
    _cooldownTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() {
        _cooldownSeconds--;
        if (_cooldownSeconds <= 0) {
          _cooldownSeconds = 0;
          _errorMessage = null;
          t.cancel();
        } else {
          _errorMessage =
              'تم تجاوز عدد المحاولات. حاول مرة أخرى بعد $_cooldownSeconds ثانية.';
        }
      });
    });
  }

  Future<void> _handleRegister() async {
    setState(() {
      _errorMessage = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    final fullName = _nameController.text.trim();
    final studentId = _studentIdController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final passwordConfirmation = _confirmPasswordController.text;

    setState(() {
      _isLoading = true;
    });

    try {
      final response = await Api.post(
        '/register',
        body: {
          'full_name': fullName,
          'student_id': studentId,
          'email': email,
          'password': password,
          'password_confirmation': passwordConfirmation,
        },
        auth: false,
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;

      if (response.statusCode == 201) {
        final data = Api.decode(response);
        final token = data['token'];
        if (token is String && token.isNotEmpty) {
          await Api.saveToken(token);
          if (!mounted) return;
          setState(() {
            _isLoading = false;
          });

          // Celebrate registration success briefly before navigating
          _mascotKey.currentState?.celebrate();
          await Future.delayed(const Duration(milliseconds: 400));

          if (!mounted) return;
          Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
          return;
        }

        setState(() {
          _errorMessage = messageForCode('server_error');
          _isLoading = false;
        });
        return;
      }

      final code = Api.errorCode(response);

      if (response.statusCode == 422) {
        final decoded = Api.decode(response);
        setState(() {
          _fieldErrors = fieldErrors(decoded);
          final hasFieldErrors =
              _fieldErrors.containsKey('full_name') ||
              _fieldErrors.containsKey('student_id') ||
              _fieldErrors.containsKey('email') ||
              _fieldErrors.containsKey('password');
          _errorMessage = hasFieldErrors
              ? null
              : messageForCode(code, fallback: decoded['message']?.toString());
          _isLoading = false;
        });
      } else if (response.statusCode == 429) {
        final seconds = Api.retryAfterSeconds(response);
        setState(() {
          _isLoading = false;
        });
        if (seconds != null && seconds > 0) {
          _startCooldown(seconds);
        } else {
          setState(() {
            _errorMessage = messageForCode(code);
          });
        }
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
        appBar: AppBar(
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            'إنشاء حساب جديد',
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontSize: 22),
          ),
          centerTitle: true,
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 24.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Animated University Mascot Header
                  Center(
                    child: SizedBox(
                      width: 130,
                      height: 130,
                      child: UniversityMascotWidget(
                        key: _mascotKey,
                        isThinking: _isLoading,
                        primaryColor: AppColors.surface,
                        secondaryColor: AppColors.primary,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'تسجيل طالب جديد',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'أدخل بياناتك الشخصية والأكاديمية لإنشاء حساب على النظام.',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 24),

                  // Full Name Field
                  TextFormField(
                    controller: _nameController,
                    textInputAction: TextInputAction.next,
                    style: Theme.of(context).textTheme.bodyLarge,
                    decoration: InputDecoration(
                      labelText: 'الاسم الكامل',
                      errorText: _fieldErrors['full_name'],
                      prefixIcon: const Icon(Icons.person_outline, size: 20),
                    ),
                    onChanged: (_) {
                      if (_fieldErrors.containsKey('full_name')) {
                        setState(() => _fieldErrors.remove('full_name'));
                      }
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'الرجاء إدخال الاسم الكامل';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Student ID Field
                  TextFormField(
                    controller: _studentIdController,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    style: Theme.of(context).textTheme.bodyLarge,
                    decoration: InputDecoration(
                      labelText: 'الرقم الجامعي',
                      errorText: _fieldErrors['student_id'],
                      prefixIcon: const Icon(Icons.badge_outlined, size: 20),
                    ),
                    onChanged: (_) {
                      if (_fieldErrors.containsKey('student_id')) {
                        setState(() => _fieldErrors.remove('student_id'));
                      }
                    },
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'الرجاء إدخال الرقم الجامعي';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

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
                    textInputAction: TextInputAction.next,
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

                  // Confirm Password Field
                  TextFormField(
                    controller: _confirmPasswordController,
                    obscureText: _obscureConfirmPassword,
                    textInputAction: TextInputAction.done,
                    style: Theme.of(context).textTheme.bodyLarge,
                    decoration: InputDecoration(
                      labelText: 'تأكيد كلمة المرور',
                      prefixIcon: const Icon(Icons.lock_outline, size: 20),
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscureConfirmPassword
                              ? Icons.visibility_off_outlined
                              : Icons.visibility_outlined,
                          size: 20,
                        ),
                        onPressed: () {
                          setState(() {
                            _obscureConfirmPassword = !_obscureConfirmPassword;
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
                      if (value != _passwordController.text) {
                        return 'كلمتا المرور غير متطابقتين';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // Error Banner
                  if (_errorMessage != null) ...[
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
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _errorMessage!,
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(
                                    color: Theme.of(context).colorScheme.error,
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Register Button
                  PrimaryGradientButton(
                    label: 'إنشاء الحساب',
                    icon: Icons.person_add_alt_1,
                    height: 52,
                    onPressed: (_isLoading || _cooldownSeconds > 0)
                        ? null
                        : _handleRegister,
                    isLoading: _isLoading,
                  ),
                  const SizedBox(height: 16),

                  // Back to Login
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'لديك حساب بالفعل؟',
                        style: Theme.of(context).textTheme.bodyMedium,
                      ),
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('تسجيل الدخول'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
