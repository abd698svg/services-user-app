// Unit tests for lib/core/helpers.dart (localized, fieldErrors, messageForCode).
import 'package:flutter_test/flutter_test.dart';

import 'support/core.dart';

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
}
