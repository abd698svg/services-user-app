import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';

import '../core/api.dart';
import '../core/app_header.dart';
import '../core/app_theme.dart';
import '../core/helpers.dart';
import '../core/widgets/error_state_card.dart';
import '../core/widgets/primary_gradient_button.dart';

/// AI analysis step of the request flow (docs/request-flow.md §2–§4,
/// contract v1.4 §5).
///
/// Receives the **draft** from New request, calls `POST /requests/analyze`,
/// shows the result, and either marks it solved (`POST /analyses/{id}/solved`)
/// or continues to Confirm submission with the **payload**.
///
/// Pops back to New request with `{'field_errors': Map<String, String>}` when
/// the student has to fix the form (422 here, or a 422 relayed by Confirm).
class AiAnalysisScreen extends StatefulWidget {
  const AiAnalysisScreen({Key? key}) : super(key: key);

  @override
  State<AiAnalysisScreen> createState() => _AiAnalysisScreenState();
}

class _AiAnalysisScreenState extends State<AiAnalysisScreen> {
  TextTheme get _text => Theme.of(context).textTheme;

  bool _isLoading = true;
  bool _hasError = false;
  String? _errorMessage;
  bool _argsLoaded = false;
  bool _isSolving = false;

  /// The draft from New request (request-flow.md §2).
  Map<String, dynamic>? _draft;

  /// `response.analysis` from POST /requests/analyze.
  Map<String, dynamic>? _analysis;

  /// False once the server says the analysis can no longer be used (404).
  bool _analysisUsable = true;

  /// Department picked in Clarification; wins over the suggestion.
  int? _chosenDepartmentId;
  String? _chosenDepartmentName;

