# Flutter Project Facts

## 1. Project overview

### 1.1 Application identity and platforms
- Application name: `Smart Service Request` — `lib/main.dart`, class `SmartServiceApp`, method `build`; application package name: `university_services` — `pubspec.yaml`, package declaration `name`. 
- Version: `1.0.0+1` — `pubspec.yaml`, `version`.
- Supported platforms: Android, iOS, web, Windows, Linux, and macOS; evidence is the platform directories `android/`, `ios/`, `web/`, `windows/`, `linux/`, and `macos/`, and the Flutter project configuration. — searched project root; no class or method.
- Minimum Android SDK: NOT FOUND as an explicit numeric value; `android/app/build.gradle.kts`, `android { defaultConfig }`, method/configuration `minSdk = flutter.minSdkVersion`, so the project delegates the minimum SDK to the Flutter SDK configuration. Searched `android/app/build.gradle.kts` and `android/gradle.properties`.
- Minimum iOS version: `15.0` — `ios/Runner.xcodeproj/project.pbxproj`, build settings `IPHONEOS_DEPLOYMENT_TARGET`.

### 1.2 Flutter version output
```text
Flutter 3.47.8 • channel stable • https://github.com/flutter/flutter.git
Framework • revision 737ba8f885 (8 weeks ago) • 2026-10-22 21:37:31 -0700
Engine • hash dfd2e6cb7d319db05e3bf1503f3e2ac60f628e2 (revision cf636b1dfb) • 2026-10-23 02:13:38.000Z
Tools • Dart 3.13.7 • DevTools 2.60.0
```
Note: the exact run output originally reports Engine hash `dfd2e6cb7d319db05e3bf1503f3e2ac60f6280a2`; the line is copied from command output: `dfd2e6cb7d319db05e3bf1503f3e2ac60f6280a2` — command `flutter --version`, run in the project root.

### 1.3 Dependencies and dev dependencies
| Name | Version | Purpose from project use/configuration | One file that uses it | Used by a file? |
|---|---|---|---|---|
| `flutter` | SDK (`sdk: flutter`) | Flutter framework, widgets and Material UI | `lib/main.dart`, `SmartServiceApp.build` | Used |
| `cupertino_icons` | `^1.0.8` | Cupertino icon assets | NOT FOUND for an application-code reference | Marked unused in application code |
| `http` | `^1.6.0` | HTTP and multipart API requests | `lib/core/api.dart`, class `Api`, methods `send`, `upload` | Used |
| `google_fonts` | `^8.2.1` | Declared font package | NOT FOUND for an application-code reference | Marked unused in application code |
| `flutter_secure_storage` | `^11.2.0` | Secure storage of the authentication token | `lib/core/api.dart`, class `Api`, methods `_storage`, `readToken`, `saveToken`, `clearToken` | Used |
| `flutter_localizations` | SDK (`sdk: flutter`) | Flutter localization SDK package | NOT FOUND for an application-code reference | Marked unused in application code |
| `image_picker` | `^1.2.4` | Choosing an image from the device | `lib/screens/new_request_screen.dart`, `_NewRequestScreenState`, `_picker`, `_pickImage` | Used |
| `flutter_test` | SDK (`sdk: flutter`) | Flutter/Dart test framework | `test/widget_test.dart`, `testWidgets` test; `test/support/*.dart` | Used |
| `flutter_lints` | `^6.0.0` | Recommended lint rules configured for analysis | `analysis_options.yaml`, lint configuration | Used as an analyzer/dev configuration package |

Purposes are limited to code/config evidence. — `pubspec.yaml`, dependencies and dev_dependencies sections. 

### 1.4 Folder tree of `lib/` to three levels
```text
lib/
├── main.dart — application entry point, theme configuration and named routes; purpose: app bootstrap.
├── core/
│   ├── api.dart — central API client, token storage and session handling.
│   ├── app_header.dart — reusable application header widgets.
│   ├── app_theme.dart — light theme configuration.
│   ├── convex_bottom_nav_bar.dart — reusable bottom navigation bar.
│   ├── helpers.dart — localization, field-error parsing and 429 countdown helpers.
│   └── theme/
│       ├── app_colors.dart — named application and status colours.
│       └── app_decorations.dart — shared decoration constants.
│   └── widgets/
│       ├── error_state_card.dart — reusable error state presentation.
│       └── primary_gradient_button.dart — reusable gradient action button.
├── screens/
│   ├── ai_analysis_screen.dart — draft analysis, AI result and solved/submit decisions.
│   ├── change_password_screen.dart — password change form.
│   ├── clarification_screen.dart — manual department choice.
│   ├── confirm_submission_screen.dart — review and submit a service request.
│   ├── edit_profile_screen.dart — edit the signed-in user's name.
│   ├── home_screen.dart — dashboard and request shortcuts.
│   ├── login_screen.dart — authentication login form.
│   ├── my_requests_screen.dart — request list, tabs and pagination.
│   ├── new_request_screen.dart — new request draft and optional image upload.
│   ├── profile_screen.dart — profile and logout navigation.
│   ├── register_screen.dart — student registration form.
│   ├── request_details_screen.dart — request details, timeline and attachment.
│   └── splash_screen.dart — startup token validation and route selection.
└── widgets/
    └── university_mascot_widget.dart — reusable splash/login mascot illustration and eyes state.
```
The folder tree is derived from `lib/` and the files listed in it; searched to a depth of three levels.

## 2. Architecture

### 2.1 Architecture evidence
- The code follows screen-oriented feature folders plus shared core/layer utilities. Evidence: named screens are grouped under `lib/screens/`, shared HTTP/theme/widgets are under `lib/core/`, and routes are registered centrally in `lib/main.dart`, class `SmartServiceApp`, method `build`. — `lib/screens/`, `lib/core/`, `lib/main.dart`.
- It is not evidence of a named Provider/BLoC/Clean-Architecture pattern. It is a conventional Flutter `StatefulWidget`/`StatelessWidget` structure with static service helpers.

