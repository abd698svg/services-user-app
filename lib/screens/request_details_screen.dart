import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../core/api.dart';
import '../core/helpers.dart';

class RequestDetailsScreen extends StatefulWidget {
  const RequestDetailsScreen({super.key});

  @override
  State<RequestDetailsScreen> createState() => _RequestDetailsScreenState();
}

class _RequestDetailsScreenState extends State<RequestDetailsScreen> {
  bool _isLoading = true;
  bool _hasError = false;
  bool _started = false;
  bool _hasLoadedOnce = false;
  dynamic _requestId;
  Map<String, dynamic> _item = <String, dynamic>{};

  Uint8List? _attachmentBytes;
  bool _isAttachmentLoading = false;
  bool _hasAttachmentError = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;

    final arguments = ModalRoute.of(context)?.settings.arguments;
    _requestId = arguments;
    if (_requestId == null || _requestId.toString().isEmpty) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
      return;
    }
    _fetchRequestDetails();
  }

  Future<void> _fetchRequestDetails() async {
    if (!_hasLoadedOnce) {
      setState(() {
        _isLoading = true;
        _hasError = false;
      });
    } else {
      setState(() {
        _hasError = false;
      });
    }

    if (_requestId == null) {
      setState(() {
        _isLoading = false;
        _hasError = true;
      });
      return;
    }

    try {
      final response = await Api.get('/requests/$_requestId');

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final request = data['request'];
        if (request is! Map) {
          if (!mounted) return;
          setState(() {
            _hasError = true;
            _isLoading = false;
          });
          return;
        }

        if (!mounted) return;
        setState(() {
          _item = Map<String, dynamic>.from(request);
          _attachmentBytes = null;
          _isAttachmentLoading = false;
          _hasAttachmentError = false;
          _isLoading = false;
          _hasError = false;
          _hasLoadedOnce = true;
        });
        if (_item['attachment'] is Map) {
          await _fetchAttachment();
        }
        return;
      }

      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasError = true;
        _isLoading = false;
      });
    }
  }

  Future<void> _fetchAttachment() async {
    if (!mounted) return;
    setState(() {
      _isAttachmentLoading = true;
      _hasAttachmentError = false;
      _attachmentBytes = null;
    });

    try {
      final response = await Api.get('/requests/$_requestId/attachment');

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 200) {
        setState(() {
          _attachmentBytes = response.bodyBytes;
          _isAttachmentLoading = false;
          _hasAttachmentError = false;
        });
        return;
      }

      setState(() {
        _isAttachmentLoading = false;
        _hasAttachmentError = true;
      });
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isAttachmentLoading = false;
        _hasAttachmentError = true;
      });
    }
  }

  String _statusLabel() {
    return _item['status']?.toString() ?? '';
  }

  String _stringValue(dynamic value, {String fallback = ''}) {
    if (value is String && value.isNotEmpty) return value;
    return fallback;
  }

  String _priorityLabel() => _item['priority']?.toString() ?? '';

  String _departmentName() {
    final department = _item['department'];
    if (department is Map) return localized(department['name'], fallback: 'القسم');
    return 'القسم';
  }

  String _suggestedDepartmentName() {
    final suggested = _item['suggested_department'];
    if (suggested is Map) return localized(suggested['name'], fallback: 'غير مصنف');
    return 'غير مصنف';
  }

  String _typeName() {
    switch (_item['type']?.toString()) {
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

  String _categoryName() {
    final category = _item['category'];
    if (category is! Map) return 'غير مصنف';
    return localized(category['name'], fallback: _stringValue(category['key'], fallback: 'غير مصنف'));
  }

  String _statusTimelineLabel(dynamic status) {
    switch (status?.toString()) {
      case 'new':
        return 'جديد';
      case 'in_progress':
        return 'قيد التنفيذ';
      case 'resolved':
        return 'تم الحل';
      case 'closed':
        return 'مغلق';
      default:
        return 'غير معروف';
    }
  }

  String _formatEventDate(dynamic value) {
    final date = DateTime.tryParse(_stringValue(value))?.toLocal();
    if (date == null) return '';
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} $hour:$minute';
  }

  String _formatIsoDate(dynamic value) {
    if (value is! String || value.isEmpty) return '';
    final date = DateTime.tryParse(value)?.toLocal();
    if (date == null) return '';
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${date.day}/${date.month}/${date.year} $hour:$minute';
  }

  List<_TimelineItem> _timelineItems() {
    final timelineValue = _item['timeline'];
    if (timelineValue is! List) return <_TimelineItem>[];

    final items = <_TimelineItem>[];
    for (final rawEvent in timelineValue) {
      if (rawEvent is! Map) continue;
      final event = Map<String, dynamic>.from(rawEvent);
      final date = _formatEventDate(event['created_at']);

      switch (event['type']?.toString()) {
        case 'created':
          items.add(_TimelineItem(title: 'تم إنشاء الطلب', detail: '', date: date, isRedirect: false));
          break;
        case 'status_changed':
          items.add(_TimelineItem(
            title: 'تغيير حالة الطلب',
            detail: 'الحالة الجديدة: ${_statusTimelineLabel(event['to_status'])}',
            date: date,
            isRedirect: false,
          ));
          break;
        case 'redirected':
          final from = event['from_department'];
          final to = event['to_department'];
          final fromName = from is Map ? localized(from['name'], fallback: 'القسم') : 'القسم';
          final toName = to is Map ? localized(to['name'], fallback: 'القسم') : 'القسم';
          items.add(_TimelineItem(
            title: 'إعادة توجيه الطلب',
            detail: 'من $fromName إلى $toName',
            date: date,
            isRedirect: true,
          ));
          break;
        case 'note':
          items.add(_TimelineItem(
            title: 'ملاحظة من القسم',
            detail: _stringValue(event['message']),
            date: date,
            isRedirect: false,
          ));
          break;
      }
    }
    return items;
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFFFFBF7),
        appBar: AppBar(
          backgroundColor: Colors.white,
          elevation: 0,
          scrolledUnderElevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Color(0xFF1C1917)),
            onPressed: () => Navigator.pop(context),
          ),
          title: const Text(
            'تفاصيل الطلب',
            style: TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1C1917),
            ),
          ),
          centerTitle: true,
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh, color: Color(0xFF1C1917)),
              onPressed: _fetchRequestDetails,
            ),
          ],
          bottom: const PreferredSize(
            preferredSize: Size.fromHeight(1),
            child: Divider(color: Color(0xFFF1E7DD), height: 1, thickness: 1),
          ),
        ),
        body: _isLoading
            ? _buildLoadingState()
            : _hasError
                ? _buildErrorState()
                : _buildContent(),
      ),
    );
  }

  Widget _buildContent() {
    return RefreshIndicator(
      onRefresh: _fetchRequestDetails,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 1. Request Information
            _buildSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '#${_item['id']}',
                        style: const TextStyle(
                          fontFamily: 'IBM Plex Sans Arabic',
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFFC2410C),
                        ),
                      ),
                      if (_priorityLabel().isNotEmpty &&
                          const {'high', 'medium', 'low'}
                              .contains(_priorityLabel()))
                        _buildPriorityChip(_priorityLabel()),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _item['title'],
                    style: const TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1C1917),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Divider(color: Color(0xFFF1E7DD), height: 1),
                  const SizedBox(height: 16),
                  Text(
                    _item['description'],
                    style: const TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 14,
                      height: 1.6,
                      color: Color(0xFF57534E),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_formatIsoDate(_item['created_at']).isNotEmpty)
                    _buildInfoRow(Icons.calendar_today_outlined, _formatIsoDate(_item['created_at'])),
                  if (_stringValue(_item['location']).isNotEmpty) ...[
                    _buildInfoRow(Icons.location_on_outlined, _stringValue(_item['location'])),
                    const SizedBox(height: 8),
                  ],
                  if (_item['attachment'] is Map) ...[
                    const SizedBox(height: 16),
                    _buildAttachment(),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 2. Classification Information
            _buildSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'معلومات التصنيف',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1C1917),
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildClassificationRow('نوع الطلب', _typeName()),
                  const SizedBox(height: 8),
                  _buildClassificationRow('الفئة', _categoryName()),
                  const SizedBox(height: 12),
                  // Suggested Department Tag
                  if (_item['suggested_department'] is Map) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF7ED),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFFFED7AA)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.business_outlined, size: 16, color: Color(0xFFF97316)),
                          const SizedBox(width: 6),
                          Text(
                            'القسم المقترح: ${_suggestedDepartmentName()}',
                            style: const TextStyle(
                              fontFamily: 'IBM Plex Sans Arabic',
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF9A3412),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 3. Current State
            _buildSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'الحالة الحالية',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1C1917),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _buildStatusBadge(_statusLabel()),
                      if (_formatIsoDate(_item['updated_at']).isNotEmpty)
                        Text(
                          'آخر تحديث: ${_formatIsoDate(_item['updated_at'])}',
                          style: const TextStyle(
                            fontFamily: 'IBM Plex Sans Arabic',
                            fontSize: 12,
                            color: Color(0xFF78716C),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  _buildInfoRow(Icons.business_outlined, 'القسم المسؤول: ${_departmentName()}'),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // 4. Request Timeline
            _buildSectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'سجل الطلب',
                    style: TextStyle(
                      fontFamily: 'IBM Plex Sans Arabic',
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1C1917),
                    ),
                  ),
                  const SizedBox(height: 16),
                  _buildTimeline(),
                ],
              ),
            ),
            const SizedBox(height: 24),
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
      child: child,
    );
  }

  Widget _buildInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF78716C)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontFamily: 'IBM Plex Sans Arabic',
              fontSize: 14,
              color: Color(0xFF57534E),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildClassificationRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 14,
            color: Color(0xFF78716C),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF1C1917),
          ),
        ),
      ],
    );
  }

  Widget _buildPriorityChip(String priority) {
    Color bgColor;
    Color textColor;
    String label;

    switch (priority) {
      case 'high':
        bgColor = const Color(0xFFFED7AA); // orange-200
        textColor = const Color(0xFF9A3412); // orange-800
        label = 'أولوية عالية';
        break;
      case 'medium':
        bgColor = const Color(0xFFFFEDD5); // orange-100
        textColor = const Color(0xFF9A3412);
        label = 'أولوية متوسطة';
        break;
      case 'low':
        bgColor = Colors.transparent;
        textColor = const Color(0xFFC2410C);
        label = 'أولوية منخفضة';
        break;
      default:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: priority == 'low' ? const Color(0xFFFDBA74) : Colors.transparent,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontFamily: 'IBM Plex Sans Arabic',
          fontSize: 12,
          fontWeight: priority == 'high' ? FontWeight.w700 : FontWeight.w500,
          color: textColor,
        ),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color bgColor;
    Color textColor;
    Color? borderColor;
    IconData icon;
    String label;
    bool isGradient = false;

    switch (status) {
      case 'new':
        bgColor = Colors.white;
        textColor = const Color(0xFFC2410C);
        borderColor = const Color(0xFFFDBA74);
        icon = Icons.fiber_new;
        label = 'جديد';
        break;
      case 'in_progress':
        isGradient = true;
        bgColor = Colors.transparent;
        textColor = Colors.white;
        borderColor = Colors.transparent;
        icon = Icons.autorenew;
        label = 'قيد التنفيذ';
        break;
      case 'resolved':
        bgColor = const Color(0xFFF0FDF4);
        textColor = const Color(0xFF166534);
        borderColor = Colors.transparent;
        icon = Icons.check_circle;
        label = 'تم الحل';
        break;
      case 'closed':
        bgColor = const Color(0xFFF5F0EA);
        textColor = const Color(0xFF57534E);
        borderColor = Colors.transparent;
        icon = Icons.lock;
        label = 'مغلق';
        break;
      default:
        bgColor = const Color(0xFFF5F0EA);
        textColor = const Color(0xFF57534E);
        borderColor = Colors.transparent;
        icon = Icons.help_outline;
        label = 'غير معروف';
        break;
    }

    Widget content = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: textColor),
        const SizedBox(width: 6),
        Text(
          label,
          style: TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: textColor,
          ),
        ),
      ],
    );

    if (isGradient) {
      return Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
          ),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Center(child: content),
      );
    }

    return Container(
      height: 32,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor ?? Colors.transparent, width: 1),
      ),
      child: Center(child: content),
    );
  }

  Widget _buildTimeline() {
    final items = _timelineItems();
    if (items.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Text(
          'لا يوجد سجل متاح لهذا الطلب.',
          style: const TextStyle(
            fontFamily: 'IBM Plex Sans Arabic',
            fontSize: 14,
            color: Color(0xFF57534E),
          ),
        ),
      );
    }

    return Column(
      children: List.generate(items.length, (index) {
        final item = items[index];
        final isLast = index == items.length - 1;
        final isLatest = index == items.length - 1;

        return IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SizedBox(
                width: 24,
                child: Column(
                  children: [
                    Container(
                      width: isLatest ? 24 : 16,
                      height: isLatest ? 24 : 16,
                      margin: EdgeInsets.only(top: isLatest ? 0 : 4),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: isLatest
                            ? const LinearGradient(
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                                colors: [Color(0xFFF26B0F), Color(0xFFD9480F)],
                              )
                            : null,
                        color: isLatest ? null : const Color(0xFFF97316),
                      ),
                    ),
                    if (!isLast)
                      Expanded(
                        child: Container(width: 2, color: const Color(0xFFFED7AA)),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Padding(
                  padding: EdgeInsets.only(bottom: isLast ? 0 : 24.0, top: isLatest ? 0 : 2),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: TextStyle(
                          fontFamily: 'IBM Plex Sans Arabic',
                          fontSize: 16,
                          fontWeight: isLatest ? FontWeight.w700 : FontWeight.w600,
                          color: isLatest ? const Color(0xFF1C1917) : const Color(0xFF57534E),
                        ),
                      ),
                      const SizedBox(height: 4),
                      if (item.isRedirect)
                        Row(
                          children: [
                            const Icon(Icons.swap_horiz, size: 16, color: Color(0xFFC2410C)),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                item.detail,
                                style: const TextStyle(
                                  fontFamily: 'IBM Plex Sans Arabic',
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: Color(0xFFC2410C),
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        Text(
                          item.detail,
                          style: const TextStyle(
                            fontFamily: 'IBM Plex Sans Arabic',
                            fontSize: 14,
                            color: Color(0xFF57534E),
                          ),
                        ),
                      const SizedBox(height: 8),
                      Text(
                        item.date,
                        style: const TextStyle(
                          fontFamily: 'IBM Plex Sans Arabic',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF78716C),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      }),
    );
  }

  Widget _buildLoadingState() {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        children: [
          Container(
            height: 200,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 120,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
          const SizedBox(height: 16),
          Container(
            height: 150,
            decoration: BoxDecoration(
              color: const Color(0xFFFFF7ED),
              borderRadius: BorderRadius.circular(20),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFFFEF2F2),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.error_outline,
                size: 36,
                color: Color(0xFFDC2626),
              ),
            ),
            const SizedBox(height: 24),
            const Text(
              'تعذر تحميل تفاصيل الطلب',
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 18,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1C1917),
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'ليس لديك صلاحية للوصول إلى هذا الطلب أو حدث خطأ في الاتصال.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 14,
                color: Color(0xFF57534E),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: 160,
              height: 52,
              child: OutlinedButton(
                onPressed: _fetchRequestDetails,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFC2410C), width: 1.5),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'إعادة المحاولة',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFC2410C),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _attachmentSizeLabel() {
    final attachment = _item['attachment'];
    if (attachment is! Map) return '';
    final size = attachment['size'];
    if (size is! num) return '';

    final bytes = size.toDouble();
    if (bytes >= 1024 * 1024) {
      final mb = bytes / (1024 * 1024);
      return mb >= 10 ? '${mb.toStringAsFixed(0)} MB' : '${mb.toStringAsFixed(1)} MB';
    }
    if (bytes >= 1024) {
      final kb = bytes / 1024;
      return kb >= 10 ? '${kb.toStringAsFixed(0)} KB' : '${kb.toStringAsFixed(1)} KB';
    }
    return '${bytes.toStringAsFixed(0)} B';
  }

  void _showAttachmentDialog() {
    final bytes = _attachmentBytes;
    if (bytes == null) return;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => Dialog(
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          children: [
            Center(
              child: InteractiveViewer(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Center(
                    child: Text(
                      'تعذر تحميل المرفق',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        color: Color(0xFF57534E),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Positioned.directional(
              textDirection: Directionality.of(dialogContext),
              top: 8,
              end: 8,
              child: IconButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                icon: const Icon(Icons.close),
                color: const Color(0xFF1C1917),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttachment() {
    if (_isAttachmentLoading) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFED7AA)),
        ),
        child: const Center(
          child: CircularProgressIndicator(
            valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFC2410C)),
          ),
        ),
      );
    }

    if (_hasAttachmentError || _attachmentBytes == null) {
      return Container(
        height: 120,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFED7AA)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 24, color: Color(0xFFDC2626)),
            const SizedBox(height: 8),
            const Text(
              'تعذر تحميل المرفق',
              style: TextStyle(
                fontFamily: 'IBM Plex Sans Arabic',
                fontSize: 14,
                color: Color(0xFF57534E),
              ),
            ),
            const SizedBox(height: 8),
            SizedBox(
              width: 120,
              height: 36,
              child: OutlinedButton(
                onPressed: _fetchAttachment,
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Color(0xFFC2410C), width: 1.5),
                  shape: const StadiumBorder(),
                ),
                child: const Text(
                  'إعادة المحاولة',
                  style: TextStyle(
                    fontFamily: 'IBM Plex Sans Arabic',
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFFC2410C),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return GestureDetector(
      onTap: _showAttachmentDialog,
      child: Container(
        height: 120,
        decoration: BoxDecoration(
          color: const Color(0xFFFFF7ED),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFED7AA)),
        ),
        child: Row(
          children: [
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                image: DecorationImage(
                  image: MemoryImage(_attachmentBytes!),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text(
                      'صورة مرفقة',
                      style: TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: Color(0xFF1C1917),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'حجم الملف: ${_attachmentSizeLabel()}',
                      style: const TextStyle(
                        fontFamily: 'IBM Plex Sans Arabic',
                        fontSize: 12,
                        color: Color(0xFF57534E),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TimelineItem {
  const _TimelineItem({
    required this.title,
    required this.detail,
    required this.date,
    required this.isRedirect,
  });

  final String title;
  final String detail;
  final String date;
  final bool isRedirect;
}
