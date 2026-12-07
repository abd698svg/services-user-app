import 'dart:async';
import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/helpers.dart';

class ConfirmSubmissionScreen extends StatefulWidget {
  const ConfirmSubmissionScreen({Key? key}) : super(key: key);

  @override
  State<ConfirmSubmissionScreen> createState() => _ConfirmSubmissionScreenState();
}

class _ConfirmSubmissionScreenState extends State<ConfirmSubmissionScreen> {
  bool _isSubmitting = false;
  bool _isSuccess = false;
  String? _errorMessage;
  String _requestId = '';

  Map<String, dynamic>? _payload;
  bool _argsLoaded = false;
  late String _idempotencyKey = _generateUuid();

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
        _errorMessage = 'لا توجد بيانات طلب لإرسالها. يرجى إنشاء الطلب من جديد.';
      }
      _argsLoaded = true;
    }
  }

  Future<void> _submitRequest() async {
    if (_isSubmitting || _payload == null) return;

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
        final errors = fieldErrors(body);
        setState(() {
          _isSubmitting = false;
          _errorMessage = errors.isNotEmpty
              ? errors.values.join('\n')
              : messageForCode(code, fallback: body['message']?.toString());
        });
      } else if (response.statusCode == 429) {
        final seconds = Api.retryAfterSeconds(response);
        setState(() {
          _isSubmitting = false;
          _errorMessage = seconds != null
              ? 'طلبات كثيرة. يرجى المحاولة بعد $seconds ثانية.'
              : messageForCode(code);
        });
      } else if (response.statusCode >= 500) {
        setState(() {
          _isSubmitting = false;
          _errorMessage = 'تعذر إرسال الطلب. يرجى المحاولة مرة أخرى.';
        });
      } else {
        setState(() {
          _isSubmitting = false;
          _errorMessage = messageForCode(code, fallback: body['message']?.toString());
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
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              boxShadow: [
                BoxShadow(
                  color: Color(0x1AC2410C), // elevation level 2
                  blurRadius: 24,
                  offset: Offset(0, -8),
                ),
              ],
            ),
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
                      color: const Color(0xFFFED7AA), // orange-200
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'تأكيد الإرسال',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1C1917),
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFF7ED), // orange-50
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _payload?['title']?.toString() ?? '',
                        style: const TextStyle(
                          fontFamily: 'IBM Plex Sans Arabic',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1C1917),
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          const Icon(Icons.business_outlined, size: 16, color: Color(0xFFC2410C)),
                          const SizedBox(width: 4),
                          Text(
                            'القسم المستهدف: ${_payload?['department_name']?.toString() ?? ''}',
                            style: const TextStyle(
                              fontFamily: 'IBM Plex Sans Arabic',
                              fontSize: 14,
                              color: Color(0xFFC2410C),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'سيتم إرسال طلبك إلى القسم المسؤول لمتابعته. هل أنت متأكد من رغبتك في الإرسال؟',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 14,
                    height: 1.5,
                    color: Color(0xFF57534E),
                  ),
                ),
                const SizedBox(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: const Color(0xFFEA580C), width: 1.5),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () => Navigator.of(sheetContext).pop(),
                            child: const Center(
                              child: Text(
                                'إلغاء',
                                style: TextStyle(
                                  fontFamily: 'IBM Plex Sans Arabic',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFFC2410C),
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
                      child: Container(
                        height: 52,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(14),
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
                          ),
                        ),
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(14),
                            onTap: () {
                              Navigator.of(sheetContext).pop();
                              _submitRequest();
                            },
                            child: const Center(
                              child: Text(
                                'إرسال الطلب',
                                style: TextStyle(
                                  fontFamily: 'IBM Plex Sans Arabic',
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: MediaQuery.of(sheetContext).padding.bottom),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFBF7),
        appBar: _isSuccess
            ? null
            : AppBar(
                backgroundColor: Colors.white,
                elevation: 0,
                scrolledUnderElevation: 0,
                leading: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Color(0xFF1C1917)),
                  onPressed: () => Navigator.pop(context),
                ),
                title: const Text(
                  'مراجعة الطلب',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1C1917),
                  ),
                ),
                centerTitle: true,
                bottom: const PreferredSize(
                  preferredSize: Size.fromHeight(1),
                  child: Divider(color: Color(0xFFF1E7DD), height: 1, thickness: 1),
                ),
              ),
        body: _isSuccess ? _buildSuccessState() : _buildReviewState(),
        bottomNavigationBar: !_isSuccess ? _buildStickyBottomBar() : null,
      ),
    );
  }

  Widget _buildReviewState() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_errorMessage != null) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFEF2F2),
                border: Border.all(color: const Color(0xFFFCA5A5)),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  const Icon(Icons.error_outline, color: Color(0xFFDC2626), size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _errorMessage!,
                      style: const TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        color: Color(0xFF991B1B),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          const Text(
            'تأكيد البيانات',
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1C1917),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'يرجى مراجعة تفاصيل طلبك أدناه قبل الإرسال النهائي.',
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 14,
              color: Color(0xFF57534E),
            ),
          ),
          const SizedBox(height: 24),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFFF1E7DD)),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x0F7C2D12),
                  blurRadius: 8,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'عنوان الطلب',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 12,
                    color: Color(0xFF78716C),
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _payload?['title']?.toString() ?? '',
                  style: const TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1C1917),
                  ),
                ),
                const SizedBox(height: 16),
                const Divider(color: Color(0xFFF1E7DD), height: 1),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'القسم المستهدف',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        color: Color(0xFF78716C),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: Text(
                        _payload?['department_name']?.toString() ?? '',
                        style: const TextStyle(
                          fontFamily: 'IBM Plex Sans Arabic',
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFFC2410C),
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
        color: Colors.white,
        border: Border(top: BorderSide(color: Color(0xFFF1E7DD), width: 1)),
        boxShadow: [
          BoxShadow(
            color: Color(0x1AC2410C),
            blurRadius: 24,
            offset: Offset(0, -8),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Container(
          height: 52,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            gradient: const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
            ),
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: (_isSubmitting || _payload == null) ? null : _showConfirmationSheet,
              child: Center(
                child: _isSubmitting
                    ? const SizedBox(
                        width: 24,
                        height: 24,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2.5,
                        ),
                      )
                    : const Text(
                        'متابعة الإرسال',
                        style: TextStyle(
                          fontFamily: 'IBM Plex Sans Arabic',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
              ),
            ),
          ),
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
                color: Color(0xFF16A34A), // success solid
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.check,
                color: Colors.white,
                size: 36,
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'تم إرسال الطلب بنجاح',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 28,
                height: 38 / 28,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1C1917),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'رقم الطلب الخاص بك هو #$_requestId. يمكنك متابعة حالة الطلب من صفحة طلباتي.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 16,
                height: 1.5,
                color: Color(0xFF57534E),
              ),
            ),
            const SizedBox(height: 40),
            
            // Actions
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFEA580C), width: 1.5),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _requestId.isEmpty ? null : () {
                    Navigator.pushReplacementNamed(context, '/request_details', arguments: _requestId);
                  },
                  child: const Center(
                    child: Text(
                      'عرض الطلب',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFFC2410C),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              height: 52,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(14),
                gradient: const LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
                ),
              ),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    Navigator.pushNamedAndRemoveUntil(context, '/home', (route) => false);
                  },
                  child: const Center(
                    child: Text(
                      'العودة للرئيسية',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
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
}