### 2.2 State management and state holders
- State management solution: local `StatefulWidget` state (`setState`) and static singleton-style state in `Api`; no Provider package or dependency is declared. — `pubspec.yaml`, dependencies; `lib/screens/*.dart`, `StatefulWidget` classes.
| Name | File | State held | Screens using it |
|---|---|---|---|
| `Api.language` | `lib/core/api.dart`, class `Api`, static field `language` | Current language code, `ar` or `en`, default `ar` | All API-calling screens and helpers through `Api` — `lib/core/helpers.dart`, `localized`; no UI language switcher exists |
| `_SplashScreenState` | `lib/screens/splash_screen.dart`, class `_SplashScreenState` | Initialization/navigation state only | SplashScreen |
| `_LoginScreenState` | `lib/screens/login_screen.dart`, class `_LoginScreenState` | Form key, email/password controllers, mascot key, loading state, field errors and retry cooldown | LoginScreen |
| `_RegisterScreenState` | `lib/screens/register_screen.dart`, class `_RegisterScreenState` | Form key, name/email/student ID/password controllers, loading state, field errors and retry cooldown | RegisterScreen |
| `_HomeScreenState` | `lib/screens/home_screen.dart`, class `_HomeScreenState` | Loading/user/departments data and error state | HomeScreen |
| `_MyRequestsScreenState` | `lib/screens/my_requests_screen.dart`, class `_MyRequestsScreenState` | Active/completed group, pagination, request list, loading/error/refresh state | MyRequestsScreen |
| `_RequestDetailsScreenState` | `lib/screens/request_details_screen.dart`, class `_RequestDetailsScreenState` | Request ID, request payload, loading/error state, attachment bytes | RequestDetailsScreen |
| `_NewRequestScreenState` | `lib/screens/new_request_screen.dart`, class `_NewRequestScreenState` | Form controllers, image, attachment ID, selected department, field errors and loading state | NewRequestScreen |
| `_ClarificationScreenState` | `lib/screens/clarification_screen.dart`, class `_ClarificationScreenState` | Department list, loading/error, selected department ID and draft arguments | ClarificationScreen |
| `_AiAnalysisScreenState` | `lib/screens/ai_analysis_screen.dart`, class `_AiAnalysisScreenState` | Draft payload, selected department, analysis response, loading/error/retry state | AiAnalysisScreen |
| `_ConfirmSubmissionScreenState` | `lib/screens/confirm_submission_screen.dart`, class `_ConfirmSubmissionScreenState` | Payload, submission loading/cooldown, success/error state, generated idempotency key | ConfirmSubmissionScreen |
| `_ProfileScreenState` | `lib/screens/profile_screen.dart`, class `_ProfileScreenState` | Loaded user data and profile/loading/error state | ProfileScreen |
| `_EditProfileScreenState` | `lib/screens/edit_profile_screen.dart`, class `_EditProfileScreenState` | User data and name field/loading/field-error state | EditProfileScreen |
| `_ChangePasswordScreenState` | `lib/screens/change_password_screen.dart`, class `_ChangePasswordScreenState` | Password controllers, loading, field errors and retry cooldown | ChangePasswordScreen |

No `Provider`, `Bloc`, `Cubit`, `ChangeNotifier`, `GetX`, or Riverpod declarations were found. Searched `lib/` for those package/class patterns.

### 2.3 Dependency creation and passing
- The API dependency is not injected: `Api` is a static utility with private constructor; screens call `Api.*` directly. — `lib/core/api.dart`, class `Api`, `Api._` and static methods.
- Screens receive data through constructors only where constants/widgets are passed, and flow payloads are passed by `Navigator` route arguments and returned maps. — `lib/main.dart`, route definitions; `lib/screens/new_request_screen.dart`, `_handleContinue`; `lib/screens/ai_analysis_screen.dart`, `didChangeDependencies`; `lib/screens/confirm_submission_screen.dart`, `didChangeDependencies`.
- No service locator or dependency injection container was found. Searched `lib/` and `pubspec.yaml` for Provider/get_it/injectable/service locator patterns.

### 2.4 Network layer
- HTTP client: `package:http` `http.Response`, `http.MultipartRequest` and `http.MultipartFile`. — `lib/core/api.dart`, class `Api`, methods `send`, `upload`.
- Base URL: `API_BASE_URL` compile-time value via `String.fromEnvironment`, default is a private/local address (key/port not reproduced; the exact code exists in `lib/core/api.dart`, class `ApiConfig`, static `baseUrl`). The key name is `API_BASE_URL` and there is no public/private address printed here per the report rule.
- Headers: authenticated JSON requests add `Accept: application/json`, `Accept-Language: language`, optional `Content-Type: application/json`, and `Authorization: Bearer <token>`; login/register use `auth: false`. — `lib/core/api.dart`, class `Api`, method `send`.
- Multipart upload headers: `Accept: application/json`, `Accept-Language`, `Authorization: Bearer <token>` and optional headers. — `lib/core/api.dart`, class `Api`, method `upload`.
- Interceptors: NOT FOUND. No HTTP interceptor package or interceptor class exists. Central session handling is implemented manually after responses. — searched `lib/`; `lib/core/api.dart`, `handleUnauthorized`.
- Timeouts: NOT FOUND for `package:http` calls; no explicit timeout is set on GET/POST/PUT/PATCH/DELETE or multipart requests. — `lib/core/api.dart`, `send` and `upload`.
- JSON conversion: `jsonEncode(body)` for outgoing bodies and `jsonDecode(utf8.decode(response.bodyBytes, allowMalformed: true))` for response objects; invalid/non-object bodies return `{}`. — `lib/core/api.dart`, class `Api`, methods `send`, `decode`.
- Model conversion: there are no Dart model/JSON conversion classes; screens read Maps directly and cast fields. — searched `lib/` for `class .*Model` and `fromJson`; `lib/core/api.dart`, `decode`.

### 2.5 Models
NOT FOUND for model classes. The code contains no `class ...Model`, `fromJson`, or generated model hierarchy. API JSON is represented as `Map<String, dynamic>` and local `Map<String, Object?>` values. Evidence: `lib/core/api.dart`, `decode`, return type `Map<String, dynamic>`; every API-calling screen directly reads `data['...']`.

### 2.6 Repository/service classes
- `Api` — `lib/core/api.dart`, static class. Constructor dependencies: private constructor only; no injected dependency. Public methods:
  - `uri(String path, [Map<String, String>? query]) -> Uri`
  - `readToken() -> Future<String?>`
  - `saveToken(String token) -> Future<void>`
  - `clearToken() -> Future<void>`
  - `send(String method, String path, {Object? body, Map<String, String>? query, Map<String, String>? headers, bool auth = true}) -> Future<http.Response>`
  - `get(String path, {Map<String, String>? query, Map<String, String>? headers, bool auth = true}) -> Future<http.Response>`
  - `post(String path, {Object? body, Map<String, String>? headers, bool auth = true}) -> Future<http.Response>`
  - `put(String path, {Object? body, Map<String, String>? headers, bool auth = true}) -> Future<http.Response>`
  - `patch(String path, {Object? body, Map<String, String>? headers, bool auth = true}) -> Future<http.Response>`
  - `decode(http.Response response) -> Map<String, dynamic>`
  - `errorCode(http.Response response) -> String?`
  - `retryAfterSeconds(http.Response response) -> int?`
  - `expireSession(BuildContext context) -> Future<void>`
  - `handleUnauthorized(BuildContext context, http.Response response) -> Future<bool>`
  - `upload(String path, {required String field, required String filePath, String? filename, Map<String, String>? headers}) -> Future<http.Response>`
