// Source-level guards for things a widget test cannot see.
// Assumes: lib/main.dart and lib/screens/*.dart. Run from the project root.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const libDir = 'lib';

final _lineComments = RegExp(r'^\s*//.*$', multiLine: true);

List<File> _dartFiles() => Directory(libDir)
    .listSync(recursive: true)
    .whereType<File>()
    .where((f) => f.path.endsWith('.dart'))
    .toList();

String _code(File f) => f.readAsStringSync().replaceAll(_lineComments, '');

File? _file(String name) {
  for (final f in _dartFiles()) {
    if (f.path.replaceAll('\\', '/').endsWith('/$name')) return f;
  }
  return null;
}

/// Registers a test for [name] that is skipped when the file no longer exists.
void _forFile(String name, String description, void Function(String code) check) {
  final f = _file(name);
  test('$name: $description', () => check(_code(f!)),
      skip: f == null ? '$name not found (deleted?) — fine' : false);
}

void main() {
  test('the API base URL lives in at most ONE file (§1)', () {
    final hit = RegExp(r'127\.0\.0\.1|10\.0\.2\.2|localhost');
    final offenders = _dartFiles().where((f) => hit.hasMatch(_code(f))).map((f) => f.path).toList();
    expect(offenders.length, lessThanOrEqualTo(1),
        reason: 'hardcoded host found in: $offenders — read it from one config constant');
  });

  test('no screen builds a literal http://… URL', () {
    final offenders = _dartFiles()
        .where((f) => f.path.replaceAll('\\', '/').contains('/screens/'))
        .where((f) => RegExp(r"""['"]https?://""").hasMatch(_code(f)))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty, reason: 'use the shared base URL: $offenders');
  });

  test('no screen strips the Z from UTC timestamps (§1)', () {
    final offenders = _dartFiles()
        .where((f) => RegExp(r"""replaceAll\(\s*['"]Z['"]""").hasMatch(_code(f)))
        .map((f) => f.path)
        .toList();
    expect(offenders, isEmpty, reason: 'parse as UTC then .toLocal(): $offenders');
  });

  test('no capitalised priority/type codes (contract uses lowercase)', () {
    final bad = RegExp(r"""case\s+['"](High|Medium|Low|Issue)['"]""");
    final offenders =
        _dartFiles().where((f) => bad.hasMatch(_code(f))).map((f) => f.path).toList();
    expect(offenders, isEmpty);
  });

  test('placeholder personal data is gone from lib/', () {
    final fake = RegExp(r"""['"](20231234|student@ypu\.edu\.sy|أحمد)['"]""");
    final offenders =
        _dartFiles().where((f) => fake.hasMatch(_code(f))).map((f) => f.path).toList();
    expect(offenders, isEmpty, reason: 'show data from GET /user instead: $offenders');
  });

  _forFile('request_details_screen.dart', 'does not read fields the API never returns', (c) {
    for (final key in ['is_latest', 'is_redirect', "['reason']", "['detail']"]) {
      expect(c.contains(key), isFalse, reason: 'unknown timeline field $key');
    }
  });

  _forFile('request_details_screen.dart', 'does not print the attachment object as text', (c) {
    expect(RegExp(r"Text\(\s*requestData\['attachment'\]").hasMatch(c), isFalse);
  });

  _forFile('change_password_screen.dart', 'signs out via pushNamedAndRemoveUntil(/login)', (c) {
    expect(c.contains('pushNamedAndRemoveUntil'), isTrue);
    expect(c.contains('/login'), isTrue);
  });

  _forFile('change_password_screen.dart', 'has no client-side length rule', (c) {
    expect(RegExp(r'length\s*<\s*8').hasMatch(c), isFalse);
  });

  _forFile('register_screen.dart', 'has no client-side length/format rules (§2)', (c) {
    expect(RegExp(r'length\s*<\s*8').hasMatch(c), isFalse);
  });

  _forFile('edit_profile_screen.dart', 'has no 100-character name cap', (c) {
    expect(RegExp(r'length\s*>\s*100').hasMatch(c), isFalse);
  });

  _forFile('home_screen.dart', 'does not advertise the unavailable AI feature (§9)', (c) {
    expect(c.contains('الذكاء') || RegExp(r'\bAI\b').hasMatch(c), isFalse,
        reason: 'AI analysis is "Not yet available"; remove it from Home');
  });

  _forFile('confirm_submission_screen.dart', 'does not fabricate a request id', (c) {
    expect(c.contains("'1024'"), isFalse,
        reason: 'this mock tells the student a request was submitted when it was not');
  });

  test('mock screens are not reachable from main.dart or other screens', () {
    const mocks = {
      'ai_analysis_screen.dart': 'AiAnalysisScreen',
      'confirm_submission_screen.dart': 'ConfirmSubmissionScreen',
    };
    for (final e in mocks.entries) {
      final self = _file(e.key);
      if (self == null) continue; // deleted: best outcome
      final users = _dartFiles()
          .where((f) => f.path != self.path && _code(f).contains(e.value))
          .map((f) => f.path)
          .toList();
      expect(users, isEmpty,
          reason: '${e.value} is a static mock (§9) but is referenced by $users');
    }
  });
}
