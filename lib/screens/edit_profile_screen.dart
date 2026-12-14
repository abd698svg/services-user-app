import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:university_services/core/api.dart';
import 'package:university_services/core/app_theme.dart';
import 'package:university_services/core/helpers.dart';
import 'package:university_services/core/widgets/primary_gradient_button.dart';

class EditProfileScreen extends StatefulWidget {
  const EditProfileScreen({super.key});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();

  String _initialName = '';
  String _studentId = '';
  String _email = '';

  late TextEditingController _nameController;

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
    _nameController = TextEditingController(text: _initialName);
    _nameController.addListener(() {
      if (!mounted) return;
      setState(() {
        if (_fieldErrors.containsKey('full_name')) {
          _fieldErrors = {..._fieldErrors}..remove('full_name');
        }
      });
    });
    _loadUser();
  }

  Future<void> _loadUser() async {
    if (!mounted) return;
    try {
      final response = await Api.get('/user')
          .timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final user = data['user'] is Map
            ? Map<String, dynamic>.from(data['user'] as Map)
            : <String, dynamic>{};
        final name = user['full_name']?.toString() ?? '';

        _initialName = name;
        _nameController.text = name;

        setState(() {
          _studentId = user['student_id']?.toString() ?? '';
          _email = user['email']?.toString() ?? '';
          _errorMessage = null;
        });
      } else {
        final code = Api.errorCode(response);
        setState(() {
          if (response.statusCode == 429) {
            final seconds = Api.retryAfterSeconds(response);
            _errorMessage = seconds == null
                ? messageForCode(code)
                : 'محاولات كثيرة، يرجى الانتظار $seconds ثانية.';
          } else if (response.statusCode == 500) {
            _errorMessage = messageForCode(code);
          } else {
            _errorMessage = messageForCode(
              code,
              fallback: Api.decode(response)['message']?.toString(),
            );
          }
        });
      }
    } on SessionExpired {
      if (!mounted) return;
      await Api.expireSession(context);
    } on SocketException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'فشل الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
      });
    } on TimeoutException {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'فشل الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorMessage = 'فشل الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
      });
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cooldown.dispose();
    super.dispose();
  }

  bool get _hasUnsavedChanges => _nameController.text.trim() != _initialName;

  Future<void> _handleSave() async {
    if (!mounted) return;
    setState(() {
      _errorMessage = null;
      _fieldErrors = {};
    });

    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      final response = await Api.patch(
        '/user',
        body: {'full_name': _nameController.text.trim()},
      ).timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      if (response.statusCode == 200) {
        setState(() {
          _isSaving = false;
          _initialName = _nameController.text.trim();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم تحديث الاسم بنجاح'),
            backgroundColor: AppColors.success,
          ),
        );
        Navigator.pop(context);
        return;
      }

      final code = Api.errorCode(response);
      if (response.statusCode == 422) {
        final data = Api.decode(response);
        setState(() {
          _fieldErrors = fieldErrors(data);
          if (!_fieldErrors.containsKey('full_name')) {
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
        if (response.statusCode == 500) {
          _errorMessage = messageForCode(code);
        } else {
          _errorMessage = messageForCode(
            code,
            fallback: Api.decode(response)['message']?.toString(),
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
                      // Discard Button (Secondary/Error)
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
                                Navigator.pop(context); // Close dialog
                                Navigator.pop(context); // Leave screen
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
                      // Keep Editing Button (Primary)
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
    // PopScope intercepts back gesture/button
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
              'تعديل الاسم',
              style: Theme.of(context).textTheme.headlineMedium
                  ?.copyWith(fontSize: 22),
            ),
            centerTitle: true,
            bottom: const PreferredSize(
              preferredSize: Size.fromHeight(1),
              child: Divider(color: AppColors.border, height: 1, thickness: 1),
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
                    const Text(
                      'معلومات الحساب',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'يمكنك تعديل اسمك الكامل أدناه. لا يمكن تغيير الرقم الجامعي أو البريد الإلكتروني من هذه الواجهة.',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        height: 1.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Editable Name Field
                    TextFormField(
                      controller: _nameController,
                      textInputAction: TextInputAction.done,
                      style: Theme.of(context).textTheme.bodyLarge,
                      decoration: InputDecoration(
                        labelText: 'الاسم الكامل',
                        prefixIcon: const Icon(Icons.person_outline),
                        errorText: _fieldErrors['full_name'],
                      ),
                      validator: (value) {
                        if (value == null || value.trim().isEmpty) {
                          return 'الرجاء إدخال الاسم الكامل';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Read-only Student ID Field
                    _buildReadOnlyField(
                      label: 'الرقم الجامعي',
                      value: _studentId,
                    ),
                    const SizedBox(height: 16),

                    // Read-only Email Field
                    _buildReadOnlyField(
                      label: 'البريد الإلكتروني',
                      value: _email,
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
              border: Border(top: AppBorders.hairline),
              boxShadow: [AppDecorations.softShadow],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  // Cancel Button
                  Expanded(
                    flex: 1,
                    child: Container(
                      height: 52,
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                        border: Border.all(
                          color: AppColors.primaryDark,
                          width: 1,
                        ),
                      ),
                      child: Material(
                        color: Colors.transparent,
                        child: InkWell(
                          borderRadius: BorderRadius.circular(AppRadius.sm),
                          onTap: _isSaving
                              ? null
                              : () {
                                  if (_hasUnsavedChanges) {
                                    _showDiscardDialog();
                                  } else {
                                    Navigator.pop(context);
                                  }
                                },
                          child: const Center(
                            child: Text(
                              'إلغاء',
                              style: TextStyle(
                                fontFamily: 'IBM Plex Sans Arabic',
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                                color: AppColors.statusNew,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Save Button
                  Expanded(
                    flex: 2,
                    child: PrimaryGradientButton(
                      label: 'حفظ التغييرات',
                      icon: Icons.save,
                      height: 52,
                      onPressed: _isSaving || !_hasUnsavedChanges || _cooldown.isActive
                          ? null
                          : _handleSave,
                      isLoading: _isSaving,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildReadOnlyField({required String label, required String value}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary, // ink-muted
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.disabledSurface, // disabled-bg
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                value,
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: AppColors.inkMuted),
              ),
              const Icon(
                Icons.lock_outline,
                size: 20,
                color: AppColors.textSecondary,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