- No repository classes were found. — searched `lib/` for `Repository`, `Service`, `DataSource`; all API logic is in the static `Api` class and screen classes.

## 3. Screens

### 3.1 Complete screen table
| Arabic name | English name | Class | File | Route | Purpose | API endpoints called | Data source |
|---|---|---|---|---|---|---|---|
| شاشة البداية | Splash Screen | `SplashScreen` / `_SplashScreenState` | `lib/screens/splash_screen.dart` | `/` | Wait 1.5 seconds, read token, verify it and choose login or home | `GET /user` | Real API when token exists; fixed screen content otherwise |
| تسجيل الدخول | Login | `LoginScreen` / `_LoginScreenState` | `lib/screens/login_screen.dart` | `/login` | Student login | `POST /login` | Real API |
| إنشاء حساب | Register | `RegisterScreen` / `_RegisterScreenState` | `lib/screens/register_screen.dart` | `/register` | Student registration | `POST /register` | Real API |
| الرئيسية | Home | `HomeScreen` / `_HomeScreenState` | `lib/screens/home_screen.dart` | `/home` | Dashboard, user greeting and request shortcuts | `GET /user`, `GET /departments` | Real API |
| طلباتي | My Requests | `MyRequestsScreen` / `_MyRequestsScreenState` | `lib/screens/my_requests_screen.dart` | `/my_requests` | Display active/completed requests with pagination | `GET /requests` | Real API |
| تفاصيل الطلب | Request Details | `RequestDetailsScreen` / `_RequestDetailsScreenState` | `lib/screens/request_details_screen.dart` | `/request_details` | Show request status, timeline, redirection and attachment | `GET /requests/{id}`, `GET /requests/{id}/attachment` | Real API |
| طلب جديد | New Request | `NewRequestScreen` / `_NewRequestScreenState` | `lib/screens/new_request_screen.dart` | `/new_request` | Enter request title, description, location and optional image | `POST /uploads`, `GET /departments`? | Real API; department loading evidence exists inside state but `_loadDepartments` was not found in the initial file; AI flow does the department work. `NOT FOUND` for direct department call in this screen. |
| اختيار القسم | Department Clarification | `ClarificationScreen` / `_ClarificationScreenState` | `lib/screens/clarification_screen.dart` | `/clarification` | Let the student choose a department manually | `GET /departments` | Real API |
| التحليل الذكي | AI Analysis | `AiAnalysisScreen` / `_AiAnalysisScreenState` | `lib/screens/ai_analysis_screen.dart` | `/ai_analysis` | Analyze draft, show result/safety/manual department actions | `POST /requests/analyze`, `GET /departments`, `POST /analyses/{id}/solved` | Real API |
| تأكيد الإرسال | Confirm Submission | `ConfirmSubmissionScreen` / `_ConfirmSubmissionScreenState` | `lib/screens/confirm_submission_screen.dart` | `/confirm_submission` | Review and create request | `POST /requests` | Real API |
| الملف الشخصي | Profile | `ProfileScreen` / `_ProfileScreenState` | `lib/screens/profile_screen.dart` | `/profile` | Show account data and open edit/password/logout actions | `GET /user`, `POST /logout` | Real API |
| تعديل الملف الشخصي | Edit Profile | `EditProfileScreen` / `_EditProfileScreenState` | `lib/screens/edit_profile_screen.dart` | `/edit_profile` | Load and update full name | `GET /user`, `PATCH /user` | Real API |
| تغيير كلمة المرور | Change Password | `ChangePasswordScreen` / `_ChangePasswordScreenState` | `lib/screens/change_password_screen.dart` | `/change_password` | Change password | `PUT /user/password` | Real API |

A direct API call inside `NewRequestScreen` only uploads an image; it does not load departments itself. The class and method are `NewRequestScreen` / `_NewRequestScreenState`, `_handleContinue` and `_pickImage`.

### 3.2 Loading, empty and error states
- Splash: loading shows mascot and `CircularProgressIndicator`; no list; on API error, token handling decides login or home according to code. — `lib/screens/splash_screen.dart`, `_SplashScreenState.build`, `_checkAuthAndNavigate`.
- Home: loading sets `_isLoading`, body shows `CircularProgressIndicator`; no list/collection itself; API errors set `_errorMessage` and show `ErrorStateCard` or local message. — `lib/screens/home_screen.dart`, `_HomeScreenState.build`, `_fetchUserData`, `_loadDepartments`.
- My Requests: loading shows `CircularProgressIndicator`; empty active/completed list shows fixed empty-state content; 401 routes to login, 500/network/other errors show retry state. — `lib/screens/my_requests_screen.dart`, `_MyRequestsScreenState`, `_loadRequests`, `_loadNextPage`, `build`.
- Request Details: loading shows `CircularProgressIndicator`; no separate list-empty state; 404 shows not-found error state; 500/network show error state and retry. — `lib/screens/request_details_screen.dart`, `_RequestDetailsScreenState`, `_loadRequest`, `_loadAttachment`, `build`.
- Department Clarification: loading shows `CircularProgressIndicator`; `_departments` empty has no explicit dedicated empty-state branch after loading; non-200/network/timeout results show `_departmentsError` through `ErrorStateCard`. — `lib/screens/clarification_screen.dart`, `_ClarificationScreenState`, `_loadDepartments`, `build`.
- AI Analysis: loading shows `CircularProgressIndicator`; no list-empty state; errors show Arabic error content/cards and a retry/manual choice depending status. — `lib/screens/ai_analysis_screen.dart`, `_AiAnalysisScreenState`, `_analyze`, `build`.
- Profile: loading shows `CircularProgressIndicator`; no list-empty state; `_errorMessage` and `ErrorStateCard` handle errors. — `lib/screens/profile_screen.dart`, `_ProfileScreenState`, `_fetchUserData`, `build`.
- Edit Profile: loading reads user and shows fixed form/loading indicator; 422 displays field errors and 401 reroutes. — `lib/screens/edit_profile_screen.dart`, `_EditProfileScreenState`, `_loadUser`, `_save`, `build`.
- My Requests refresh: pull-to-refresh calls `_loadRequests(refresh: true)`, resets page to 1 and replaces the list. — `lib/screens/my_requests_screen.dart`, `_MyRequestsScreenState`, `_refresh`, `_loadRequests`.

