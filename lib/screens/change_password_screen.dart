import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:university_services/core/api.dart';
import 'package:university_services/core/app_theme.dart';
import 'package:university_services/core/helpers.dart';
import 'package:university_services/core/widgets/primary_gradient_button.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscureCurrent = true;
  bool _obscureNew = true;
  bool _obscureConfirm = true;

  bool _isSaving = false;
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
    _currentPasswordController.addListener(_onCurrentPasswordChanged);
    _newPasswordController.addListener(_onNewPasswordChanged);
    _confirmPasswordController.addListener(_onConfirmPasswordChanged);
  }

  void _onCurrentPasswordChanged() {
    if (!mounted) return;
    setState(() {
      _fieldErrors = {..._fieldErrors}..remove('current_password');
    });
  }

  void _onNewPasswordChanged() {
    if (!mounted) return;
    setState(() {
      _fieldErrors = {..._fieldErrors}..remove('password');
    });
  }

  void _onConfirmPasswordChanged() {
    if (!mounted) return;
    setState(() {
      _fieldErrors = {..._fieldErrors}..remove('password_confirmation');
    });
  }

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    _cooldown.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges =>
      _currentPasswordController.text.isNotEmpty ||
      _newPasswordController.text.isNotEmpty ||
      _confirmPasswordController.text.isNotEmpty;

  Future<void> _handleUpdate() async {
    if (!mounted) return;

    setState(() {
      _errorMessage = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    try {
      final response = await Api.put(
        '/user/password',
        body: {
          'current_password': _currentPasswordController.text,
          'password': _newPasswordController.text,
          'password_confirmation': _confirmPasswordController.text,
        },
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 204) {
        await Api.clearToken();
        if (!mounted) return;
        setState(() => _isSaving = false);
        _showSuccessDialog();
        return;
      }

      final code = Api.errorCode(response);
      final data = Api.decode(response);

      if (response.statusCode == 422) {
        final errors = fieldErrors(data);
        setState(() {
          _fieldErrors = errors;
          if (!errors.containsKey('current_password') &&
              !errors.containsKey('password') &&
              !errors.containsKey('password_confirmation')) {
            _errorMessage = messageForCode(
              code,
              fallback: data['message']?.toString(),
            );
          }
          _isSaving = false;
        });
        return;
      }

      if (response.statusCode == 429) {
        // §10: disable the action and wait the Retry-After seconds.
        final started = _cooldown.start(Api.retryAfterSeconds(response));
        setState(() {
          _errorMessage = started ? null : messageForCode(code);
          _isSaving = false;
        });
        return;
      }

      setState(() {
        if (response.statusCode == 403) {
          _errorMessage = messageForCode(code);
        } else if (response.statusCode == 500) {
          _errorMessage = messageForCode(code);
        } else {
          _errorMessage = messageForCode(
            code,
            fallback: data['message']?.toString(),
          );
        }
        _isSaving = false;
      });
    } on SessionExpired {
      if (!mounted) return;
      setState(() => _isSaving = false);
      await Api.expireSession(context);
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'فشل الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
        _isSaving = false;
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'فشل الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
        _isSaving = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'فشل الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
        _isSaving = false;
      });
    }
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      barrierColor: AppColors.scrim,
      builder: (dialogContext) {
        return PopScope(
          canPop: false,
          child: Directionality(
            textDirection: TextDirection.rtl,
            child: Dialog(
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppRadius.xl),
              ),
              backgroundColor: AppColors.surface,
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // 72dp Green Success Circle
                    Container(
                      width: 72,
                      height: 72,
                      decoration: const BoxDecoration(
                        color: AppColors.success, // success solid
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.check,
                        color: AppColors.surface,
                        size: 36,
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Text(
                      'تم تحديث كلمة المرور',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'تم تغيير كلمة المرور الخاصة بك بنجاح. يمكنك الآن استخدامها عند تسجيل الدخول.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),
                    // OK Button
                    PrimaryGradientButton(
                      label: 'حسناً',
                      icon: Icons.check,
                      height: 52,
                      onPressed: () {
                        Navigator.of(dialogContext).pop();
                        if (!mounted) return;
                        Navigator.of(
                          context,
                        ).pushNamedAndRemoveUntil('/login', (route) => false);
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  void _showDiscardDialog() {
    showDialog(
      context: context,
      barrierColor: AppColors.scrim,
      builder: (context) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.xl),
            ),
            backgroundColor: AppColors.surface,
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'تغييرات غير محفوظة',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'لديك تغييرات غير محفوظة. هل أنت متأكد من رغبتك في المغادرة وتجاهلها؟',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: AppColors.surface,
                            borderRadius: BorderRadius.circular(AppRadius.sm),
                            border: Border.all(
                              color: AppColors.error,
                              width: 1,
                            ),
                          ),
                          child: Material(
                            color: Colors.transparent,
                            child: InkWell(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                              onTap: () {
                                Navigator.pop(context);
                                Navigator.pop(context);
                              },
                              child: const Center(
                                child: Text(
                                  'تجاهل التعديلات',
                                  style: TextStyle(
                                    fontFamily: 'IBM Plex Sans Arabic',
                                    fontSize: 14,
                                    fontWeight: FontWeight.w700,
                                    color: AppColors.error,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PrimaryGradientButton(
                          label: 'متابعة التعديل',
                          icon: Icons.edit,
                          height: 48,
                          onPressed: () => Navigator.pop(context),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasUnsavedChanges,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop && _hasUnsavedChanges) {
          _showDiscardDialog();
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          backgroundColor: AppColors.background,
          appBar: AppBar(
            leading: IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                if (_hasUnsavedChanges) {
                  _showDiscardDialog();
                } else {
                  Navigator.pop(context);
                }
              },
            ),
            title: Text(
              'تغيير كلمة المرور',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 22),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 24.0,
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Info Banner
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.priorityMedium,
                        border: const Border.fromBorderSide(AppBorders.outline),
                        borderRadius: BorderRadius.circular(AppRadius.input),
                      ),
                      child: Row(
                        children: const [
                          Icon(
                            Icons.info_outline,
                            color: AppColors.primaryDark,
                            size: 20,
                          ),
                          SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'لأمان حسابك، يرجى اختيار كلمة مرور قوية. في حال عدم استيفائها لمتطلبات النظام ستظهر لك الملاحظات تحت الحقل.',
                              style: TextStyle(
                                fontFamily: 'IBM Plex Sans Arabic',
                                fontSize: 14,
                                height: 1.5,
                                color: AppColors.primaryDark, // orange-800
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Current Password Field
                    TextFormField(
                      controller: _currentPasswordController,
                      obscureText: _obscureCurrent,
                      textInputAction: TextInputAction.next,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور الحالية',
                        prefixIcon: const Icon(Icons.lock_outline),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureCurrent
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureCurrent = !_obscureCurrent;
                            });
                          },
                        ),
                        errorText: _fieldErrors['current_password'],
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال كلمة المرور الحالية';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // New Password Field
                    TextFormField(
                      controller: _newPasswordController,
                      obscureText: _obscureNew,
                      textInputAction: TextInputAction.next,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'كلمة المرور الجديدة',
                        prefixIcon: const Icon(Icons.lock_reset_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureNew
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureNew = !_obscureNew;
                            });
                          },
                        ),
                        errorText: _fieldErrors['password'],
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء إدخال كلمة المرور الجديدة';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Confirm Password Field
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: _obscureConfirm,
                      textInputAction: TextInputAction.done,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'تأكيد كلمة المرور الجديدة',
                        prefixIcon: const Icon(Icons.lock_clock_outlined),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _obscureConfirm
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                          onPressed: () {
                            setState(() {
                              _obscureConfirm = !_obscureConfirm;
                            });
                          },
                        ),
                        errorText: _fieldErrors['password_confirmation'],
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'الرجاء تأكيد كلمة المرور الجديدة';
                        }
                        if (value != _newPasswordController.text) {
                          return 'كلمات المرور غير متطابقة';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Inline Error Banner
                    if (_bannerMessage != null) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: AppColors.errorBackground,
                          border: Border.all(color: AppColors.errorBorder),
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.error_outline,
                              color: AppColors.error,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                _bannerMessage!,
                                style: const TextStyle(
                                  fontFamily: 'IBM Plex Sans Arabic',
                                  fontSize: 14,
                                  color: AppColors.errorText,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                    ],
                  ],
                ),
              ),
            ),
          ),

          // Sticky Bottom Bar
          bottomNavigationBar: Container(
            padding: const EdgeInsets.all(20.0),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 1),
              ),
              boxShadow: [AppDecorations.softShadow],
            ),
            child: SafeArea(
              top: false,
              child: PrimaryGradientButton(
                label: 'تحديث كلمة المرور',
                icon: Icons.lock_reset,
                height: 52,
                onPressed: (_isSaving || _cooldown.isActive) ? null : _handleUpdate,
                isLoading: _isSaving,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