  // 429 countdown (contract §7, §10).
  late final RetryCooldown _cooldown = RetryCooldown(onTick: () {
    if (mounted) setState(() {});
  });

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_argsLoaded) return;
    _argsLoaded = true;

    final args = ModalRoute.of(context)?.settings.arguments;
    if (args is Map &&
        args['title'] is String &&
        (args['title'] as String).trim().isNotEmpty &&
        args['description'] is String &&
        (args['description'] as String).trim().isNotEmpty) {
      _draft = Map<String, dynamic>.from(args);
      _fetchAnalysis();
    } else {
      _isLoading = false;
      _hasError = true;
      _errorMessage = 'لا توجد بيانات طلب لتحليلها. يرجى إنشاء الطلب من جديد.';
    }
  }

  @override
  void dispose() {
    _cooldown.dispose();
    super.dispose();
  }

  // ---- analysis -------------------------------------------------------------

  Future<void> _fetchAnalysis() async {
    final draft = _draft;
    if (draft == null || _cooldown.isActive) return;

    setState(() {
      _isLoading = true;
      _hasError = false;
      _errorMessage = null;
      _analysis = null;
      _analysisUsable = true;
      _chosenDepartmentId = null;
      _chosenDepartmentName = null;
    });

    try {
      final response = await Api.post(
        '/requests/analyze',
        body: {
          'title': draft['title'],
          'description': draft['description'],
          if (draft['location'] != null) 'location': draft['location'],
          if (draft['department_id'] is int)
            'department_id': draft['department_id'],
        },
      ).timeout(const Duration(seconds: 30));

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      if (response.statusCode == 200) {
        final analysis = Api.decode(response)['analysis'];
        if (analysis is Map && analysis['id'] is int) {
          setState(() {
            _analysis = Map<String, dynamic>.from(analysis);
            _isLoading = false;
          });
          return;
        }
        _showFailure(messageForCode('server_error'));
        return;
      }

      final code = Api.errorCode(response);

      if (response.statusCode == 422) {
        // Contract §7: title, description, location, department_id.
        final errors = fieldErrors(Api.decode(response));
        if (errors.isNotEmpty) {
          Navigator.pop(context, {'field_errors': errors});
          return;
        }
        _showFailure(messageForCode(code));
        return;
      }

      if (response.statusCode == 429) {
        final started = _cooldown.start(Api.retryAfterSeconds(response));
        _showFailure(started ? null : messageForCode(code));
        return;
      }

      _showFailure(
        response.statusCode >= 500
            ? messageForCode('server_error')
            : messageForCode(code),
      );
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (mounted) _showFailure(null);
    } on TimeoutException {
      if (mounted) _showFailure(null);
    } catch (_) {
      if (mounted) _showFailure(null);
    }
  }

  /// Analysis could not be obtained. [message] null = the default text.
  void _showFailure(String? message) {
    setState(() {
      _isLoading = false;
      _hasError = true;
      _analysis = null;
      _errorMessage = message;
    });
  }

  // ---- reading the analysis (contract §5, §6) ---------------------------

  Map<String, dynamic> _mapOf(dynamic value) =>
      value is Map ? Map<String, dynamic>.from(value) : <String, dynamic>{};

  Map<String, dynamic> get _suggestion => _mapOf(_analysis?['suggestion']);
  Map<String, dynamic> get _solution => _mapOf(_analysis?['solution']);

  int? get _analysisId {
    final id = _analysis?['id'];
    return (id is int && _analysisUsable) ? id : null;
  }

  bool get _isSafetyRisk => _analysis?['safety_risk'] == true;

  bool get _needsManualDepartment =>
      _analysis?['status'] == 'unavailable' ||
      _analysis?['needs_manual_department'] == true;

  bool get _isAnswered => _solution['status'] == 'answered';

  List<String> get _steps {
    final steps = _solution['steps'];
    if (steps is! List) return const [];
    return steps.whereType<String>().where((s) => s.trim().isNotEmpty).toList();
  }

  List<String> get _sourceTitles {
    final sources = _solution['sources'];
    if (sources is! List) return const [];
    return sources
        .whereType<Map>()
        .map((s) => s['title'])
        .whereType<String>()
        .where((t) => t.trim().isNotEmpty)
        .toList();
  }

  String _typeLabel(dynamic type) {
    switch (type?.toString()) {
      case 'issue':
        return 'مشكلة';
      case 'service_request':
        return 'طلب خدمة';
      case 'inquiry':
        return 'استفسار';
      default:
        return 'غير مصنف';
    }
  }

  String get _categoryLabel {
    final category = _suggestion['category'];
    if (category is! Map) return 'غير مصنف';
    return localized(category['name'], fallback: 'غير مصنف');
  }

  /// Department for the payload (request-flow.md §2): Clarification pick →
  /// AI suggestion → department chosen on New request. Null = ask the student.
  ({int id, String name})? get _department {
    if (_chosenDepartmentId != null) {
      return (id: _chosenDepartmentId!, name: _chosenDepartmentName ?? 'القسم');
    }
    final suggested = _suggestion['department'];
    if (suggested is Map && suggested['id'] is int) {
      return (
        id: suggested['id'] as int,
        name: localized(suggested['name'], fallback: 'القسم'),
      );
    }
    final draftId = _draft?['department_id'];
    if (draftId is int) {
      return (id: draftId, name: _draft?['department_name']?.toString() ?? 'القسم');
    }
    return null;
  }

  // ---- actions ------------------------------------------------------------

  /// "أحتاج إلى مساعدة إضافية" / "إرسال الطلب للقسم".
  Future<void> _continueToSubmit() async {
    final department = _department;
    if (department == null) {
      await _chooseDepartmentManually();
      return;
    }
    await _openConfirm(department.id, department.name);
  }

  /// Clarification, then Confirm. Keeps the analysis when there is one.
  Future<void> _chooseDepartmentManually() async {
    final result = await Navigator.pushNamed(context, '/clarification');
    if (!mounted) return;
    if (result is! Map || result['department_id'] is! int) return;

    final id = result['department_id'] as int;
    final name = result['name']?.toString() ?? 'القسم';
    setState(() {
      _chosenDepartmentId = id;
      _chosenDepartmentName = name;
    });
    await _openConfirm(id, name);
  }

  Future<void> _openConfirm(int departmentId, String departmentName) async {
    final draft = _draft;
    if (draft == null) return;

    final result = await Navigator.pushNamed(
      context,
      '/confirm_submission',
      arguments: <String, dynamic>{
        'title': draft['title'],
        'description': draft['description'],
        'location': draft['location'],
        'department_id': departmentId,
        'department_name': departmentName,
        'attachment_id': draft['attachment_id'],
        'analysis_id': _analysisId,
      },
    );
    if (!mounted) return;

    // Confirm submission relays a 422 the student must fix on New request.
    if (result is Map && result['field_errors'] is Map) {
      Navigator.pop(context, result);
      return;
    }
    // Confirm submission dropped an expired/used analysis_id.
    if (result is Map && result['analysis_dropped'] == true) {
      setState(() => _analysisUsable = false);
    }
  }

  /// "تم حل مشكلتي": POST /analyses/{id}/solved (contract §5).
  Future<void> _markSolved() async {
    final id = _analysisId;
    if (id == null || _isSolving) return;
    setState(() => _isSolving = true);

    void notify(String text) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
    }

    try {
      final response = await Api.post('/analyses/$id/solved')
          .timeout(const Duration(seconds: 10));
      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      setState(() => _isSolving = false);
      final code = Api.errorCode(response);

      if (response.statusCode == 204) {
        notify('سعدنا بحل مشكلتك!');
        Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
        return;
      }
      if (code == 'analysis_already_submitted') {
        // A request already exists for this analysis: never submit it twice.
        notify(messageForCode(code));
        Navigator.pushNamedAndRemoveUntil(
          context,
          '/my_requests',
          (route) => false,
        );
        return;
      }
      if (response.statusCode == 404) {
        setState(() => _analysisUsable = false);
        notify(messageForCode('not_found'));
        return;
      }
      if (response.statusCode == 429) {
        final seconds = Api.retryAfterSeconds(response);
        notify(seconds != null ? retryAfterMessage(seconds) : messageForCode(code));
        return;
      }
      notify(
        response.statusCode >= 500
            ? messageForCode('server_error')
            : messageForCode(code), // 422 analysis_not_answered, 403, …
      );
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSolving = false);
      notify('تعذر الاتصال بالخادم. يرجى المحاولة مرة أخرى.');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppHeader(
          title: 'تحليل الطلب',
          showBackButton: true,
          onBack: () => Navigator.pop(context),
        ),
        // State order follows request-flow.md §3: safety first.
        body: _isLoading
            ? _buildLoadingState()
            : _hasError || _analysis == null
            ? _buildErrorState()
            : _isSafetyRisk
            ? _buildSafetyState()
            : _needsManualDepartment
            ? _buildErrorState()
            : _buildContent(),
        bottomNavigationBar:
            !_isLoading &&
                _analysis != null &&
                (_isSafetyRisk || !_needsManualDepartment)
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
                  children: [
                    Icon(
                      Icons.auto_awesome,
                      size: 16,
                      color: AppColors.primary,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'اقتراح الذكاء الاصطناعي',
                      style: _text.labelMedium?.copyWith(color: AppColors.primaryDark),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'قد يحتوي على أخطاء، ويمكنك تعديله.',
            style: _text.bodySmall?.copyWith(color: AppColors.textSecondary),
          ),
          const SizedBox(height: 24),

          // Request Analysis Card
          _buildSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ملخص التحليل',
                  style: _text.titleMedium,
                ),
                const SizedBox(height: 16),
                _buildAnalysisRow('نوع الطلب', _typeLabel(_suggestion['type'])),
                const SizedBox(height: 12),
                _buildAnalysisRow('الفئة', _categoryLabel),
                if (_priorityKnown(_suggestion['priority'])) ...[
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'الأولوية',
                      style: _text.bodyMedium,
                    ),
                    _buildPriorityChip(_suggestion['priority'].toString()),
                  ],
                ),
                ],
                const SizedBox(height: 16),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'القسم المقترح',
                      style: _text.bodyMedium,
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
                            _department?.name ?? 'غير محدد',
                            style: _text.labelMedium?.copyWith(color: AppColors.statusNew),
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
          if (_isAnswered && _steps.isNotEmpty) ...[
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
                      Expanded(
                        child: Text(
                          'الحل المقترح',
                          style: _text.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Steps
                  ...List.generate(_steps.length, (index) {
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
                                style: _text.labelMedium?.copyWith(fontWeight: FontWeight.w700, color: AppColors.statusNew),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _steps[index],
                              style: _text.bodyMedium,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                  const SizedBox(height: 16),
                  // Source chips: one per article (contract §5 `sources`)
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final sourceTitle in _sourceTitles)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.fromBorderSide(AppBorders.outline), // border-soft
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
                              'المصدر: $sourceTitle',
                              style: _text.bodySmall?.copyWith(color: AppColors.textSecondary),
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
                  Text(
                    'لم نجد إرشادات مناسبة في قاعدة المعرفة',
                    textAlign: TextAlign.center,
                    style: _text.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'لا تقلق، يمكنك المتابعة وإنشاء طلب وسيقوم الفريق المختص بمساعدتك.',
                    textAlign: TextAlign.center,
                    style: _text.bodyMedium,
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
              label: Text(
                'تعديل الطلب',
                style: _text.titleMedium?.copyWith(color: AppColors.statusNew),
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
        border: Border(top: AppBorders.outline),
        boxShadow: [AppDecorations.softShadow],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Primary Action: I Still Need Help
            PrimaryGradientButton(
              label: _isSafetyRisk ? 'إرسال الطلب للقسم' : 'أحتاج إلى مساعدة إضافية',
              icon: _isSafetyRisk ? Icons.send : Icons.add,
              onPressed: _isSolving ? null : _continueToSubmit,
            ),
            // "Solved" only for an answered, still-usable analysis (contract §5).
            if (!_isSafetyRisk && _isAnswered && _analysisId != null) ...[
            const SizedBox(height: 12),
            // Secondary Action: This Solved My Issue
            Container(
              width: double.infinity,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                  color: AppColors.primaryDark,
                  width: 1,
                ), // orange-600
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: _isSolving ? null : _markSolved,
                  child: Center(
                    child: Text(
                      'تم حل مشكلتي',
                      style: _text.labelLarge?.copyWith(color: AppColors.statusNew),
                    ),
                  ),
                ),
              ),
            ),
            ],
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
        borderRadius: BorderRadius.circular(AppRadius.card),
        border: Border.fromBorderSide(AppBorders.outline),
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
          style: _text.bodyMedium,
        ),
        Text(
          value,
          style: _text.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.textPrimary),
        ),
      ],
    );
  }

  /// Contract §6 priority codes; anything else hides the chip.
  bool _priorityKnown(dynamic priority) =>
      priority == 'low' || priority == 'medium' || priority == 'high';

  Widget _buildPriorityChip(String priority) {
    Color bgColor;
    Color textColor;
    String label;

    switch (priority) {
      case 'high':
        bgColor = AppColors.priorityHigh; // orange-200
        textColor = AppColors.primaryDark; // orange-800
        label = 'عالية';
        break;
      case 'medium':
        bgColor = AppColors.primaryLight; // orange-100
        textColor = AppColors.primaryDark;
        label = 'متوسطة';
        break;
      case 'low':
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
          color: priority == 'low' ? AppColors.primaryMid : Colors.transparent,
        ),
      ),
      child: Text(
        label,
        style: _text.labelMedium?.copyWith(fontWeight: priority == 'high' ? FontWeight.w700 : FontWeight.w500, color: textColor),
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
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 250,
            decoration: BoxDecoration(
              color: AppColors.primarySoft,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
          ),
        ],
      ),
    );
  }

  /// Text for the error / manual-department state (request-flow.md §3 row 2, §4).
  String get _errorStateMessage {
    if (_cooldown.isActive) return retryAfterMessage(_cooldown.remaining);
    if (_analysis != null && _analysis!['status'] != 'unavailable') {
      // status success + needs_manual_department
      return 'لم نتمكن من تحديد القسم المناسب تلقائياً. يرجى اختيار القسم المسؤول عن طلبك.';
    }
    return _errorMessage ??
        'تعذر إكمال التحليل الآلي. حدث انقطاع في الاتصال أو خطأ في الخدمة.';
  }

  /// Row 1 of request-flow.md §3 (contract §5: shown whenever safety_risk is
  /// true). No solution or steps are ever shown here.
  Widget _buildSafetyState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: const BoxDecoration(
                        color: AppColors.errorBackground,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.warning_amber_rounded,
                        color: AppColors.error,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'قد يكون هناك خطر على السلامة',
                        style: _text.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'لن نعرض خطوات حل لهذا الطلب. ابتعد عن مصدر الخطر، وأرسل الطلب ليتعامل معه القسم المختص في أقرب وقت.',
                  style: _text.bodyMedium,
                ),
                if (_department != null) ...[
                  const SizedBox(height: 16),
                  const Divider(color: AppColors.border, height: 1),
                  const SizedBox(height: 16),
                  _buildAnalysisRow('القسم المقترح', _department!.name),
                ],
              ],
            ),
          ),
          const SizedBox(height: 24),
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
              message: _errorStateMessage,
              onRetry: _fetchAnalysis,
              showRetryButton: false,
            ),
            // No draft (screen opened without a request): nothing to act on.
            if (_draft != null) ...[
            const SizedBox(height: 24),
            PrimaryGradientButton(
              label: 'اختيار القسم يدوياً',
              icon: Icons.apartment,
              onPressed: _chooseDepartmentManually,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              height: 58,
              child: OutlinedButton(
                onPressed: _cooldown.isActive ? null : _fetchAnalysis,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: AppColors.statusNew, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(AppRadius.md),
                  ),
                ),
                child: Text(
                  'إعادة المحاولة',
                  style: _text.titleMedium?.copyWith(color: AppColors.statusNew),
                ),
              ),
            ),
            ],
          ],
        ),
      ),
    );
  }
}