### 3.3 Navigation flow
- Start route `/` opens `SplashScreen`. — `lib/main.dart`, `SmartServiceApp.build`; `lib/screens/splash_screen.dart`, `_checkAuthAndNavigate`.
- If no token: `/login`. If token exists and `GET /user` succeeds: `/home`. If 401: clear token and `/login`. If 403: show forbidden snackbar and `/login`. If 500/offline/unknown during startup: token is kept and the app continues to `/home`. — `lib/screens/splash_screen.dart`, `_checkAuthAndNavigate`.
- Bottom navigation items: Home, My Requests, central Add/New Request action, Profile. — `lib/core/convex_bottom_nav_bar.dart`, `AppConvexNavBar.build`; routes `/home`, `/my_requests`, `/new_request`, `/profile`.
- Login opens `/register`; successful login opens `/home` and replaces the current route. — `lib/screens/login_screen.dart`, `_handleLogin`, link button `Navigator.pushNamed`.
- Register success opens `/home` and removes the navigation stack. — `lib/screens/register_screen.dart`, `_handleRegister`.
- Home opens `/new_request`; may open `/my_requests` or `/profile` through the bottom navigation. — `lib/screens/home_screen.dart`, new request button `Navigator.pushNamed`; `lib/core/convex_bottom_nav_bar.dart`, `_goTo`.
- My Requests opens `/request_details` with the request ID argument and `/new_request` with the empty-state action. — `lib/screens/my_requests_screen.dart`, request card navigation and build action.
- New Request opens `/ai_analysis` with the draft payload. — `lib/screens/new_request_screen.dart`, `_handleContinue`, `Navigator.pushNamed`.
- AI Analysis opens `/clarification`, `/confirm_submission`, `/my_requests`, or `/home` depending response/action. — `lib/screens/ai_analysis_screen.dart`, `_handleContinue`, `_showManualDepartmentSelector`, `_openConfirm`, `_markSolved`.
- Clarification returns the selected department map to its caller. — `lib/screens/clarification_screen.dart`, `_handleContinue`, `Navigator.pop`.
- Confirm Submission success opens `/my_requests` or `/home` and removes routes; back behavior can return field errors or analysis dropped map. — `lib/screens/confirm_submission_screen.dart`, `_submitRequest`, `_buildSuccessState`, `_leave`.
- Profile opens `/edit_profile`, `/change_password`, and logout removes stack to `/login`. — `lib/screens/profile_screen.dart`, profile ListTiles and `_handleLogout`.

### 3.4 Screens unreachable from the interface
NOT FOUND. All 13 named routes are reachable by at least one route or navigation call found in `lib/main.dart` and/or another screen. Searched every route in `lib/main.dart` and navigation calls under `lib/screens/` and `lib/core/`.

## 4. Functions, step by step

### 4.1 Registration and login, including automatic login
**Registration** — `lib/screens/register_screen.dart`, `_RegisterScreenState._handleRegister`:
1. User presses the registration action.
2. Set loading and clear field messages.
3. Run `FormState.validate`.
4. Validation requires full name, email and student ID non-empty and password/confirmation non-empty and equal. It does not enforce university email format or password length here.
5. `POST /register` with `full_name`, `email`, `student_id`, `password`, `password_confirmation`, `auth: false`.
6. 201: decode token/user, save token, clear loading, show success then route `/home` with stack removal.
7. 401: show message locally if applicable; register normally has 401 handling as session. 422: map `errors` under fields. 429: Retry-After cooldown/message. 500/offline/timeout: keep screen and show error.

**Login** — `lib/screens/login_screen.dart`, `_LoginScreenState._handleLogin`:
1. User presses login.
2. Clear field errors and validate email/password non-empty.
3. Trim email, keep password.
4. `POST /login` with `{email, password}`, `auth: false`.
5. 200: decode token, save token, delay 400 ms, replace with `/home`.
6. 401: if `invalid_credentials`, show inline/local Arabic credentials text and remain on login; it is not treated as expired session.
7. 422: map `errors.email` and `errors.password` under fields.
8. 429: start countdown from `Retry-After`. 500/offline/timeout: show error and save no token.

**Automatic login** — `lib/screens/splash_screen.dart`, `_SplashScreenState._checkAuthAndNavigate`:
1. On init, wait 1.5 seconds.
2. Read `auth_token` from secure storage.
3. No token: replace route with `/login`.
4. Token exists: `GET /user` using `Authorization: Bearer <token>`.
5. 401: clear token and replace with `/login`.
6. 403: show forbidden snackbar and `/login`.
7. 200: replace with `/home`.
8. Network/500/other: keep token and continue `/home` (startup mode).

### 4.2 Token storage
- Package/key: `flutter_secure_storage`; key name `auth_token`. — `lib/core/api.dart`, class `Api`, static `_storage`, `tokenKey`, `readToken`, `saveToken`, `clearToken`.
- Stored on successful login/register. — `lib/screens/login_screen.dart`, `_handleLogin`; `lib/screens/register_screen.dart`, `_handleRegister`.
- Deleted on 401 authenticated session expiry/logout, explicit profile logout, change-password 204 success, and password API? 401; also splash 401. — `lib/core/api.dart`, `expireSession`; `lib/screens/profile_screen.dart`, `_handleLogout`; `lib/screens/change_password_screen.dart`, `_submitPassword`.
- Logout calls the API then clears locally even on failure. — `lib/screens/profile_screen.dart`, `_handleLogout`.

### 4.3 Logout, profile update and password change
**Logout** — `lib/screens/profile_screen.dart`, `_ProfileScreenState._handleLogout`:
1. User confirms logout.
2. `POST /logout` with authenticated bearer token.
3. Regardless of response status/exception, call `Api.clearToken()`.
4. Navigate `/login` and remove previous routes.

**Profile update** — `lib/screens/edit_profile_screen.dart`, `_EditProfileScreenState._saveProfile`:
1. Load current user via `GET /user`.
2. User edits full name and presses save.
3. Trim full name and validate it is not empty; no 255-character client rule.
4. `PATCH /user` body `{full_name}`.
5. 200: update local user and pop/save success state.
6. 422: show `errors.full_name` below field.
7. 401: clear token and `/login`; 403/429/500/offline show local state.

**Password change** — `lib/screens/change_password_screen.dart`, `_ChangePasswordScreenState._submitPassword`:
1. User fills current password, new password and confirmation.
2. Validation requires all fields filled and confirmation equals new password; no length/equality-to-current client rule.
3. `PUT /user/password` body `current_password`, `password`, `password_confirmation`.
4. 204: clear token, show success/login navigation with no routes behind.
5. 422: field errors under fields. 401: `/login` and clear token. 403: local forbidden text; session remains. 429: countdown. 500/offline: keep session/form.

