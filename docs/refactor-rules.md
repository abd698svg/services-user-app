# Refactor rules (apply to every screen you edit)

Use lib/core/api.dart (Api, SessionExpired) and lib/core/helpers.dart. Do not change UI
styling, colours, fonts, layout or Arabic copy. Edit files only; do NOT run flutter
analyze or tests.

1. Base URL: no literal host in screens. Replace
   http.get/post/put/patch(Uri.parse('http://.../api/xyz'), headers: ...) with
   Api.get('/xyz') / Api.post('/xyz', body: {...}) / Api.put / Api.patch.
   Query parameters go in `query:`. Login/register use `auth: false`.
2. Headers: delete every hardcoded Accept, Accept-Language, Content-Type and
   Authorization header in screens. Api adds them.
3. Errors: branch on Api.errorCode(response), never on response message text. Show
   messageForCode(code) in Arabic. Use the server message only for unknown codes.
   429 -> show seconds from Api.retryAfterSeconds(response).
   500 / network exception -> generic retryable error, NEVER clears the session.
4. 401 (not login): right after every authenticated call:
       if (!mounted) return;
       if (await Api.handleUnauthorized(context, response)) return;
   and add `on SessionExpired { if (mounted) await Api.expireSession(context); }`.
   Only a 401 may clear the token. Never touch FlutterSecureStorage or 'auth_token' in
   screens: use Api.readToken / saveToken / clearToken.
5. 422: fieldErrors(Api.decode(response)) -> store in `Map<String,String> _fieldErrors`
   -> InputDecoration(errorText: _fieldErrors['key']). Clear a field's error when that
   field changes. Client checks are ONLY "not empty" and "password == confirmation".
   Remove other client rules (min length, '@' check, new != current, name length cap).
   Keep the old banner only for non-field errors (network, 500, 429).
6. Remove imports that become unused (package:http, flutter_secure_storage, dart:convert).
