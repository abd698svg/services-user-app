import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';

import '../core/app_header.dart';
import '../core/app_theme.dart';
import '../core/api.dart';
import '../core/helpers.dart';
import '../core/widgets/primary_gradient_button.dart';

/// Last step of the request flow (docs/request-flow.md §2, §4, §5): the only
/// screen that calls `POST /requests`, and the owner of the Idempotency-Key.
///
/// Receives the **payload** from AI analysis. Pops `{'field_errors': …}` when
/// the student must fix the form on New request, and
/// `{'analysis_dropped': true}` when it had to drop an expired `analysis_id`.
class ConfirmSubmissionScreen extends StatefulWidget {
  const ConfirmSubmissionScreen({Key? key}) : super(key: key);

  @override
  State<ConfirmSubmissionScreen> createState() =>
      _ConfirmSubmissionScreenState();
}

class _ConfirmSubmissionScreenState extends State<ConfirmSubmissionScreen> {
  TextTheme get _text => Theme.of(context).textTheme;

  bool _isSubmitting = false;
  bool _isSuccess = false;
  String? _errorMessage;
  String _requestId = '';

  Map<String, dynamic>? _payload;
  bool _argsLoaded = false;
  late String _idempotencyKey = _generateUuid();

  /// True once an expired / used analysis_id was dropped from the payload.
  bool _analysisDropped = false;

  // 429 countdown (contract §7, §10).
  late final RetryCooldown _cooldown = RetryCooldown(
    onTick: () {
      if (mounted) setState(() {});
    },
  );

  /// Banner text: the live 429 countdown wins over any other error.
  String? get _bannerMessage => _cooldown.isActive
      ? retryAfterMessage(_cooldown.remaining)
      : _errorMessage;

  /// Form fields the student fixes on New request (contract §7 keys).
  static const _formFields = {
    'title',
    'description',
    'location',
    'department_id',
    'attachment_id',
  };

  @override
  void dispose() {
    _cooldown.dispose();
    super.dispose();
  }

  void _leave() {
    Navigator.pop(
      context,
      _analysisDropped ? {'analysis_dropped': true} : null,
    );
  }

  static String _generateUuid() {
    final random = Random.secure();
    final bytes = List<int>.generate(16, (i) => random.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 10xx

    String hex(int b) => b.toRadixString(16).padLeft(2, '0');
    return '${hex(bytes[0])}${hex(bytes[1])}${hex(bytes[2])}${hex(bytes[3])}-'
        '${hex(bytes[4])}${hex(bytes[5])}-'
        '${hex(bytes[6])}${hex(bytes[7])}-'
        '${hex(bytes[8])}${hex(bytes[9])}-'
        '${hex(bytes[10])}${hex(bytes[11])}${hex(bytes[12])}${hex(bytes[13])}'
        '${hex(bytes[14])}${hex(bytes[15])}';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_argsLoaded) {
      final args = ModalRoute.of(context)?.settings.arguments;
      if (args is Map &&
          args['title'] is String &&
          (args['title'] as String).trim().isNotEmpty &&
          args['description'] is String &&
          (args['description'] as String).trim().isNotEmpty &&
          args['department_id'] is int) {
        _payload = Map<String, dynamic>.from(args);
      } else {
        _payload = null;
        _errorMessage =
            'لا توجد بيانات طلب لإرسالها. يرجى إنشاء الطلب من جديد.';
      }
      _argsLoaded = true;
    }
  }