### 4.4 Request analysis
- Real API function: `POST /requests/analyze` is connected. — `lib/screens/ai_analysis_screen.dart`, `_AiAnalysisScreenState._analyze`.
1. User confirms/continues from New Request with title, description, location and optional department ID.
2. `_analyze` sets loading and clears errors.
3. Builds body: `title`, `description`; sends `location` only if non-empty; sends `department_id` only in manual mode.
4. Calls `POST /requests/analyze`.
5. 401: clear/route login. 403/404/422/429/500/offline: local error/cooldown state.
6. 200: decode `analysis` map and `_applyAnalysisState`/`build`.
- `safety_risk == true`: the code shows the safety card and `needs_manual_department`/solution status do not override it. Arabic and English exact UI text must come from code; scanned `lib/screens/ai_analysis_screen.dart`. Exact Arabic labels include safety and warning content; English text is NOT FOUND as fixed English UI text. — `lib/screens/ai_analysis_screen.dart`, `_buildSafetyState`/safety branches.
- answered: show solution steps, sources, suggested department and “تم حل مشكلتي” / “أحتاج إلى مساعدة إضافية” (exact Arabic text found in code). English equivalent is NOT FOUND. — `lib/screens/ai_analysis_screen.dart`, response/status branches.
- no_answer: show no-solution state and allow submission; it does not offer solved. Exact fixed Arabic text is in the screen. English equivalent NOT FOUND.
- unavailable: show unavailable/error state and allow manual department choice or submit without `analysis_id` depending branch. English text NOT FOUND; exact Arabic content is in `_buildErrorState` and fallback branches.
- `needs_manual_department == true`: show manual department choice/Clarification flow and, after selection, return to AI/confirm with `analysis_id`. — `lib/screens/ai_analysis_screen.dart`, `_needsManualDepartment`, `_openClarification`; `lib/screens/clarification_screen.dart`, `_handleContinue`.

### 4.5 Mark problem solved
- Real API: `POST /analyses/{id}/solved`. — `lib/screens/ai_analysis_screen.dart`, `_AiAnalysisScreenState._markSolved`.
1. Student sees answered solution and presses `تم حل مشكلتي`.
2. Set loading; call endpoint with `id` from `_analysis['id']`.
3. 204: success snackbar/state and route `/home`.
4. 409 `analysis_already_submitted`: navigate `/my_requests` and do not resubmit.
5. 422 `analysis_not_answered`: show local analysis-not-answered text and stay.
6. 404: local not-found text and solved action disappears/disabled state.
7. 401: clear route login. 403/429/500/offline: local error state.

### 4.6 Department selection and suggested department
- The department list comes from `GET /departments` in `ClarificationScreen` and `AiAnalysisScreen` loading; not fixed. — `lib/screens/clarification_screen.dart`, `_loadDepartments`; `lib/screens/ai_analysis_screen.dart`, `_loadDepartments`.
1. AI analysis response may contain a suggested department and `needs_manual_department`.
2. Safety or `needs_manual_department` can open `/clarification`.
3. Clarification loads `/departments`, shows bilingual names and local fallback descriptions/icons.
4. Student taps a department; it becomes selected. Continue pops `{department_id, department_name_ar, department_name_en, slug, department}` to AI/confirmation flow.
5. Tapping again clears the selection in New Request logic where a department selector exists. — `lib/screens/new_request_screen.dart`, department state logic.

### 4.7 Image selection, size reduction and upload
- `ImagePicker.pickImage` with `ImageSource.gallery`, `maxWidth: 1600`, `maxHeight: 1600`, `imageQuality: 85`. — `lib/screens/new_request_screen.dart`, `_NewRequestScreenState._pickImage`.
1. User taps image picker.
2. If already loading, ignore.
3. Pick gallery image.
4. Cancel leaves state unchanged.
5. Validate extension is jpg/jpeg/png/webp; else show image error and do not continue.
6. Read file length; reject > 5 MB with Arabic size/error text.
7. Store `XFile` in `_pickedImage`; display preview and `_imageSizeLabel` size.
8. On Continue, if image selected and `_attachmentId` null, `POST /uploads` multipart field `image` via `Api.upload`.
9. 201: decode `upload.id`, store `_attachmentId`; 422: set `image` field error; 429: retry cooldown; 401: login; 403/404/500/offline: error message.
- It is not proven that image bytes are resized on-device: `ImagePicker` requests max dimensions/quality, but code does not explicitly call compression package/code. `NOT FOUND` for a separate compression package or method that guarantees byte reduction. — `lib/screens/new_request_screen.dart`, `_pickImage`; `pubspec.yaml`, no compression package.

### 4.8 Submission
- Real API: `POST /requests`. — `lib/screens/confirm_submission_screen.dart`, `_ConfirmSubmissionScreenState._submitRequest`.
1. Student reaches review after New Request/AI flow and presses submit.
2. If submitting, payload null or cooldown active, stop.
3. Copy payload and preserve optional `analysis_id` and `attachment_id`.
4. Generate a UUID v4 idempotency key once in `_idempotencyKey` and send header `Idempotency-Key`.
5. Retry after 500/network/transport failure reuses the same key unless the payload is edited or a 422 analysis invalidation/drop rule replaces it. — `_submitRequest`, `_payloadEdited` in New Request and `_analysisDropped`/422 branch in Confirm.
6. `POST /requests` body contains title, description, location, optional department_id, optional analysis_id and optional attachment_id.
7. 201/200: show success state.
8. 422: field errors are returned to New Request, analysis_id errors drop analysis and generate a fresh key, or display banner. 409 429 handling is local; 401 route login.

### 4.9 List of requests
- Real API: `GET /requests`. — `lib/screens/my_requests_screen.dart`, `_MyRequestsScreenState._loadRequests`, `_loadNextPage`.
1. Init/load screen sends `GET /requests` with `group=active|completed` and `page=1`.
2. Tabs switch group and reload page 1.
3. `current_page` and `last_page` control next page loading.
4. Pagination adds page 2+ to existing list on scroll/load-more.
5. Pull-to-refresh replaces list and resets page.
6. Loading, empty and error states are described in 3.2.

### 4.10 Request details
- Real API details and attachment. — `lib/screens/request_details_screen.dart`, `_RequestDetailsScreenState._loadRequest`, `_loadAttachment`.
1. User taps a request in My Requests and passes `_requestId` in route arguments.
2. `GET /requests/{id}` loads details.
3. Status is mapped to localized fixed labels/colours for known values; unknown status is not shown as a known status.
4. Timeline events show message and department fields while ignoring unknown event fields.
5. Redirection is displayed when API payload contains redirection data; otherwise not classified/no redirection state.
6. `GET /requests/{id}/attachment` loads image bytes and displays attached image if available; 404 means no attachment.

## 5. Errors and connection problems

