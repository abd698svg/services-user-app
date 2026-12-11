import 'package:flutter/material.dart';

import '../core/app_theme.dart';
import '../core/widgets/error_state_card.dart';
import '../core/widgets/primary_gradient_button.dart';

class AiAnalysisScreen extends StatefulWidget {
  const AiAnalysisScreen({Key? key}) : super(key: key);

  @override
  State<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends State<AiAnalysisScreen> {
  bool _isLoading = true;
  bool _hasError = false;

  // Mock AI Analysis Data
  final Map<String, dynamic> aiData = {
    'type': 'Issue', // Issue, Service Request, Inquiry
    'suggested_department': 'IT Support',
    'category': 'الشبكات والاتصال',
    'priority': 'Medium', // Low, Medium, High
    'solution_available': true,
    'solution_steps': [
      'تأكد من تفعيل خاصية الواي فاي (Wi-Fi) في جهازك.',
      'اختر شبكة الجامعة (YPU-Student) من قائمة الشبكات المتاحة.',
      'قم بإدخال بيانات الدخول الخاصة بك (الرقم الجامعي وكلمة المرور).',
      'إذا استمرت المشكلة، يرجى محاولة إعادة تشغيل جهازك.',
    ],
    'source_title': 'دليل الاتصال بشبكة الجامعة - IT Support',
  };

  @override
  void initState() {
    super.initState();
    _fetchAnalysis();
  }

  Future<void> _fetchAnalysis() async {
    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    // Simulate API Call for Analysis and RAG
    await Future.delayed(const Duration(seconds: 2));

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _simulateAiError() {
    setState(() {
      _hasError = true;
      _isLoading = false;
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
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'تحليل الطلب',
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          centerTitle: true,
          actions: [
            // Demo toggle to simulate AI failure
            TextButton(
              onPressed: _simulateAiError,
              child: const Text(
                'محاكاة فشل AI',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 12,
                  color: AppColors.error,
                ),
              ),
            ),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(color: AppColors.border, height: 1, thickness: 1),
          ),
        ),
        body: _isLoading
            ? _buildLoadingState()
            : _hasError
            ? _buildErrorState()
            : _buildContent(),
        bottomNavigationBar: (!_isLoading && !_hasError)
            ? _buildBottomActions()
            : null,
      ),
    );
  }

