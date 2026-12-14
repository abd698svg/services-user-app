# Contract conformance tests

## One-time setup
1. Copy this `test/` folder into your project root (next to `lib/`).
2. In BOTH `test/support/screens.dart` and `test/support/core.dart`, replace `your_app` with the
   `name:` from your `pubspec.yaml`. Also create `lib/core/api.dart` and `lib/core/helpers.dart`.
3. In `pubspec.yaml`:
   ```yaml
   dependencies:
     http: ^1.2.0            # needs >= 1.0 for runWithClient
     flutter_secure_storage: ^9.0.0
   dev_dependencies:
     flutter_test:
       sdk: flutter
   ```
   Then `flutter pub get`.

## Run
```
flutter test                                   # everything
flutter test test/static_contract_test.dart    # source guards only (fast)
TZ=Asia/Damascus flutter test test/my_requests_test.dart   # makes the UTC->local test meaningful
```

## Reading the results
- Before your fixes most tests should FAIL; each failure message names the contract rule.
- A test that fails after you changed a label/format (e.g. date format, badge text) usually
  needs that one string updated — they are marked with "Adjust if…" comments.

## Assumptions about your code
- Screens use top-level `package:http` calls (or a client created lazily at call time).
- Other named routes are stubs: a flow test checks `log.top` and `log.topArguments` (what the screen passed on) and pops a result with `tester.state<NavigatorState>(find.byType(Navigator).first).pop(...)`.
- Field order: change password = current/new/confirm; new request = title/description/location;
  edit profile = name first.
- Existing Arabic labels are used as finders ("متابعة", "حفظ التغييرات", "تحديث كلمة المرور", tabs).

## Test map
| File | Purpose |
|---|---|
| `core_api_test.dart`, `core_helpers_test.dart` | unit tests for `lib/core/*` |
| `session_matrix_test.dart` | 401 / no token / 500 / offline / headers / base URL / language on EVERY screen |
| `error_codes_test.dart` | screens show local text for each error `code`, never the server `message` |
| `auth_flow_test.dart` | login, register, logout |
| `static_refactor_test.dart` | greps the source for the 5 refactor rules |
| `request_details_test.dart`, `my_requests_test.dart`, `change_password_test.dart`, `edit_profile_test.dart`, `session_test.dart`, `static_contract_test.dart` | screen-level fixes (see earlier README sections) |
| `new_request_test.dart`, `ai_analysis_test.dart`, `clarification_test.dart`, `confirm_submission_test.dart` | the v1.4 request flow (`docs/request-flow.md`): draft hand-off, analyze → state table, solved, department pick, the only `POST /requests` |