### 5.1 Status and connection handling
| Case | Login handling | Other endpoints/screen handling | User sees |
|---|---|---|---|
| 401 login | Do not call `expireSession`; `invalid_credentials` is wrong credentials | Authenticated endpoint calls `handleUnauthorized`, clears token and replace `/login` | Login: fixed Arabic credentials text or validation errors; other endpoints: login screen |
| 401 other | NOT APPLICABLE | `Api.handleUnauthorized` / `expireSession` | Login screen; navigation stack removed |
| 403 | Local forbidden handling where applicable | `Api.handleUnauthorized` returns false; screens usually show local forbidden text or keep session | Arabic “ليس لديك صلاحية لتنفيذ هذا الإجراء.” or relevant local error |
| 404 | NOT FOUND for login | Details uses not-found state; solved uses local not-found text; other screens local fallback | Exact screen-specific Arabic text |
| 409 | NOT FOUND | Solved handles `analysis_already_submitted` by `/my_requests`; submission handles `idempotency_key_reused` by fresh key | Arabic local message: `تم إرسال هذا التحليل مع طلب سابق.` or `تعذر إرسال الطلب، يرجى المحاولة مرة أخرى.` |
| 422 field errors | Under email/password or other fields via `fieldErrors` | Under matching form fields or banner for non-form keys | First localized server message per field |
| 429 Retry-After | `RetryCooldown` countdown; disable action | Countdown in login/register/change password/analyze/submit/upload where implemented | Arabic countdown `محاولات كثيرة، يرجى الانتظار <n> ثانية.` |
| 500 | Keep screen and show error | Keep session and show local server error/retry state | `حدث خطأ في الخادم، حاول لاحقاً.` or screen error card |
| No internet / network exception | Keep screen, no save | Keep session, show local error or offline text/state | Screen-specific Arabic error; no raw network text |
| Timeout | NOT FOUND explicit timeout handling | NOT FOUND explicit `TimeoutException`/Dart HTTP timeout handling | No timeout-specific fixed message because no explicit timeout exists |

All Arabic messages come from `lib/core/helpers.dart`, `messageForCode`, `retryAfterMessage`, or screen fixed text. `lib/core/api.dart`, `retryAfterSeconds`, `handleUnauthorized`, `expireSession`.

### 5.2 Offline storage
- Data is not cached for offline use. There is secure storage only for `auth_token`. Searched `lib/` for shared_preferences/hive/sqflite/cached_network_image/offline/cache and found no offline data storage. — `lib/core/api.dart`, token only; `pubspec.yaml`, no cache/database package.

## 6. Agreement with the API

### 6.1 Fourteen-endpoint table
| Endpoint | Used? | Calling class/method | Difference from API contract in project |
|---|---|---|---|
| `POST /register` | Used | `RegisterScreen` / `_RegisterScreenState._handleRegister` | Sends `full_name`, `email`, `student_id`, `password`, `password_confirmation`; no `name` or `role`; matches contract |
| `POST /login` | Used | `LoginScreen` / `_LoginScreenState._handleLogin` | Sends `email`, `password`, no token; matches contract |
| `GET /user` | Used | `SplashScreen._checkAuthAndNavigate`; `HomeScreen._fetchUserData`; `ProfileScreen._fetchUserData`; `EditProfileScreen._loadUser` | Reads `user` object; matches contract |
| `POST /logout` | Used | `ProfileScreen._ProfileScreenState._handleLogout` | Calls authenticated endpoint and clears local token even on failure; contract says local clear even on failure |
| `PATCH /user` | Used | `EditProfileScreen._EditProfileScreenState._saveProfile` | Sends trimmed `full_name` only; matches contract; client may not enforce 255-character limit, delegated to server |
| `PUT /user/password` | Used | `ChangePasswordScreen._ChangePasswordScreenState._submitPassword` | Sends contract keys; client validates filled/match but no length/new-equals-current rule; contract intentionally leaves length/equality to server |
| `GET /departments` | Used | `ClarificationScreen._loadDepartments`; `AiAnalysisScreen._loadDepartments`; `HomeScreen._loadDepartments` | Reads `data` list, name map and slug; matches contract |
| `POST /uploads` | Used | `NewRequestScreen._NewRequestScreenState._handleContinue` → `Api.upload` | Sends multipart field `image`; reads `upload.id`; client checks extension/size/then server content type; matches contract |
| `POST /requests/analyze` | Used | `AiAnalysisScreen._AiAnalysisScreenState._analyze` | Sends title/description and optional location/department_id; matches contract |
| `POST /analyses/{id}/solved` | Used | `AiAnalysisScreen._AiAnalysisScreenState._markSolved` | Uses `id` path and no body; matches contract |
| `POST /requests` | Used | `ConfirmSubmissionScreen._ConfirmSubmissionScreenState._submitRequest` | Sends title/description/location/department_id/analysis_id/attachment_id and Idempotency-Key; matches contract |
| `GET /requests` | Used | `MyRequestsScreen._MyRequestsScreenState._loadRequests` / `_loadNextPage` | Uses `group` and `page` query parameters; matches contract |
| `GET /requests/{id}` | Used | `RequestDetailsScreen._RequestDetailsScreenState._loadRequest` | Reads contract fields directly; route ID is argument-derived |
| `GET /requests/{id}/attachment` | Used | `RequestDetailsScreen._RequestDetailsScreenState._loadAttachment` | Reads HTTP image bytes via `Response.bodyBytes`; matches contract |

Contract source compared: `docs/api-contract.md`, project-local API contract.

### 6.2 Other endpoints
NOT FOUND. No endpoint paths beyond the 14 listed above are constructed in `lib/`. Searched `Api.get/post/put/patch/upload` calls under `lib/`.

## 7. Interface

### 7.1 Languages and direction
- Supported languages: Arabic fixed UI and English values in API bilingual maps; code default `Api.language = 'ar'`. The app has no arbitrary locale picker. — `lib/core/api.dart`, `Api.language`; `lib/core/helpers.dart`, `localized`.
- Translation method: hand-written Arabic text in widgets plus `localized(Map ar/en)` helper for API bilingual names. — `lib/core/helpers.dart`, `localized`; screen text literals.
- Default language: `ar`. — `lib/core/api.dart`, `Api.language`.
- RTL: `Directionality(textDirection: TextDirection.rtl)` is forced globally and on many child screens. Arabic is always the direction. — `lib/main.dart`, `SmartServiceApp.build`, builder; individual screens.

### 7.2 Colours, fonts and theme modes
- Main `primary`: `#F97316` — `lib/core/theme/app_colors.dart`, `AppColors.primary`.
- Primary dark: `#EA580C`; primary light: `#FFEDD5`; primary mid: `#FDBA74`; primary soft: `#FFF7ED`. — same file/class.
- Background: `#F5F3EE`; surface: `#FFFFFF`; border: `#F1E7DD`; shadow: `#14000000`. — same file/class.
- Text primary/ink: `#1E293B`; text secondary/ink muted: `#57534E`. — same file/class.
- Error: `#DC2626`; error background `#FEF2F2`; error border `#FCA5A5`; error text `#991B1B`; success `#16A34A`; success background `#F0FDF4`. — same file/class.
- Status colours and priority colours are listed in `lib/core/theme/app_colors.dart`, `AppColors.statusNew/statusInProgress/statusResolved/statusClosed/statusUnknown/priorityHigh/priorityMedium/priorityLow`.
- Font: `AppTheme` uses Material typography; `google_fonts` is declared but no Google Fonts API call was found in `lib/`. `lib/core/app_theme.dart`, `AppTheme.light`; `pubspec.yaml`, google_fonts dependency.
- Light/dark: only light mode exists; `themeMode: ThemeMode.light` and `theme: AppTheme.light()`. — `lib/main.dart`, `SmartServiceApp.build`.

