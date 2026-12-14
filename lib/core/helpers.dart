import 'dart:async';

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
    case 'analysis_not_answered':
      return 'لا يحتوي هذا التحليل على حل يمكن تأكيده.';
    case 'analysis_already_submitted':
      return 'تم إرسال هذا التحليل مع طلب سابق.';
    case 'too_many_requests':
      return 'محاولات كثيرة، يرجى الانتظار قليلاً.';
    case 'server_error':
      return 'حدث خطأ في الخادم، حاول لاحقاً.';
    default:
      return fallback ?? 'حدث خطأ غير متوقع.';
  }
}

/// Arabic text for a 429 while the Retry-After wait is running.
String retryAfterMessage(int seconds) =>
    'محاولات كثيرة، يرجى الانتظار $seconds ثانية.';

/// Counts down a 429 `Retry-After` wait (contract §7, §10: disable the action
/// and wait the number of seconds in `Retry-After`).
///
/// Usage in a State:
///   late final _cooldown = RetryCooldown(onTick: () {
///     if (mounted) setState(() {});
///   });
///   @override void dispose() { _cooldown.dispose(); super.dispose(); }
///
///   // on a 429:
///   if (!_cooldown.start(Api.retryAfterSeconds(response))) {
///     _errorMessage = messageForCode(Api.errorCode(response));
///   }
///
///   // button:   onPressed: (_isLoading || _cooldown.isActive) ? null : _submit
///   // banner:   _cooldown.isActive ? retryAfterMessage(_cooldown.remaining) : _errorMessage
class RetryCooldown {
  RetryCooldown({required this.onTick});

  /// Called once when the countdown starts, every second, and when it ends.
  final void Function() onTick;

  Timer? _timer;
  int _remaining = 0;

  /// Seconds left; 0 when no countdown is running.
  int get remaining => _remaining;

  /// True while the action must stay disabled.
  bool get isActive => _remaining > 0;

  /// Starts (or restarts) the countdown. Returns false and does nothing when
  /// [seconds] is null or not positive (no usable Retry-After header).
  bool start(int? seconds) {
    if (seconds == null || seconds <= 0) return false;
    _timer?.cancel();
    _remaining = seconds;
    onTick();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _remaining--;
      if (_remaining <= 0) {
        _remaining = 0;
        timer.cancel();
        _timer = null;
      }
      onTick();
    });
    return true;
  }

  /// Stops the countdown without calling [onTick].
  void cancel() {
    _timer?.cancel();
    _timer = null;
    _remaining = 0;
  }

  /// Call from State.dispose().
  void dispose() => cancel();
}