  Future<void> _submitRequest() async {
    if (_isSubmitting || _payload == null || _cooldown.isActive) return;

    setState(() {
      _isSubmitting = true;
      _errorMessage = null;
    });

    try {
      final response = await Api.post(
        '/requests',
        body: {
          'title': _payload!['title'],
          'description': _payload!['description'],
          'location': _payload!['location'],
          'department_id': _payload!['department_id'],
          'attachment_id': _payload!['attachment_id'],
          if (_payload!['analysis_id'] is int)
            'analysis_id': _payload!['analysis_id'],
        },
        headers: {'Idempotency-Key': _idempotencyKey},
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      final code = Api.errorCode(response);
      final body = Api.decode(response);

      if (response.statusCode == 201 || response.statusCode == 200) {
        final id = body['request']?['id'];
        if (id == null) {
          setState(() {
            _isSubmitting = false;
            _errorMessage = 'تم استلام الطلب لكن تعذر قراءة رقمه. يمكنك متابعته من صفحة طلباتي.';
          });
        } else {
          setState(() {
            _requestId = id.toString();
            _isSuccess = true;
            _isSubmitting = false;
          });
        }
      } else if (code == 'idempotency_key_reused') {
        setState(() {
          _isSubmitting = false;
          _idempotencyKey = _generateUuid();
          _errorMessage = messageForCode(code);
        });
      } else if (response.statusCode == 422) {
        _handleValidation(fieldErrors(body), code);
      } else if (response.statusCode == 429) {
        // §10: disable the action and wait the Retry-After seconds.
        final started = _cooldown.start(Api.retryAfterSeconds(response));
        setState(() {
          _isSubmitting = false;
          _errorMessage = started ? null : messageForCode(code);
        });
      } else if (response.statusCode >= 500) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'تعذر إرسال الطلب. يرجى المحاولة مرة أخرى.';
        });
      } else {
        setState(() {
          _isSubmitting = false;
          _errorMessage = messageForCode(
            code,
            fallback: body['message']?.toString(),
          );
        });
      }
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'فشل الاتصال بالخادم. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.';
        });
      }
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'فشل الاتصال بالخادم. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'فشل الاتصال بالخادم. يرجى التحقق من اتصالك بالإنترنت والمحاولة مرة أخرى.';
        });
      }
    }
  }

  /// 422 validation_failed (request-flow.md §4).
  void _handleValidation(Map<String, String> errors, String? code) {
    // Fields the student must fix on New request: go back there.
    if (errors.keys.any(_formFields.contains)) {
      setState(() => _isSubmitting = false);
      Navigator.pop(context, {'field_errors': errors});
      return;
    }

    setState(() {
      _isSubmitting = false;
      if (errors.containsKey('analysis_id')) {
        // Expired (24 h) or already used: send the request without it.
        _payload!.remove('analysis_id');
        _analysisDropped = true;
        _idempotencyKey = _generateUuid(); // the payload changed (§10)
        _errorMessage = errors['analysis_id'];
      } else if (errors.containsKey('idempotency_key')) {
        _idempotencyKey = _generateUuid();
        _errorMessage = errors['idempotency_key'];
      } else {
        _errorMessage = errors.isNotEmpty
            ? errors.values.join('\n')
            : messageForCode(code);
      }
    });
  }

  void _showConfirmationSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) {
        return Directionality(
          textDirection: TextDirection.rtl,
          child: Container(
            padding: const EdgeInsets.all(24.0),
            decoration: const BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(AppRadius.sheet),
              ),
              boxShadow: [AppDecorations.softShadow],
            ),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.9,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag Handle
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.priorityHigh, // orange-200
                          borderRadius: BorderRadius.circular(AppRadius.xs),
                        ),
                      ),
                    ),
                    const SizedBox(height: 24),
                    Text('تأكيد الإرسال', style: _text.titleLarge),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primarySoft, // orange-50
                        borderRadius: BorderRadius.circular(AppRadius.sm),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          AutoSizeText(
                            _payload?['title']?.toString() ?? '',
                            style: _text.titleMedium,
                            maxLines: 3,
                            minFontSize: 12,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.business_outlined,
                                size: 16,
                                color: AppColors.statusNew,
                              ),
                              const SizedBox(width: 4),
                              Expanded(
                                child: AutoSizeText(
                                  'القسم المستهدف: ${_payload?['department_name']?.toString() ?? ''}',
                                  style: _text.bodyMedium?.copyWith(
                                    color: AppColors.statusNew,
                                  ),
                                  maxLines: 2,
                                  minFontSize: 11,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'سيتم إرسال طلبك إلى القسم المسؤول لمتابعته. هل أنت متأكد من رغبتك في الإرسال؟',
                      style: _text.bodyMedium,
                    ),
                    const SizedBox(height: 24),
                    Row(
                      children: [
                        Expanded(
                          child: Container(
                            height: 58,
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
                                borderRadius: BorderRadius.circular(
                                  AppRadius.sm,
                                ),
                                onTap: () => Navigator.of(sheetContext).pop(),
                                child: Center(
                                  child: Text(
                                    'إلغاء',
                                    style: _text.labelLarge?.copyWith(
                                      color: AppColors.statusNew,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 2,
                          child: PrimaryGradientButton(
                            label: 'إرسال الطلب',
                            icon: Icons.send,
                            onPressed: () {
                              Navigator.of(sheetContext).pop();
                              _submitRequest();
                            },
                          ),
                        ),
                      ],
                    ),
                    SizedBox(
                      height: MediaQuery.of(sheetContext).padding.bottom,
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

  @override
  Widget build(BuildContext context) {
    // After success the analysis and upload are used: never go back to them
    // (a second submit would fail or duplicate). System back goes home.
    return PopScope(
      canPop: !_isSuccess && !_analysisDropped,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_isSuccess) {
          Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
        } else {
          _leave();
        }
      },
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Scaffold(
          appBar: _isSuccess
              ? null
              : AppHeader(
                  title: 'مراجعة الطلب',
                  showBackButton: true,
                  onBack: _leave,
                ),
          body: _isSuccess ? _buildSuccessState() : _buildReviewState(),
          bottomNavigationBar: !_isSuccess ? _buildStickyBottomBar() : null,
        ),
      ),
    );
  }

  Widget _buildReviewState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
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
                    child: AutoSizeText(
                      _bannerMessage!,
                      style: _text.bodyMedium?.copyWith(
                        color: AppColors.errorText,
                      ),
                      maxLines: 4,
                      minFontSize: 11,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text('تأكيد البيانات', style: _text.titleLarge),
          const SizedBox(height: 8),
          Text(
            'يرجى مراجعة تفاصيل طلبك أدناه قبل الإرسال النهائي.',
            style: _text.bodyMedium,
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
              border: Border.fromBorderSide(AppBorders.outline),
              boxShadow: const [AppDecorations.softShadow],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'عنوان الطلب',
                  style: _text.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 4),
                AutoSizeText(
                  _payload?['title']?.toString() ?? '',
                  style: _text.titleMedium,
                  maxLines: 3,
                  minFontSize: 12,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 16),
                const Divider(color: AppColors.border, height: 1),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text('القسم المستهدف', style: _text.bodyMedium),
                    ),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.pill),
                          border: Border.all(color: AppColors.priorityHigh),
                        ),
                        child: AutoSizeText(
                          _payload?['department_name']?.toString() ?? '',
                          style: _text.labelMedium?.copyWith(
                            color: AppColors.statusNew,
                          ),
                          maxLines: 2,
                          minFontSize: 10,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStickyBottomBar() {
    return Container(
      padding: const EdgeInsets.all(20.0),
      decoration: const BoxDecoration(
        color: AppColors.surface,
        border: Border(top: AppBorders.outline),
        boxShadow: [AppDecorations.softShadow],
      ),
      child: SafeArea(
        top: false,
        child: PrimaryGradientButton(
          label: 'متابعة الإرسال',
          icon: Icons.send,
          onPressed: (_isSubmitting || _payload == null || _cooldown.isActive)
              ? null
              : _showConfirmationSheet,
          isLoading: _isSubmitting,
        ),
      ),
    );
  }

  Widget _buildSuccessState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // 72dp Green Circle with White Check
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
            const SizedBox(height: 24),
            Text(
              'تم إرسال الطلب بنجاح',
              textAlign: TextAlign.center,
              style: _text.headlineLarge,
            ),
            const SizedBox(height: 8),
            AutoSizeText(
              'رقم الطلب الخاص بك هو #$_requestId. يمكنك متابعة حالة الطلب من صفحة طلباتي.',
              textAlign: TextAlign.center,
              style: _text.bodyLarge?.copyWith(color: AppColors.textSecondary),
              maxLines: 4,
              minFontSize: 12,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 40),

            // Actions
            Container(
              width: double.infinity,
              height: 58,
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(color: AppColors.primaryDark, width: 1),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  onTap: _requestId.isEmpty
                      ? null
                      : () {
                          // Drop the finished flow (New request → AI → here).
                          Navigator.pushNamedAndRemoveUntil(
                            context,
                            '/request_details',
                            (route) => route.isFirst,
                            arguments: _requestId,
                          );
                        },
                  child: Center(
                    child: Text(
                      'عرض الطلب',
                      style: _text.labelLarge?.copyWith(
                        color: AppColors.statusNew,
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            PrimaryGradientButton(
              label: 'العودة للرئيسية',
              icon: Icons.home,
              onPressed: () {
                Navigator.pushNamedAndRemoveUntil(
                  context,
                  '/home',
                  (route) => false,
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