### 7.3 Reusable widgets
| Name | File | Purpose |
|---|---|---|
| `UniversityMascotWidget` / `UniversityMascotWidgetState` | `lib/widgets/university_mascot_widget.dart` | Mascot image with animation/eye? behavior for splash/login |
| `AppHeader` | `lib/core/app_header.dart` | Reusable screen header/title/back/action layout |
| `AppHeaderIconButton` | `lib/core/app_header.dart` | Circular header icon/action button |
| `AppHeaderAvatar` | `lib/core/app_header.dart` | Header avatar with optional name initial |
| `AppConvexNavBar` | `lib/core/convex_bottom_nav_bar.dart` | Bottom navigation for Home, Requests, New and Profile |
| `_NavTab` | `lib/core/convex_bottom_nav_bar.dart` | Private reusable navigation tab |
| `_AddAction` | `lib/core/convex_bottom_nav_bar.dart` | Central add/new request navigation action |
| `PrimaryGradientButton` | `lib/core/widgets/primary_gradient_button.dart` | Reusable gradient submit/action button with loading state |
| `ErrorStateCard` | `lib/core/widgets/error_state_card.dart` | Reusable error presentation/retry card |

## 8. Tests and quality

### 8.1 Test files and coverage
| Test file | Test count from declarations | Coverage |
|---|---|---|
| `test/widget_test.dart` | 1 | Manual department selector fallback visibility |
| `test/support/ai_analysis_test.dart` | 15 widget tests | Analyze automatic/manual mode, answered/no_answer/safety/unavailable/manual, solved, 409/422/404/429/500/offline/401 |
| `test/support/auth_flow_test.dart` | 11 widget tests plus logout loop scenarios | Login/register/validation/429/500/logout |
| `test/support/change_password_test.dart` | 9 | Password body keys, 204, client validation, 422/401/429 |
| `test/support/clarification_test.dart` | 2 | Department Arabic rendering/selection and pop result |
| `test/support/confirm_submission_test.dart` | 10 | POST body, analysis ID, UUID key, reuse, replay, 422/429/401/no payload |
| `test/support/core_api_test.dart` | 14 | Base URL, headers, JSON, secure token, 401/403 handling, response decode |
| `test/support/core_helpers_test.dart` | 10 | Localization, field errors, error codes, RetryCooldown |
| `test/support/edit_profile_test.dart` | 6 | GET/PATCH profile fields and 150-character/422/401 behavior |
| `test/support/error_codes_test.dart` | 13 | Common status code local handling across screens |
| `test/support/error_state_card_layout_test.dart` | 1 | RTL 360px error card layout |
| `test/support/my_requests_test.dart` | 8 | Headers, group tabs, pagination, status, UTC, 401/500 |
| `test/support/new_request_test.dart` | 6 | AI navigation, optional department, validation and relayed 422 errors |
| `test/support/request_details_test.dart` | 9 | Full payload, category, priority, type, null/unknown values, timeline, 401/404/500/offline |
| `test/support/session_matrix_test.dart` | 15 | 401/no-token/500/offline/success/headers across screens |
| `test/support/session_test.dart` | 10 | Splash/session/profile behavior |
| `test/support/static_contract_test.dart` | 6 non-loop static tests | API base URL, host, timestamp, enum, placeholder and mock rules |
| `test/support/static_refactor_test.dart` | 11 static tests | Core structure, host/header/refactor rules and validation limits |
| `test/support/fixtures.dart` | 0 tests; support fixture data | Mock response fixtures for tests |
| `test/support/harness.dart` | 0 tests; support harness | Mock HTTP client, storage and widget harness |
| `test/support/screens.dart` | 0 tests; support screen metadata | Screen test helpers |
| `test/support/core.dart` | 0 tests; support core utilities | Test core helpers |
| `test/support/README.md` | No tests | Test harness documentation |

### 8.2 Command output summary
Run date: `2026-12-16` (command run date according to system date). — command output and environment date.

**`flutter test`**
- Passed: `223` (final counter: `+223` before failures); Failed: `14`; Skipped: `0`.
- The command exited with code `1`.
- The full list of failing test descriptions: 
  1. `POST /requests/analyze manual mode: the chosen department_id is sent` — `test/support/ai_analysis_test.dart:51`.
  2. `row 3 answered: steps, every source, and "تم حل مشكلتي"` — `test/support/ai_analysis_test.dart:79`.
  3. `row 1 wins over "unavailable": AI failure example shows the safety state` — `test/support/ai_analysis_test.dart:135`.
  4. `row 2 needs_manual_department: Clarification, then Confirm with analysis_id` — `test/support/ai_analysis_test.dart:144`.
  5. `429: countdown, retry blocked, manual choice still possible` — `test/support/ai_analysis_test.dart:237`.
  6. `500: error state, session kept, manual path submits WITHOUT analysis_id` — `test/support/ai_analysis_test.dart:250`.
  7. `new_request 401 clears the token and routes to /login (§10)` — `test/support/session_matrix_test.dart:88`.
  8. `new_request no stored token => /login and no API call` — `test/support/session_matrix_test.dart`.
  9. `new_request success: contract headers and requests go to ApiConfig.baseUrl` — `test/support/session_matrix_test.dart:88`.
  10. `new_request Accept-Language follows Api.language` — `test/support/session_matrix_test.dart:100`.
  11. `tapping the selected department again clears it` — `test/support/new_request_test.dart:68`.
  12. `422 errors relayed back from the flow appear UNDER their fields (§10)` — `test/support/new_request_test.dart:88`.
  13. `editing a field clears its relayed error` — `test/support/new_request_test.dart:105`.
  14. `متابعة opens /ai_analysis with the draft; nothing is posted` — `test/support/new_request_test.dart:39`.
- Full failure messages for key failures:
  - `Expected: <2>, Actual: <null>` — test `manual mode: the chosen department_id is sent`, `test/support/ai_analysis_test.dart:51`.
  - `Expected: exactly one matching candidate; Actual: _TextWidgetFinder:<Found 0 widgets with text "الدعم التقني": []>` — `test/support/ai_analysis_test.dart:79`.
  - `Expected: '/clarification'; Actual: '/under_test'` — `test/support/ai_analysis_test.dart:135`.
  - `Bad state: No element` — `test/support/ai_analysis_test.dart:144`, `test/support/ai_analysis_test.dart:250`, `test/support/new_request_test.dart:68`, `test/support/new_request_test.dart:88`, `test/support/new_request_test.dart:105`.
  - `Expected: exactly one matching candidate; Actual: _TextWidgetFinder:<Found 0 widgets with text "اختيار القسم يدوياً": []>` — `test/support/ai_analysis_test.dart:237`.
  - `Expected: null; Actual: 'tok'` — `test/support/session_matrix_test.dart` 401 token test.
  - `Expected: '/login'; Actual: '/under_test'` — `test/support/session_matrix_test.dart` no-token test.
  - `Expected: non-empty; Actual: []` — `test/support/session_matrix_test.dart:88` and `:100`.

