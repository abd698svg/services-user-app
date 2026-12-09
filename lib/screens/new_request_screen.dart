import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api.dart';
import '../core/helpers.dart';
import '../core/app_theme.dart';

/// Whether the AI has produced (or can produce) a department suggestion.
///
/// Per the API contract (v1.2, §9) AI classification is not available yet,
/// so `_tryAiClassification` always resolves to [unavailable] for now. The
/// enum exists so that once the endpoint ships, only that method changes.
enum AiClassificationStatus { checking, available, unavailable }

class NewRequestScreen extends StatefulWidget {
  const NewRequestScreen({super.key});

  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  bool _isLoading = false;
  String? _errorMessage;
  XFile? _pickedImage;
  String? _imageError;
  String? _attachmentId;

  // AI / department state
  AiClassificationStatus _aiStatus = AiClassificationStatus.checking;
  List<Map<String, dynamic>> _departments = [];
  bool _isLoadingDepartments = false;
  String? _departmentError;
  Map<String, String> _fieldErrors = const {};
  int? _selectedDepartmentId;

  // Idempotency (contract §5, §10). Regenerated on successful submit and
  // whenever the user edits the payload after a failed attempt.
  String _idempotencyKey = _generateUuid();

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _initialize() async {
    // Run both in parallel; the UI renders whichever finishes first.
    await Future.wait([_loadDepartments(), _tryAiClassification()]);
  }

