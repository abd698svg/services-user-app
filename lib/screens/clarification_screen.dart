import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/helpers.dart';
import '../core/app_theme.dart';

class ClarificationScreen extends StatefulWidget {
  const ClarificationScreen({Key? key}) : super(key: key);

  @override
  State<ClarificationScreen> createState() => _ClarificationScreenState();
}

class _ClarificationScreenState extends State<ClarificationScreen> {
  final List<String> _clarificationOptions = [
    'مشكلة في الأجهزة (Hardware)',
    'مشكلة في البرامج (Software)',
    'مشكلة في الشبكة أو الاتصال (Network)',
    'أخرى',
  ];

  bool _isClarificationState = true;
  String? _selectedClarificationOption;
  final TextEditingController _detailsController = TextEditingController();
  List<Map<String, dynamic>> _departments = [];
  int? _selectedDepartmentId;
  bool _isLoadingDepartments = true;
  String? _departmentsError;

  @override
  void initState() {
    super.initState();
    _loadDepartments();
  }

  Future<void> _loadDepartments() async {
    if (!mounted) return;
    setState(() {
      _isLoadingDepartments = true;
      _departmentsError = null;
    });

    try {
      final response = await Api.get('/departments')
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final items = (data['data'] as List?) ?? const [];
        setState(() {
          _departments = items
              .where((item) => item['id'] is int)
              .map<Map<String, dynamic>>((item) {
                final slug = item['slug']?.toString();
                final serverDesc = item['description'];
                final description =
                    (serverDesc is String && serverDesc.isNotEmpty)
                    ? serverDesc
                    : _descriptionFallbackForSlug(slug);

                return {
                  'id': item['id'],
                  'name': localized(item['name'], fallback: 'القسم'),
                  'slug': slug ?? '',
                  'description': description,
                  'icon': _departmentIconForSlug(slug),
                };
              })
              .toList();
          _isLoadingDepartments = false;
        });
      } else {
        final code = Api.errorCode(response);
        String errorMsg;
        if (response.statusCode == 429) {
          final seconds = Api.retryAfterSeconds(response);
          errorMsg = seconds != null
              ? 'محاولات كثيرة، يرجى الانتظار $seconds ثانية.'
              : messageForCode(code);
        } else {
          errorMsg = messageForCode(
            code,
            fallback: Api.decode(response)['message']?.toString(),
          );
        }
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = errorMsg;
        });
      }
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = 'تعذر تحميل قائمة الأقسام.';
        });
      }
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = 'تعذر تحميل قائمة الأقسام.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isLoadingDepartments = false;
          _departmentsError = 'تعذر تحميل قائمة الأقسام.';
        });
      }
    }
  }

  String _descriptionFallbackForSlug(String? slug) {
    switch (slug) {
      case 'it_support':
        return 'الدعم الفني، مشاكل الشبكة، والصيانة التقنية.';
      case 'maintenance_facilities':
        return 'صيانة المرافق، الأعطال الكهربائية، والنظافة.';
      case 'student_affairs':
        return 'الاستفسارات الأكاديمية، وثائق التخرج، وشؤون الطلاب.';
      default:
        return '';
    }
  }

  IconData _departmentIconForSlug(String? slug) {
    switch (slug) {
      case 'it_support':
        return Icons.computer_rounded;
      case 'maintenance_facilities':
        return Icons.build_rounded;
      case 'student_affairs':
        return Icons.school_rounded;
      default:
        return Icons.business_rounded;
    }
  }

  @override
  void dispose() {
    _detailsController.dispose();
    super.dispose();
  }

  void _handleContinue() {
    if (_isClarificationState) {
      if (_selectedClarificationOption != null) {
        setState(() => _isClarificationState = false);
      }
      return;
    }

    if (_selectedDepartmentId != null) {
      // TODO(ai): when the AI flow exists, use this selection to continue the request submission (contract §9).
      final dept = _departments.firstWhere(
        (d) => d['id'] == _selectedDepartmentId,
      );
      Navigator.pop(context, {
        'department_id': dept['id'],
        'slug': dept['slug'],
        'name': dept['name'],
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          backgroundColor: AppColors.surface,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.ink),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            _isClarificationState ? 'توضيح إضافي' : 'اختيار القسم',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          centerTitle: true,
          actions: [
            // Demo toggle - remove in production
            if (kDebugMode)
              TextButton(
                onPressed: () {
                  setState(() {
                    _isClarificationState = !_isClarificationState;
                  });
                },
                child: const Text(
                  'تبديل',
                  style: TextStyle(fontSize: 12, color: AppColors.statusNew),
                ),
              ),
          ],
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 20.0,
              vertical: 24.0,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isClarificationState) ...[
                  // STATE A: Clarification UI
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft, // orange-50
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.info_outline,
                          color: AppColors.primary, // orange-500
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'نحتاج إلى مزيد من المعلومات',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'للتوجيه الصحيح، يرجى الإجابة على السؤال التالي:',
                    style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'ما هو نوع المشكلة التي تواجهها؟',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 12),

                  // Clarification Options
                  ..._clarificationOptions.map((option) {
                    return _buildSelectableCard(
                      title: option,
                      isSelected: _selectedClarificationOption == option,
                      onTap: () {
                        setState(() {
                          _selectedClarificationOption = option;
                        });
                      },
                    );
                  }),

                  const SizedBox(height: 24),

                  // Additional Details
                  if (_selectedClarificationOption == 'أخرى' ||
                      _selectedClarificationOption != null) ...[
                    TextFormField(
                      controller: _detailsController,
                      maxLines: 4,
                      minLines: 3,
                      textInputAction: TextInputAction.done,
                      style: const TextStyle(
                        fontSize: 16,
                        color: AppColors.ink,
                      ),
                      decoration: InputDecoration(
                        labelText: 'تفاصيل إضافية (اختياري)',
                        alignLabelWithHint: true,
                        hintText: 'يرجى كتابة أي تفاصيل إضافية قد تساعدنا في فهم طلبك بشكل أفضل.',
                        hintStyle: const TextStyle(
                          fontSize: 14,
                          color: AppColors.taupe,
                        ),
                        labelStyle: const TextStyle(
                          color: AppColors.statusUnknown,
                        ),
                        floatingLabelStyle: const TextStyle(
                          color: AppColors.primary,
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 16,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          borderSide: BorderSide(
                            color: AppColors.taupe.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          borderSide: BorderSide(
                            color: AppColors.taupe.withValues(alpha: 0.35),
                            width: 1.5,
                          ),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          borderSide: BorderSide(
                            color: AppColors.primary,
                            width: 2,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                  ],
                ] else ...[
                  // STATE B: Manual Selection UI
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppColors.error.withValues(
                            alpha: 0.08,
                          ), // error tint
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.warning_amber_rounded,
                          color: AppColors.error, // error
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'تعذر تحديد القسم تلقائياً',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w600,
                            color: AppColors.ink,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'لم نتمكن من تحليل طلبك بشكل كافٍ لتحديد القسم المسؤول. يرجى اختيار القسم الأقرب لطبيعة طلبك يدوياً:',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 24),

                  if (_isLoadingDepartments)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24.0),
                      child: Center(
                        child: CircularProgressIndicator(
                          color: AppColors.primary,
                        ),
                      ),
                    )
                  else if (_departmentsError != null)
                    Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            _departmentsError!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppColors.inkMuted,
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _loadDepartments,
                            child: const Text(
                              'إعادة المحاولة',
                              style: TextStyle(
                                color: AppColors.statusNew,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    // Department Options
                    ..._departments.map((dept) {
                      return _buildSelectableDepartmentCard(
                        title: dept['name'],
                        description: dept['description'],
                        icon: dept['icon'],
                        isSelected: _selectedDepartmentId == dept['id'],
                        onTap: () {
                          setState(() {
                            _selectedDepartmentId = dept['id'];
                          });
                        },
                      );
                    }),

                  const SizedBox(height: 24),
                ],

                // Bottom Actions
                Row(
                  children: [
                    // Back Button
                    Expanded(
                      flex: 1,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          border: Border.all(
                            color: AppColors.primaryDark,
                            width: 1.5,
                          ), // orange-600
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              AppRadius.input,
                            ),
                            onTap: () => Navigator.pop(context),
                            child: const Center(
                              child: Text(
                                'رجوع',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.statusNew, // orange-700
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 16),
                    // Continue Button
                    Expanded(
                      flex: 2,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          color:
                              ((_isClarificationState &&
                                      _selectedClarificationOption == null) ||
                                  (!_isClarificationState &&
                                      _selectedDepartmentId == null))
                              ? AppColors.taupe.withValues(alpha: 0.18)
                              : AppColors.statusInProgress,
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(
                              AppRadius.input,
                            ),
                            onTap:
                                ((_isClarificationState &&
                                        _selectedClarificationOption != null) ||
                                    (!_isClarificationState &&
                                        _selectedDepartmentId != null))
                                ? _handleContinue
                                : null,
                            child: Center(
                              child: Text(
                                'متابعة',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color:
                                      ((_isClarificationState &&
                                              _selectedClarificationOption ==
                                                  null) ||
                                          (!_isClarificationState &&
                                              _selectedDepartmentId == null))
                                      ? AppColors
                                            .taupe // disabled-text
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSelectableCard({
    required String title,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySoft : Colors.white, // orange-50
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.taupe.withValues(
                    alpha: 0.35,
                  ), // orange-500 vs border-soft
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Custom Radio Indicator
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.taupe,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                  color: AppColors.ink,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectableDepartmentCard({
    required String title,
    required String? description,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primarySoft : Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(
            color: isSelected
                ? AppColors.primary
                : AppColors.taupe.withValues(alpha: 0.35),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            // Icon
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: AppColors.primarySoft, // orange-100
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.statusNew, size: 24),
            ),
            const SizedBox(width: 16),
            // Text
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  if (description != null && description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    Text(
                      description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.statusUnknown,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            // Custom Radio Indicator
            Container(
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? AppColors.primary : AppColors.taupe,
                  width: 2,
                ),
              ),
              child: isSelected
                  ? Center(
                      child: Container(
                        width: 10,
                        height: 10,
                        decoration: BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                    )
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
