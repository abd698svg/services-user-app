import 'dart:async';
import 'dart:io';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/helpers.dart';
import '../core/app_theme.dart';
import '../core/widgets/error_state_card.dart';
import '../core/widgets/primary_gradient_button.dart';

class ClarificationScreen extends StatefulWidget {
  const ClarificationScreen({Key? key}) : super(key: key);

  @override
  State<ClarificationScreen> createState() => _ClarificationScreenState();
}

class _ClarificationScreenState extends State<ClarificationScreen> {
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

  /// Pops `{'department_id', 'slug', 'name'}` to AI analysis
  /// (request-flow.md §2), which continues to Confirm submission.
  void _handleContinue() {
    final selectedId = _selectedDepartmentId;
    if (selectedId == null) return;
    final matches = _departments.where((d) => d['id'] == selectedId);
    if (matches.isEmpty) return;
    final dept = matches.first;
    Navigator.pop(context, {
      'department_id': dept['id'],
      'slug': dept['slug'],
      'name': dept['name'],
    });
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
            'اختيار القسم',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          centerTitle: true,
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
                // Manual department selection (request-flow.md decision 7)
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
                  ErrorStateCard(
                    message: _departmentsError!,
                    onRetry: _loadDepartments,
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

                // Bottom Actions
                Row(
                  children: [
                    // Back Button
                    Expanded(
                      flex: 1,
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          border: const Border.fromBorderSide(
                            AppBorders.outline,
                          ),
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
                      child: PrimaryGradientButton(
                        label: 'متابعة',
                        icon: Icons.arrow_forward,
                        height: 52,
                        onPressed: _selectedDepartmentId != null
                            ? _handleContinue
                            : null,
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
          color: isSelected ? AppColors.primarySoft : AppColors.surface,
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: const Border.fromBorderSide(AppBorders.outline),
          boxShadow: const [AppDecorations.softShadow],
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
                  AutoSizeText(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w600,
                      color: AppColors.ink,
                    ),
                    maxLines: 2,
                    minFontSize: 12,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (description != null && description.isNotEmpty) ...[
                    const SizedBox(height: 4),
                    AutoSizeText(
                      description,
                      style: const TextStyle(
                        fontSize: 14,
                        color: AppColors.statusUnknown,
                      ),
                      maxLines: 4,
                      minFontSize: 11,
                      overflow: TextOverflow.ellipsis,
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
                  color: isSelected ? AppColors.primary : AppColors.border,
                  width: 1,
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
