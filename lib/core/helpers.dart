import 'api.dart';

/// Reads {"ar": "...", "en": "..."} in the app language, falls back to the other one.
String localized(dynamic value, {String fallback = ''}) {
  if (value is Map) {
    final primary = value[Api.language];
    final other = value[Api.language == 'ar' ? 'en' : 'ar'];
    if (primary is String && primary.isNotEmpty) return primary;
    if (other is String && other.isNotEmpty) return other;
    return fallback;
  }
  if (value is String && value.isNotEmpty) return value;
  return fallback;
}

/// First validation message per field from a 422 body: {"errors": {"email": ["..."]}}.
Map<String, String> fieldErrors(Map<String, dynamic> body) {
  final out = <String, String>{};
  final errors = body['errors'];
  if (errors is Map) {
    errors.forEach((key, value) {
      if (value is List && value.isNotEmpty) {
        out[key.toString()] = value.first.toString();
      } else if (value is String) {
        out[key.toString()] = value;
      }
    });
  }
  return out;
}

/// Local Arabic text for each stable error code (contract §7).
String messageForCode(String? code, {String? fallback}) {
  switch (code) {
    case 'invalid_credentials':
      return 'البريد الإلكتروني أو كلمة المرور غير صحيحة.';
    case 'unauthenticated':
      return 'انتهت الجلسة، يرجى تسجيل الدخول مجدداً.';
    case 'forbidden':
      return 'ليس لديك صلاحية لتنفيذ هذا الإجراء.';
    case 'not_found':
      return 'العنصر المطلوب غير موجود.';
    case 'validation_failed':
      return 'البيانات المدخلة غير صحيحة.';
    case 'idempotency_key_reused':
      return 'تعذر إرسال الطلب، يرجى المحاولة مرة أخرى.';
    case 'too_many_requests':
      return 'محاولات كثيرة، يرجى الانتظار قليلاً.';
    case 'server_error':
      return 'حدث خطأ في الخادم، حاول لاحقاً.';
    default:
      return fallback ?? 'حدث خطأ غير متوقع.';
  }
}