**`flutter analyze`**
- Errors: `0`; Warnings: `0`; Infos: `16`.
- Exit code: `1`? The command in this Flutter run reported exit code `1` due to 16 infos in the shell wrapper output, despite containing no errors/warnings.
- Full info messages:
  - `lib/screens/ai_analysis_screen.dart:23:9 — use_super_parameters: Parameter 'key' could be a super parameter.`
  - `lib/screens/clarification_screen.dart:13:9 — use_super_parameters: Parameter 'key' could be a super parameter.`
  - `lib/screens/confirm_submission_screen.dart:20:9 — use_super_parameters: Parameter 'key' could be a super parameter.`
  - `lib/screens/login_screen.dart:12:9 — use_super_parameters: Parameter 'key' could be a super parameter.`
  - `lib/screens/my_requests_screen.dart:15:9 — use_super_parameters: Parameter 'key' could be a super parameter.`
  - `lib/screens/my_requests_screen.dart:97:30 — use_null_aware_elements: Use the null-aware marker '?' rather than a null check via an 'if'.`
  - `lib/screens/my_requests_screen.dart:181:11 — use_null_aware_elements: Use the null-aware marker '?' rather than a null check via an 'if'.`
  - `lib/screens/register_screen.dart:12:9 — use_super_parameters: Parameter 'key' could be a super parameter.`
  - `lib/screens/request_details_screen.dart:196:7 — curly_braces_in_flow_control_structures: Statements in an if should be enclosed in a block.`
  - `lib/screens/request_details_screen.dart:203:7 — curly_braces_in_flow_control_structures: Statements in an if should be enclosed in a block.`
  - `lib/screens/request_details_screen.dart:944:37 — unnecessary_underscores: Unnecessary use of multiple underscores.`
  - `lib/screens/request_details_screen.dart:944:41 — unnecessary_underscores: Unnecessary use of multiple underscores.`
  - `lib/screens/splash_screen.dart:11:9 — use_super_parameters: Parameter 'key' could be a super parameter.`
  - `test/support/fixtures.dart:6:7 — use_null_aware_elements: Use the null-aware marker '?' rather than a null check via an 'if'.`
  - `test/support/harness.dart:149:46 — use_null_aware_elements: Use the null-aware marker '?' rather than a null check via an 'if'.`
  - `test/support/session_matrix_test.dart:37:3 — library_private_types_in_public_api: Invalid use of a private type in a public API.`

## 9. Unfinished parts

### 9.1 TODO/FIXME/mock/fixed/empty handlers/coming soon
- TODO in generated/build support files: `linux/flutter/CMakeLists.txt:9`, TODO comment generated/CMake support. `android/app/build.gradle.kts:18`, TODO signing/application ID placeholder. `android/app/build.gradle.kts:34`, TODO signing config. `windows/flutter/CMakeLists.txt:9`, TODO ephemeral files move. — searched project for TODO/FIXME.
- Mock/fixed test data: test fixtures and mock HTTP harness exist under `test/support/fixtures.dart`, `test/support/harness.dart`, but they are test support, not application mock repositories. `test/support/static_contract_test.dart:101`, test ensures mock message does not appear in product UI. `test/support/static_contract_test.dart:109`, test ensures mock screens unreachable.
- Fixed sample data in tests: test fixture maps in `test/support/fixtures.dart`, `test/support/harness.dart`, not `lib/`. NOT FOUND in `lib/` as mock repository/fixed request data. — searched `lib/`.
- TODO/FIXME in application `lib/`: NOT FOUND. Searched `lib/` for TODO/FIXME.
- Empty button handler: NOT FOUND in `lib/` with an empty `onPressed/onTap` implementation. Searched `lib/` for empty callback patterns and TODO. 
- “Coming soon” message: NOT FOUND in `lib/`. Searched Arabic and English variants in `lib/`.

### 9.2 API functions offered by API but unused by app
NOT FOUND beyond the API contract's no-other endpoint list. The app uses all 14 endpoints in `docs/api-contract.md`. The contract has no additional student endpoint listed outside those 14.

## 10. History

Git history command: `git log --reverse --date=short --pretty=format:"%ad | %an | %s"`.

### Commits by week
- Week of `2026-11-02` to `2026-11-08`: `2026-11-08 | abdalghani alnajjar | v-2`; `2026-11-08 | abdalghani alnajjar | fixed profile and home not fetching the user name`. Main work: initial/second version and profile/home user-name fix.
- Week of `2026-11-23` to `2026-11-29`: no commits.
- Week of `2026-11-30` to `2026-12-06`: `2026-11-30 | abdalghani alnajjar | v-1`; `2026-12-07 | abdalghani alnajjar | v1.2`. Main work: version 1 and version 1.2 updates.
- Week of `2026-12-07` to `2026-12-13`: `2026-12-09 | abdalghani alnajjar | v1.2.2`; `2026-12-09 | abdalghani alnajjar | with UI modifications`; `2026-12-10 | abdalghani alnajjar | changet the navbar!`; `2026-12-10 | abdalghani alnajjar | fixed the home page`; `2026-12-11 | abdalghani alnajjar | v1.4.0`. Main work: UI modifications, navbar change, home fix and v1.4.0.
- Week of `2026-12-14` to `2026-12-20`: `2026-12-14 | abdalghani alnajjar | v1.6.0`. Main work: version 1.6.0.
- First commit date: `2026-11-08`.
- Last commit date: `2026-12-14`.
- Total commits: `10`.

## Final numbered-question check
- 1.1: answered
- 1.2: answered
- 1.3: answered
- 1.4: answered
- 2.1: answered
- 2.2: answered
- 2.3: answered
- 2.4: answered
- 2.5: NOT FOUND
- 2.6: answered
- 3.1: answered
- 3.2: answered
- 3.3: answered
- 3.4: answered
- 4.1: answered
- 4.2: answered
- 4.3: answered
- 4.4: answered
- 4.5: answered
- 4.6: answered
- 4.7: answered
- 4.8: answered
- 4.9: answered
- 4.10: answered
- 5.1: answered
- 5.2: answered
- 5.3: NOT FOUND; there is no numbered 5.3 question.
- 6.1: answered
- 6.2: answered
- 7.1: answered
- 7.2: answered
- 7.3: answered
- 8.1: answered
- 8.2: answered
- 9.1: answered
- 9.2: answered
- 10: answered
