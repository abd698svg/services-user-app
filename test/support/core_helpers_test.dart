// Unit tests for lib/core/helpers.dart (localized, fieldErrors, messageForCode,
// retryAfterMessage, RetryCooldown).
import 'package:flutter_test/flutter_test.dart';

import 'core.dart';

final _arabic = RegExp(r'[\u0600-\u06FF]');

void main() {
  tearDown(() => Api.language = 'ar');

  group('localized()', () {
    const both = {'ar': 'الدعم التقني', 'en': 'IT Support'};

    test('picks the app language', () {
      Api.language = 'ar';
      expect(localized(both), 'الدعم التقني');
      Api.language = 'en';
      expect(localized(both), 'IT Support');
    });

    test('falls back to the other language when the primary is missing or empty', () {
      Api.language = 'en';
      expect(localized({'ar': 'فقط عربي'}), 'فقط عربي');
      expect(localized({'ar': 'فقط عربي', 'en': ''}), 'فقط عربي');
      Api.language = 'ar';
      expect(localized({'en': 'English only'}), 'English only');
    });

    test('returns the fallback for null, empty maps and wrong types', () {
      expect(localized(null, fallback: 'x'), 'x');
      expect(localized(<String, dynamic>{}, fallback: 'x'), 'x');
      expect(localized(42, fallback: 'x'), 'x');
      expect(localized({'ar': 1, 'en': 2}, fallback: 'x'), 'x');
      expect(localized(null), '');
    });

    test('a plain string passes through', () {
      expect(localized('نص'), 'نص');
    });
  });

  group('fieldErrors()', () {
    test('returns the FIRST message per field', () {
      final out = fieldErrors({
        'errors': {
          'email': ['first', 'second'],
          'password': ['weak'],
        }
      });
      expect(out, {'email': 'first', 'password': 'weak'});
    });

    test('accepts a plain string value', () {
      expect(fieldErrors({'errors': {'title': 'bad'}}), {'title': 'bad'});
    });

    test('ignores empty lists, missing and malformed errors', () {
      expect(fieldErrors({'errors': {'email': []}}), isEmpty);
      expect(fieldErrors({}), isEmpty);
      expect(fieldErrors({'errors': 'oops'}), isEmpty);
      expect(fieldErrors({'errors': null}), isEmpty);
    });
  });

  group('messageForCode()', () {
    const known = [
      'invalid_credentials',
      'unauthenticated',
      'forbidden',
      'not_found',
      'validation_failed',
      'idempotency_key_reused',
      'analysis_not_answered',
      'analysis_already_submitted',
      'too_many_requests',
      'server_error',
    ];

    test('every contract §7 code has a local Arabic text', () {
      final seen = <String>{};
      for (final code in known) {
        final text = messageForCode(code);
        expect(text, isNotEmpty, reason: code);
        expect(_arabic.hasMatch(text), isTrue, reason: '$code must be Arabic');
        expect(seen.add(text), isTrue, reason: '$code must have its own text');
      }
    });

    test('unknown / null codes use the fallback', () {
      expect(messageForCode('brand_new_code', fallback: 'خطأ ما'), 'خطأ ما');
      expect(messageForCode(null, fallback: 'خطأ ما'), 'خطأ ما');
      expect(messageForCode(null), isNotEmpty);
    });
  });

  group('retryAfterMessage()', () {
    test('is Arabic and contains the seconds', () {
      final text = retryAfterMessage(42);
      expect(_arabic.hasMatch(text), isTrue);
      expect(text, contains('42'));
    });
  });

  group('RetryCooldown', () {
    testWidgets('counts down to zero and ticks every second', (tester) async {
      var ticks = 0;
      final cooldown = RetryCooldown(onTick: () => ticks++);

      expect(cooldown.start(3), isTrue);
      expect(cooldown.isActive, isTrue);
      expect(cooldown.remaining, 3);
      expect(ticks, 1);

      await tester.pump(const Duration(seconds: 1));
      expect(cooldown.remaining, 2);
      await tester.pump(const Duration(seconds: 2));
      expect(cooldown.remaining, 0);
      expect(cooldown.isActive, isFalse);
      expect(ticks, 4);

      cooldown.dispose();
    });

    test('ignores a missing or non-positive Retry-After', () {
      final cooldown = RetryCooldown(onTick: () {});
      expect(cooldown.start(null), isFalse);
      expect(cooldown.start(0), isFalse);
      expect(cooldown.start(-5), isFalse);
      expect(cooldown.isActive, isFalse);
    });

    testWidgets('cancel stops the countdown', (tester) async {
      final cooldown = RetryCooldown(onTick: () {});
      cooldown.start(10);
      cooldown.cancel();
      expect(cooldown.isActive, isFalse);
      await tester.pump(const Duration(seconds: 2));
      expect(cooldown.remaining, 0);
    });
  });
}