  /// AI classification is *not* part of the current contract (v1.2 §9).
  /// When the endpoint ships, this method should:
  ///   - POST the title/description to the analysis endpoint
  ///   - on 200: set `_selectedDepartmentId` from the suggestion and
  ///     `_aiStatus = available`
  ///   - on any error/timeout: set `_aiStatus = unavailable` so the
  ///     manual picker below is shown.
  Future<void> _tryAiClassification() async {
    await Future.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      _aiStatus = AiClassificationStatus.unavailable;
    });
  }

  Future<void> _loadDepartments() async {
    if (!mounted) return;
    setState(() {
      _isLoadingDepartments = true;
      _departmentError = null;
    });

    try {
      final response = await Api.get('/departments')
          .timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;
      if (!mounted) return;

      if (response.statusCode == 200) {
        final data = Api.decode(response);
        final items = (data['data'] as List?) ?? const [];
        setState(() {
          _departments = items
              .whereType<Map>()
              .where((item) => item['id'] is int)
              .map<Map<String, dynamic>>((item) {
                return {
                  'id': item['id'] as int,
                  'slug': item['slug'] as String? ?? '',
                  'name': localized(item['name'], fallback: 'قسم'),
                };
              })
              .toList();
          _isLoadingDepartments = false;
        });
        return;
      }

      setState(() {
        _departmentError = 'تعذر تحميل قائمة الأقسام.';
        _isLoadingDepartments = false;
      });
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (mounted) {
        setState(() {
          _departmentError = 'تعذر الاتصال بالخادم لتحميل الأقسام.';
          _isLoadingDepartments = false;
        });
      }
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _departmentError = 'تعذر الاتصال بالخادم لتحميل الأقسام.';
          _isLoadingDepartments = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _departmentError = 'تعذر الاتصال بالخادم لتحميل الأقسام.';
          _isLoadingDepartments = false;
        });
      }
    }
  }

  IconData _departmentIconForSlug(String slug) {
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

  bool _attemptFailed = false;

  void _payloadEdited([String? field]) {
    if (_attemptFailed) {
      _idempotencyKey = _generateUuid();
    }
    setState(() {
      _attemptFailed = false;
      _errorMessage = null;
      if (field == null) {
        _fieldErrors = const {};
      } else {
        final updated = Map<String, String>.from(_fieldErrors);
        updated.remove(field);
        _fieldErrors = updated;
      }
    });
  }

  Future<void> _handleContinue() async {
    setState(() {
      _errorMessage = null;
      _fieldErrors = const {};
    });

    if (!_formKey.currentState!.validate()) return;

    if (_selectedDepartmentId == null) {
      setState(() => _errorMessage = 'يرجى اختيار القسم المسؤول عن طلبك.');
      return;
    }

    setState(() => _isLoading = true);

    if (_pickedImage != null && _attachmentId == null) {
      setState(() => _imageError = null);
      try {
        final up = await Api.upload(
          '/uploads',
          field: 'image',
          filePath: _pickedImage!.path,
        ).timeout(const Duration(seconds: 10));

        if (!mounted) return;
        if (await Api.handleUnauthorized(context, up)) return;

        if (up.statusCode == 201) {
          final uploadData = Api.decode(up);
          final upload = uploadData['upload'];
          final id = upload is Map ? upload['id']?.toString() : null;
          if (id == null || id.isEmpty) {
            setState(() {
              _isLoading = false;
              _errorMessage = 'تعذر رفع الصورة، يرجى المحاولة مرة أخرى.';
            });
            return;
          }
          setState(() => _attachmentId = id);
        } else if (up.statusCode == 422) {
          final imageMessage = fieldErrors(Api.decode(up))['image'];
          setState(() {
            _isLoading = false;
            _imageError = imageMessage ?? 'تعذر رفع الصورة، اختر صورة أخرى';
          });
          return;
        } else if (up.statusCode == 429) {
          final seconds = Api.retryAfterSeconds(up);
          setState(() {
            _isLoading = false;
            _errorMessage = seconds == null
                ? 'محاولات كثيرة، يرجى الانتظار قليلاً.'
                : 'طلبات كثيرة. يرجى المحاولة بعد $seconds ثانية.';
          });
          return;
        } else {
          setState(() {
            _isLoading = false;
            _errorMessage = 'تعذر رفع الصورة، يرجى المحاولة مرة أخرى.';
          });
          return;
        }
      } on SessionExpired {
        if (mounted) await Api.expireSession(context);
      } on SocketException {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'تعذر رفع الصورة، يرجى المحاولة مرة أخرى.';
          });
        }
        return;
      } on TimeoutException {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'تعذر رفع الصورة، يرجى المحاولة مرة أخرى.';
          });
        }
        return;
      } catch (_) {
        if (mounted) {
          setState(() {
            _isLoading = false;
            _errorMessage = 'تعذر رفع الصورة، يرجى المحاولة مرة أخرى.';
          });
        }
        return;
      }
    }

    final body = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'location': _locationController.text.trim().isEmpty
          ? null
          : _locationController.text.trim(),
      'department_id': _selectedDepartmentId,
      'attachment_id': _attachmentId,
    };

    try {
      final response = await Api.post(
        '/requests',
        body: body,
        headers: {'Idempotency-Key': _idempotencyKey},
      ).timeout(const Duration(seconds: 10));

      if (!mounted) return;
      if (await Api.handleUnauthorized(context, response)) return;

      if (response.statusCode == 200 || response.statusCode == 201) {
        setState(() {
          _isLoading = false;
          _attemptFailed = false;
          _idempotencyKey = _generateUuid();
        });
        if (!mounted) return;
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('تم إرسال الطلب بنجاح')));
        Navigator.pushReplacementNamed(context, '/my_requests');
        return;
      }

      final code = Api.errorCode(response);
      final data = Api.decode(response);

      if (response.statusCode == 409 || code == 'idempotency_key_reused') {
        setState(() {
          _attemptFailed = true;
          _isLoading = false;
          _idempotencyKey = _generateUuid();
          _errorMessage =
              'تم استخدام مفتاح الإرسال مسبقاً، يرجى إرسال الطلب مرة أخرى.';
        });
        return;
      }

      if (response.statusCode == 422) {
        setState(() {
          _attemptFailed = true;
          _isLoading = false;
          _fieldErrors = fieldErrors(data);

          final attachmentError = _fieldErrors['attachment_id'];
          if (attachmentError != null) {
            _attachmentId = null;
            _idempotencyKey = _generateUuid();
            _imageError = attachmentError;
            _fieldErrors = const {};
            _errorMessage = null;
            return;
          }

          const inlineKeys = {
            'title',
            'description',
            'location',
            'department_id',
          };
          final other = _fieldErrors.entries
              .where((e) => !inlineKeys.contains(e.key))
              .map((e) => e.value)
              .toList();

          if (other.isNotEmpty) {
            _errorMessage = other.join('\n');
          } else if (_fieldErrors.isEmpty) {
            _errorMessage = messageForCode(
              code,
              fallback: data['message']?.toString(),
            );
          } else {
            _errorMessage = null;
          }
        });
        return;
      }

      if (response.statusCode == 429) {
        final seconds = Api.retryAfterSeconds(response);
        setState(() {
          _attemptFailed = true;
          _isLoading = false;
          _errorMessage = seconds == null
              ? messageForCode(code)
              : 'طلبات كثيرة. يرجى المحاولة بعد $seconds ثانية.';
        });
        return;
      }

      setState(() {
        _attemptFailed = true;
        _isLoading = false;
        if (response.statusCode >= 500) {
          _errorMessage = 'تعذر إرسال الطلب. يرجى المحاولة مرة أخرى.';
        } else {
          _errorMessage = messageForCode(
            code,
            fallback: data['message']?.toString(),
          );
        }
      });
    } on SessionExpired {
      if (mounted) await Api.expireSession(context);
    } on SocketException {
      if (mounted) {
        setState(() {
          _attemptFailed = true;
          _errorMessage = 'تعذر الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
          _isLoading = false;
        });
      }
    } on TimeoutException {
      if (mounted) {
        setState(() {
          _attemptFailed = true;
          _errorMessage = 'تعذر الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
          _isLoading = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _attemptFailed = true;
          _errorMessage = 'تعذر الاتصال بالخادم. يرجى المحاولة مرة أخرى.';
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _pickImage() async {
    if (_isLoading) return;

    try {
      final file = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 1600,
        maxHeight: 1600,
        imageQuality: 80,
      );
      if (file == null || !mounted) return;

      final extension = file.name.split('.').last.toLowerCase();
      if (!{'jpg', 'jpeg', 'png', 'webp'}.contains(extension)) {
        setState(() {
          _imageError = 'نوع الصورة غير مدعوم. المسموح: JPG أو PNG أو WebP';
        });
        return;
      }

      final size = await file.length();
      if (!mounted) return;
      if (size > 5 * 1024 * 1024) {
        setState(() {
          _imageError = 'حجم الصورة يتجاوز 5 ميغابايت';
        });
        return;
      }

      _payloadEdited();
      setState(() {
        _pickedImage = file;
        _attachmentId = null;
        _imageError = null;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _imageError = 'تعذر اختيار الصورة. يرجى المحاولة مرة أخرى.';
      });
    }
  }

  String _imageSizeLabel(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).round()} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  static String _generateUuid() {
    // Simple v4-shaped UUID. Prefer the `uuid` package in production.
    final rand = Random.secure();
    final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    final hex = bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
    return '${hex.substring(0, 8)}-${hex.substring(8, 12)}-'
        '${hex.substring(12, 16)}-${hex.substring(16, 20)}-'
        '${hex.substring(20)}';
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
          title: const Text(
            'طلب جديد',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: AppColors.ink,
            ),
          ),
          centerTitle: true,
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
                    'صف مشكلتك أو استفسارك',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'سيساعدك فريقنا في توجيه طلبك إلى القسم المختص. يرجى تقديم أكبر قدر من التفاصيل.',
                    style: TextStyle(
                      fontSize: 14,
                      height: 1.5,
                      color: AppColors.inkMuted,
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Title
                  TextFormField(
                    controller: _titleController,
                    onChanged: (_) => _payloadEdited('title'),
                    textInputAction: TextInputAction.next,
                    style: const TextStyle(fontSize: 16, color: AppColors.ink),
                    decoration: InputDecoration(
                      labelText: 'عنوان الطلب',
                      errorText: _fieldErrors['title'],
                      hintText: 'مثال: مشكلة في الاتصال بالشبكة',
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
                        vertical: 18,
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
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        borderSide: BorderSide(
                          color: AppColors.error,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'الرجاء إدخال عنوان الطلب'
                        : null,
                  ),
                  const SizedBox(height: 16),

                  // Description
                  TextFormField(
                    controller: _descriptionController,
                    onChanged: (_) => _payloadEdited('description'),
                    maxLines: 6,
                    minLines: 4,
                    textInputAction: TextInputAction.newline,
                    style: const TextStyle(fontSize: 16, color: AppColors.ink),
                    decoration: InputDecoration(
                      labelText: 'وصف المشكلة أو الاستفسار',
                      errorText: _fieldErrors['description'],
                      alignLabelWithHint: true,
                      hintText: 'يرجى وصف ما حدث، ومتى بدأ، وأين يقع المكان. كلما زادت التفاصيل، كان التوجيه أدق.',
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
                      errorBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        borderSide: BorderSide(
                          color: AppColors.error,
                          width: 2,
                        ),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'الرجاء إدخال وصف للمشكلة'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: const [
                      Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'سنحاول تحديد القسم المناسب تلقائياً بناءً على وصفك.',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.statusUnknown,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Location
                  TextFormField(
                    controller: _locationController,
                    onChanged: (_) => _payloadEdited('location'),
                    textInputAction: TextInputAction.done,
                    style: const TextStyle(fontSize: 16, color: AppColors.ink),
                    decoration: InputDecoration(
                      labelText: 'الموقع (اختياري)',
                      errorText: _fieldErrors['location'],
                      hintText:
                          'مثال: مبنى كلية الهندسة، الطابق الثاني، مختبر 204',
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
                        vertical: 18,
                      ),
                      prefixIcon: const Icon(
                        Icons.location_on_outlined,
                        color: AppColors.statusUnknown,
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

                  // ---------------------------------------------------------------
                  // NEW: manual department picker (fallback when AI is unavailable)
                  // ---------------------------------------------------------------
                  if (_aiStatus != AiClassificationStatus.available) ...[
                    const SizedBox(height: 24),
                    _buildDepartmentPicker(),
                  ],

                  const SizedBox(height: 24),

                  // Attachment
                  const Text(
                    'إرفاق صورة (اختياري)',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.ink,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (_pickedImage == null)
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        width: double.infinity,
                        height: 100,
                        decoration: BoxDecoration(
                          color: AppColors.primarySoft,
                          borderRadius: BorderRadius.circular(AppRadius.input),
                          border: Border.all(
                            color: AppColors.priorityHigh,
                            width: 1.5,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: const [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 32,
                              color: AppColors.statusNew,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'اضغط لاختيار صورة من جهازك',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.statusNew,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        border: Border.all(
                          color: AppColors.taupe.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.taupe.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.file(
                                File(_pickedImage!.path),
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(
                                      Icons.image,
                                      color: AppColors.taupe,
                                    ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              _pickedImage!.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.ink,
                              ),
                            ),
                          ),
                          FutureBuilder<int>(
                            future: _pickedImage!.length(),
                            builder: (context, snapshot) {
                              if (!snapshot.hasData) {
                                return const SizedBox.shrink();
                              }
                              final label = _imageSizeLabel(snapshot.data!);
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: Text(
                                  label,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: AppColors.statusUnknown,
                                  ),
                                ),
                              );
                            },
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: AppColors.error,
                            ),
                            onPressed: () {
                              _payloadEdited();
                              setState(() {
                                _pickedImage = null;
                                _attachmentId = null;
                                _imageError = null;
                              });
                            },
                          ),
                        ],
                      ),
                    ),
                  if (_imageError != null) ...[
                    const SizedBox(height: 8),
                    Text(
                      _imageError!,
                      style: const TextStyle(
                        fontSize: 13,
                        color: AppColors.error,
                      ),
                    ),
                  ],
                  const SizedBox(height: 32),

                  // Form-level error banner
                  if (_errorMessage != null) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.error.withValues(alpha: 0.08),
                        border: Border.all(
                          color: AppColors.error.withValues(alpha: 0.35),
                        ),
                        borderRadius: BorderRadius.circular(AppRadius.input),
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
                              _errorMessage!,
                              style: const TextStyle(
                                fontSize: 14,
                                color: AppColors.error,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Continue button — disabled until a department is picked
                  Container(
                    height: 52,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.input),
                      color: _selectedDepartmentId == null
                          ? AppColors.taupe.withValues(alpha: 0.18)
                          : AppColors.statusInProgress,
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        onTap: (_isLoading || _selectedDepartmentId == null)
                            ? null
                            : _handleContinue,
                        child: Center(
                          child: _isLoading
                              ? const SizedBox(
                                  width: 24,
                                  height: 24,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  'متابعة',
                                  style: TextStyle(
                                    fontSize: 16,
                                    height: 22 / 16,
                                    fontWeight: FontWeight.w700,
                                    color: _selectedDepartmentId == null
                                        ? AppColors.taupe
                                        : Colors.white,
                                  ),
                                ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Department picker widgets
  // ---------------------------------------------------------------------------

  Widget _buildDepartmentPicker() {
    if (_isLoadingDepartments || _aiStatus == AiClassificationStatus.checking) {
      return Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(color: AppColors.taupe.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: const [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.primary,
              ),
            ),
            SizedBox(width: 12),
            Text(
              'جارٍ تجهيز قائمة الأقسام...',
              style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
            ),
          ],
        ),
      );
    }

    if (_departmentError != null) {
      return Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(AppRadius.input),
          border: Border.all(color: AppColors.error.withValues(alpha: 0.35)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              _departmentError!,
              style: const TextStyle(fontSize: 14, color: AppColors.error),
            ),
            const SizedBox(height: 8),
            TextButton.icon(
              onPressed: _loadDepartments,
              icon: const Icon(
                Icons.refresh,
                color: AppColors.statusNew,
                size: 18,
              ),
              label: const Text(
                'إعادة المحاولة',
                style: TextStyle(color: AppColors.statusNew),
              ),
            ),
          ],
        ),
      );
    }

    if (_departments.isEmpty) {
      return const Text(
        'لا توجد أقسام متاحة حالياً.',
        style: TextStyle(fontSize: 14, color: AppColors.inkMuted),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: const [
            Icon(Icons.info_outline, size: 18, color: AppColors.primary),
            SizedBox(width: 6),
            Expanded(
              child: Text(
                'لم نتمكن من تحديد القسم تلقائياً. يرجى اختيار القسم الأقرب لطبيعة طلبك:',
                style: TextStyle(
                  fontSize: 14,
                  height: 1.5,
                  color: AppColors.inkMuted,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_fieldErrors['department_id'] != null)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              _fieldErrors['department_id']!,
              style: const TextStyle(fontSize: 13, color: AppColors.error),
            ),
          ),
        ..._departments.map(_buildDepartmentCard),
      ],
    );
  }

  Widget _buildDepartmentCard(Map<String, dynamic> dept) {
    final id = dept['id'] as int;
    final isSelected = _selectedDepartmentId == id;
    final icon = _departmentIconForSlug(dept['slug'] as String? ?? '');

    return GestureDetector(
      onTap: () {
        _payloadEdited("department_id");
        setState(() => _selectedDepartmentId = id);
      },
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
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.primarySoft,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: AppColors.statusNew, size: 22),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                dept['name'] as String? ?? '',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: AppColors.ink,
                ),
              ),
            ),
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
