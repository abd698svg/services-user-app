import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import '../core/api.dart';
import '../core/helpers.dart';
import '../core/app_header.dart';
import '../core/app_theme.dart';
import '../core/widgets/primary_gradient_button.dart';

/// First step of the request flow (docs/request-flow.md §2): collects the
/// form, uploads the image (`POST /uploads`), then hands the **draft** to
/// AI analysis. It never calls `POST /requests` itself; Confirm submission does.
///
/// AI analysis pops `{'field_errors': Map<String, String>}` back here when the
/// server rejects a field (on analyze or on submit).
class NewRequestScreen extends StatefulWidget {
  const NewRequestScreen({super.key});

  @override
  State<NewRequestScreen> createState() => _NewRequestScreenState();
}

class _NewRequestScreenState extends State<NewRequestScreen> {
  TextTheme get _text => Theme.of(context).textTheme;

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

  Map<String, String> _fieldErrors = const {};

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  /// Clears the error of the field the student just changed.
  void _payloadEdited([String? field]) {
    setState(() {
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

    setState(() => _isLoading = true);

    // 1. Upload the image first (contract §1 step 3); keep its id while the
    //    student goes back and forth (request-flow.md §6).
    if (_pickedImage != null && _attachmentId == null) {
      setState(() => _imageError = null);
      try {
        final up = await Api.upload(
          '/uploads',
          field: 'image',
          filePath: _pickedImage!.path,
        ).timeout(const Duration(seconds: 60)); // up to 5 MB on a slow network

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
                ? messageForCode('too_many_requests')
                : retryAfterMessage(seconds);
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
        return; // the session is gone: never go on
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

    if (!mounted) return;
    setState(() => _isLoading = false);

    // 2. Hand the draft to AI analysis (request-flow.md §2).
    final location = _locationController.text.trim();
    final draft = <String, dynamic>{
      'title': _titleController.text.trim(),
      'description': _descriptionController.text.trim(),
      'location': location.isEmpty ? null : location,
      'attachment_id': _attachmentId,
    };

    final result = await Navigator.pushNamed(
      context,
      '/ai_analysis',
      arguments: draft,
    );
    if (!mounted) return;
    if (result is Map && result['field_errors'] is Map) {
      _applyServerErrors(Map<String, String>.from(
        (result['field_errors'] as Map).map(
          (key, value) => MapEntry(key.toString(), value.toString()),
        ),
      ));
    }
  }

  /// Shows 422 field errors relayed from analyze or submit (contract §7).
  void _applyServerErrors(Map<String, String> errors) {
    const inlineKeys = {'title', 'description', 'location'};
    setState(() {
      final attachmentError = errors['attachment_id'];
      if (attachmentError != null) {
        // Expired / claimed upload: upload the same image again next time.
        _attachmentId = null;
        _imageError = attachmentError;
      }
      _fieldErrors = Map.fromEntries(
        errors.entries.where((e) => inlineKeys.contains(e.key)),
      );
      final other = errors.entries
          .where((e) => !inlineKeys.contains(e.key) && e.key != 'attachment_id')
          .map((e) => e.value)
          .toList();
      _errorMessage = other.isEmpty ? null : other.join('\n');
    });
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

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppHeader(
          title: 'طلب جديد',
          showBackButton: true,
          onBack: () => Navigator.pop(context),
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
                  Text(
                    'صف مشكلتك أو استفسارك',
                    style: _text.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'سيساعدك فريقنا في توجيه طلبك إلى القسم المختص. يرجى تقديم أكبر قدر من التفاصيل.',
                    style: _text.bodyMedium,
                  ),
                  const SizedBox(height: 24),

                  // Title
                  TextFormField(
                    controller: _titleController,
                    onChanged: (_) => _payloadEdited('title'),
                    textInputAction: TextInputAction.next,
                    style: _text.bodyLarge,
                    decoration: InputDecoration(
                      labelText: 'عنوان الطلب',
                      errorText: _fieldErrors['title'],
                      hintText: 'مثال: مشكلة في الاتصال بالشبكة',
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
                    style: _text.bodyLarge,
                    decoration: InputDecoration(
                      labelText: 'وصف المشكلة أو الاستفسار',
                      errorText: _fieldErrors['description'],
                      alignLabelWithHint: true,
                      hintText: 'يرجى وصف ما حدث، ومتى بدأ، وأين يقع المكان. كلما زادت التفاصيل، كان التوجيه أدق.',
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? 'الرجاء إدخال وصف للمشكلة'
                        : null,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: AppColors.primary,
                      ),
                      SizedBox(width: 4),
                      Expanded(
                        child: Text(
                          'سنحاول تحديد القسم المناسب تلقائياً بناءً على وصفك.',
                          style: _text.bodySmall?.copyWith(color: AppColors.statusUnknown),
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
                    style: _text.bodyLarge,
                    decoration: InputDecoration(
                      labelText: 'الموقع (اختياري)',
                      errorText: _fieldErrors['location'],
                      hintText:
                          'مثال: مبنى كلية الهندسة، الطابق الثاني، مختبر 204',
                      prefixIcon: const Icon(Icons.location_on_outlined),
                    ),
                  ),

                  // Attachment
                  Text(
                    'إرفاق صورة (اختياري)',
                    style: _text.bodyMedium?.copyWith(fontWeight: FontWeight.w600, color: AppColors.ink),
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
                            width: 1,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 32,
                              color: AppColors.statusNew,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'اضغط لاختيار صورة من جهازك',
                              style: _text.bodyMedium?.copyWith(fontWeight: FontWeight.w500, color: AppColors.statusNew),
                            ),
                          ],
                        ),
                      ),
                    )
                  else
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppRadius.input),
                        border: Border.fromBorderSide(AppBorders.outline),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 60,
                            height: 60,
                            decoration: BoxDecoration(
                              color: AppColors.taupe.withValues(alpha: 0.18),
                              borderRadius: BorderRadius.circular(AppRadius.sm),
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(AppRadius.sm),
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
                              style: _text.bodyMedium?.copyWith(color: AppColors.ink),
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
                                  style: _text.bodySmall?.copyWith(color: AppColors.statusUnknown),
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
                      style: _text.bodySmall?.copyWith(color: AppColors.error),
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
                              style: _text.bodyMedium?.copyWith(color: AppColors.error),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],

                  // Continue → AI analysis (department is chosen there)
                  PrimaryGradientButton(
                    label: 'متابعة',
                    icon: Icons.arrow_forward,
                    onPressed: _isLoading ? null : _handleContinue,
                    isLoading: _isLoading,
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
}