  Widget _buildContent() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // AI Tag and Disclaimer
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: AppColors.primarySoft, // orange-50
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  border: Border.all(
                    color: AppColors.priorityHigh,
                  ), // orange-200
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'اقتراح الذكاء الاصطناعي',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.primaryDark, // orange-800
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'قد يحتوي على أخطاء، ويمكنك تعديله.',
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 12,
              color: AppColors.textSecondary, // ink-muted
            ),
          ),
          const SizedBox(height: 24),

          // Request Analysis Card
          _buildSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'ملخص التحليل',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 18,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 16),
                _buildAnalysisRow('نوع الطلب', _getTypeLabel(aiData['type'])),
                const SizedBox(height: 12),
                _buildAnalysisRow('الفئة', aiData['category']),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'الأولوية',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    _buildPriorityChip(aiData['priority']),
                  ],
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'القسم المقترح',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 4,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft, // orange-50
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                        border: Border.all(
                          color: AppColors.priorityHigh,
                        ), // orange-200
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.business_outlined,
                            size: 14,
                            color: AppColors.statusNew,
                          ),
                          const SizedBox(width: 4),
                          Text(
                            aiData['suggested_department'],
                            style: const TextStyle(
                              fontFamily: 'IBM Plex Sans Arabic',
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.statusNew, // orange-700
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // Suggested Solution Card (RAG)
          if (aiData['solution_available']) ...[
            _buildSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: AppColors.successBackground, // success tint
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(
                          Icons.lightbulb_outline,
                          color: AppColors.success, // success solid
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'الحل المقترح',
                          style: TextStyle(
                            fontFamily: 'IBM Plex Sans Arabic',
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Steps
                  ...List.generate(aiData['solution_steps'].length, (index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            margin: const EdgeInsets.only(top: 2),
                            decoration: const BoxDecoration(
                              color: AppColors.primaryLight, // orange-100
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: const TextStyle(
                                  fontFamily: 'IBM Plex Sans Arabic',
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: AppColors.statusNew,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              aiData['solution_steps'][index],
                              style: const TextStyle(
                                fontFamily: 'IBM Plex Sans Arabic',
                                fontSize: 14,
                                height: 1.5,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  // Source Chip
                  Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(
                            color: AppColors.border,
                          ), // border-soft
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.description_outlined,
                              size: 14,
                              color: AppColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'المصدر: ${aiData['source_title']}',
                              style: const TextStyle(
                                fontFamily: 'IBM Plex Sans Arabic',
                                fontSize: 12,
                                color: AppColors.textSecondary, // ink-secondary
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            // Empty Knowledge Base State
            _buildSectionCard(
              child: Column(
                children: [
                  const Icon(
                    Icons.menu_book_outlined,
                    size: 48,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'لم نجد إرشادات مناسبة في قاعدة المعرفة',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'لا تقلق، يمكنك المتابعة وإنشاء طلب وسيقوم الفريق المختص بمساعدتك.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 14,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 24),

          // Edit Request Button
          Center(
            child: TextButton.icon(
              onPressed: () {
                // Navigate back to S07 (New Request)
                Navigator.pop(context);
              },
              icon: const Icon(
                Icons.edit_outlined,
                color: AppColors.statusNew,
                size: 20,
              ),
              label: const Text(
                'تعديل الطلب',
                style: TextStyle(
                  fontFamily: 'IBM Plex Sans Arabic',
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: AppColors.statusNew, // orange-700
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  Widget _buildBottomActions() {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: BorderSide(color: AppColors.border, width: 1)),
        boxShadow: [AppDecorations.softShadow],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Primary Action: I Still Need Help
            PrimaryGradientButton(
              label: 'أحتاج إلى مساعدة إضافية',
              icon: Icons.add,
              height: 52,
              onPressed: () {
                // Navigate to C01 (Confirm Submission)
                // Navigator.pushNamed(context, '/confirm_submission');
              },
            ),
            const SizedBox(height: 12),
            // Secondary Action: This Solved My Issue
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.sm),
                border: Border.all(
                  color: AppColors.primaryDark,
                  width: 1,
                ), // orange-600
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () {
                    // Ends the help journey, navigate to Home
                    // Navigator.popUntil(context, ModalRoute.withName('/home'));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                          'تم إغلاق الطلب بنجاح. نتمنى لك يوماً سعيداً!',
                        ),
                      ),
                    );
                  },
                  child: const Center(
                    child: Text(
                      'تم حل مشكلتي',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: AppColors.statusNew, // orange-700
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
        boxShadow: const [AppDecorations.softShadow],
      ),
      child: child,
    );
  }

  Widget _buildAnalysisRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  String _getTypeLabel(String type) {
    switch (type) {
      case 'Issue':
        return 'مشكلة تقنية';
      case 'Service Request':
        return 'طلب خدمة';
      case 'Inquiry':
        return 'استفسار';
      default:
        return type;
    }
  }

  Widget _buildPriorityChip(String priority) {
    Color bgColor;
    Color textColor;
    String label;

    switch (priority) {
      case 'High':
        bgColor = AppColors.priorityHigh; // orange-200
        textColor = AppColors.primaryDark; // orange-800
        label = 'عالية';
        break;
      case 'Medium':
        bgColor = AppColors.primaryLight; // orange-100
        textColor = AppColors.primaryDark;
        label = 'متوسطة';
        break;
      case 'Low':
      default:
        bgColor = Colors.transparent;
        textColor = AppColors.statusNew;
        label = 'منخفضة';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(
          color: priority == 'Low' ? AppColors.primaryMid : Colors.transparent,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: 12,
          fontWeight: priority == 'High' ? FontWeight.w700 : FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 150,
            height: 32,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 250,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ErrorStateCard(
              message: 'تعذر إكمال التحليل الآلي. حدث انقطاع في الاتصال أو خطأ في الخدمة.',
              onRetry: _fetchAnalysis,
              showRetryButton: false,
            ),
            const SizedBox(height: 24),
            PrimaryGradientButton(
              label: 'اختيار القسم يدوياً',
              icon: Icons.apartment,
              height: 52,
              onPressed: () {
                // Navigate to S08 (Manual Department Selection)
                // Navigator.pushNamed(context, '/clarification');
              },
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton(
                onPressed: _fetchAnalysis,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.statusNew, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                child: const Text(
                  'إعادة المحاولة',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: AppColors.statusNew,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
