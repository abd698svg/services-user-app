// Source guards for the 5-problem refactor. Run from the project root.
// Assumes lib/core/api.dart, lib/core/helpers.dart and lib/screens/*.dart.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

final _lineComments = RegExp(r'^\s*//.*$', multiLine: true);

String _norm(String p) => p.replaceAll('\\', '/');

List<File> _all() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .toList();

bool _isCore(File f) => _norm(f.path).endsWith('/core/api.dart');
bool _isScreen(File f) => _norm(f.path).contains('/screens/');
String _code(File f) => f.readAsStringSync().replaceAll(_lineComments, '');
String _name(File f) => _norm(f.path).split('/').last;

List<String> _offenders(bool Function(File f, String code) bad,
    {bool Function(File f)? where}) {
  return _all()
      .where(where ?? (_) => true)
      .where((f) => bad(f, _code(f)))
      .map((f) => _norm(f.path))
      .toList();
}

void main() {
  test('core/api.dart and core/helpers.dart exist', () {
    expect(_all().any(_isCore), isTrue, reason: 'lib/core/api.dart is missing');
    expect(_all().any((f) => _name(f) == 'helpers.dart'), isTrue,
        reason: 'lib/core/helpers.dart is missing');
  });

  group('Problem 1: base URL', () {
    test('no host literal outside lib/core/api.dart', () {
      final r = RegExp(r'127\.0\.0\.1|10\.0\.2\.2|localhost');
      expect(_offenders((f, c) => !_isCore(f) && r.hasMatch(c)), isEmpty);
    });

    test('screens never build URLs or call package:http directly', () {
      final r = RegExp(r"""Uri\.parse\(|\bhttp\.(get|post|put|patch|delete|send)\(""");
      expect(_offenders((f, c) => r.hasMatch(c), where: _isScreen), isEmpty,
          reason: 'use Api.get/post/put/patch');
    });
  });

  group('Problem 2: headers', () {
    test("'Accept-Language' only appears in lib/core/api.dart", () {
      expect(_offenders((f, c) => !_isCore(f) && c.contains('Accept-Language')), isEmpty);
    });

    test('screens do not set Authorization / Content-Type / Accept themselves', () {
      final r = RegExp(r"""['"](Authorization|Content-Type|Accept)['"]\s*:""");
      expect(_offenders((f, c) => r.hasMatch(c), where: _isScreen), isEmpty);
    });
  });

  group('Problem 3: branch on code, not message', () {
    test('no comparison or contains() on the server message', () {
      final r = RegExp(
          r"""\[\s*['"]message['"]\s*\]\s*(==|!=)|message['"]?\]?\s*\)?\.contains\(|message\s*==\s*['"]""");
      expect(_offenders((f, c) => r.hasMatch(c), where: _isScreen), isEmpty);
    });
  });

  group('Problem 4: 401 + session', () {
    test("'auth_token' and FlutterSecureStorage only live in lib/core/api.dart", () {
      expect(_offenders((f, c) => !_isCore(f) && c.contains('auth_token')), isEmpty);
      expect(
          _offenders((f, c) => c.contains('FlutterSecureStorage'),
              where: (f) => _isScreen(f)),
          isEmpty);
    });

    test('every screen that calls the API handles 401 and SessionExpired', () {
      final bad = _all().where(_isScreen).where((f) {
        final n = _name(f);
        if (n == 'login_screen.dart' || n == 'register_screen.dart') return false;
        final c = _code(f);
        if (!RegExp(r'Api\.(get|post|put|patch|send)\(').hasMatch(c)) return false;
        final has401 = c.contains('handleUnauthorized') || c.contains('expireSession');
        return !(has401 && c.contains('SessionExpired'));
      }).map((f) => _name(f)).toList();
      expect(bad, isEmpty, reason: 'missing handleUnauthorized/SessionExpired in: $bad');
    });

    test('login and register call the API with auth: false', () {
      for (final n in ['login_screen.dart', 'register_screen.dart']) {
        final f = _all().where((f) => _name(f) == n);
        if (f.isEmpty) continue;
        expect(_code(f.first).contains('auth: false'), isTrue, reason: n);
      }
    });

    test('login does NOT use handleUnauthorized (401 there = wrong credentials)', () {
      final f = _all().where((f) => _name(f) == 'login_screen.dart');
      if (f.isEmpty) return;
      expect(_code(f.first).contains('handleUnauthorized'), isFalse);
    });

    test('no screen deletes the token itself except to log out', () {
      final r = RegExp(r"""delete\(\s*key\s*:""");
      expect(_offenders((f, c) => r.hasMatch(c), where: _isScreen), isEmpty,
          reason: 'use Api.clearToken() / Api.expireSession()');
    });
  });

  group('Problem 5: errors under fields', () {
    const formScreens = [
      'login_screen.dart',
      'register_screen.dart',
      'edit_profile_screen.dart',
      'change_password_screen.dart',
      'new_request_screen.dart',
    ];

    for (final n in formScreens) {
      test('$n maps 422 errors to errorText', () {
        final f = _all().where((f) => _name(f) == n);
        if (f.isEmpty) return;
        final c = _code(f.first);
        expect(c.contains('fieldErrors('), isTrue, reason: 'use fieldErrors(Api.decode(response))');
        expect(c.contains('errorText'), isTrue, reason: 'feed it to InputDecoration.errorText');
      });
    }

    test('client-side rules are limited to "filled" and "matches"', () {
      final r = RegExp(r"""length\s*<\s*\d|length\s*>\s*100|contains\(\s*['"]@['"]\s*\)""");
      for (final n in ['register_screen.dart', 'change_password_screen.dart', 'edit_profile_screen.dart']) {
        final f = _all().where((f) => _name(f) == n);
        if (f.isEmpty) continue;
        expect(r.hasMatch(_code(f.first)), isFalse, reason: '$n still has a client-side rule');
      }
    });
  });
}
