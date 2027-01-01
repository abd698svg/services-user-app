# Request flow (Phase 4 decision)

Contract: `docs/api-contract.md` v1.4 (§1 Typical flow, §5, §10). This file decides
how the screens are chained before any Phase 5 code is written. Phase 5 builds
exactly this; change this file first if a decision changes.

## 1. Decisions

1. **One flow, three screens plus the result:**
   `New request → AI analysis → Confirm submission → Request details`.
2. **Only Confirm submission calls `POST /requests`.** New request stops submitting.
3. **Confirm submission owns the `Idempotency-Key`.** One key per payload it shows;
   a new key whenever the payload changes (see §5).
4. **New request owns the image upload.** It uploads before leaving the screen
   (contract §1 step 3: upload before analysis) and passes `attachment_id` on.
5. **AI analysis owns the analysis.** It calls `POST /requests/analyze` and
   `POST /analyses/{id}/solved`, and passes `analysis_id` on.
6. **New request has no department picker.** It never sends `department_id` to
   analyze, so triage is always automatic. Manual mode (contract §5) is not used.
7. **AI analysis owns the department choice.** It loads `GET /departments` and
   shows the list on every state (safety, manual, failed, success). The AI's
   department is preselected and labelled "اقتراح الذكاء الاصطناعي"; the student
   can change it. With no suggestion, nothing is preselected and the primary
   button stays disabled until the student picks. Clarification is no longer part
   of this flow.
8. **A changed department does not re-run the analysis** (limit: 6 per minute, 30
   per hour). The solution stays. The type, category and priority rows are replaced
   by a note that the AI classification will not be applied, because the server
   applies it only to the suggested department (contract §5).
9. **AI analysis otherwise keeps its UI.** No "محاكاة فشل AI" demo button, and it
   has the safety state the contract requires (§3, row 1).

## 2. Routes and arguments

All arguments are plain `Map<String, dynamic>` passed as route `arguments`.

| From → To | How | Arguments |
|---|---|---|
| Home / My requests / nav bar → New request | `pushNamed('/new_request')` | none |
| New request → AI analysis | `pushNamed('/ai_analysis', arguments: draft)` | **draft** (below) |
| AI analysis → Confirm submission | `pushNamed('/confirm_submission', arguments: payload)` | **payload** (below) |
| AI analysis, solved → Home | `pushNamedAndRemoveUntil('/home', (r) => false)` | none |
| Confirm submission, success → Request details | `pushNamedAndRemoveUntil('/request_details', (r) => r.isFirst, arguments: id)` | request id; the finished flow is removed so back never returns to a used analysis |

Results popped back (implemented in Phase 5):

| From → To | Pop result | Receiver does |
|---|---|---|
| AI analysis → New request | `{'field_errors': Map<String, String>}` | shows each error under its field; `attachment_id` → image error + re-upload |
| Confirm submission → AI analysis | `{'field_errors': …}` | only `department_id`: stays, clears the pick, shows the error on the picker and reloads departments. Anything else: relays it to New request (pops again) |
| Confirm submission → AI analysis | `{'analysis_dropped': true}` | stops offering the dropped `analysis_id` |

**draft** (built by New request after a successful upload, or with no image):

```dart
{
  'title': String,             // trimmed, not empty
  'description': String,       // trimmed, not empty
  'location': String?,         // null when empty
  'attachment_id': String?,    // upload UUID, null when no image
}
```

**payload** (built by AI analysis; Confirm submission already reads these keys):

```dart
{
  'title': String,
  'description': String,
  'location': String?,
  'department_id': int,        // never null here
  'department_name': String,   // shown in the confirmation sheet
  'attachment_id': String?,
  'analysis_id': int?,         // null when analysis failed (network / 500 / 429)
}
```

Which department goes into **payload**:
1. the department the student picked on AI analysis;
2. otherwise `analysis.suggestion.department.id`.
If neither exists, the primary button is disabled. Running the analysis again
clears the student's pick.

If `GET /departments` fails, show a retry. A suggested department can still be
submitted; without one the student must retry.

## 3. AI analysis: response → state

Check the rows **in this order** and stop at the first match (contract §5:
`safety_risk` wins over everything).

| # | Condition | State shown | Primary action | Secondary action |
|---|---|---|---|---|
| 1 | `analysis.safety_risk == true` | **Safety state (new):** warning card, no solution, no steps | "إرسال الطلب للقسم" → Confirm (department rule above) | — |
| 2 | `analysis.status == "unavailable"` or `needs_manual_department == true` | Existing error state ("تعذر إكمال التحليل الآلي…") | Pick a department, then "متابعة" → Confirm, **with** `analysis_id` | Retry analyze |
| 3 | `solution.status == "answered"` | Existing success state: suggestion + steps + **all** `sources[].title` | "أحتاج إلى مساعدة إضافية" → Confirm with `analysis_id` | "تم حل مشكلتي" → `POST /analyses/{id}/solved` |
| 4 | anything else (`no_answer`, `unavailable`, `safety_blocked`) | Existing success state **without** the solution section | "أحتاج إلى مساعدة إضافية" → Confirm with `analysis_id` | — |

Display mapping (contract §6; never show raw codes):

| Field | Values → label |
|---|---|
| `suggestion.type` | `issue` مشكلة · `service_request` طلب خدمة · `inquiry` استفسار · null/unknown غير مصنف |
| `suggestion.priority` | `low` / `medium` / `high` (lowercase; the mock's `'Medium'` must go) · null → hide chip |
| `suggestion.department`, `suggestion.category` | `localized(x['name'])`; null → غير مصنف |

## 4. Errors per step

| Step | Response | Behaviour |
|---|---|---|
| New request upload | 422 `errors.image` | Under the image (already implemented) |
| AI analyze | 422 | Pop back to New request and show `errors.<field>` under its field (title / description / location) |
| AI analyze | 429 | `RetryCooldown` on the retry button; the picker and "متابعة" stay available → Confirm **without** `analysis_id` |
| AI analyze | 500 / network / timeout (use 30 s) | Existing error state; retry, or manual department **without** `analysis_id`. (A slow AI is not an error: the server itself answers `200` with `status: "unavailable"` when its time budget runs out, which is row 2 of §3.) |
| Solved | 204 | Snackbar "سعدنا بحل مشكلتك" → Home. Do **not** say a request was closed: none exists |
| Solved | 422 `analysis_not_answered` | `messageForCode(code)`; offer "أحتاج إلى مساعدة إضافية" with `analysis_id` (it is still usable) |
| Solved | 409 `analysis_already_submitted` | `messageForCode(code)` → My requests. A request already exists for this analysis (e.g. an earlier submit whose response was lost); offering to submit again would create a duplicate |
| Solved | 404 | `messageForCode('not_found')`; offer "أحتاج إلى مساعدة إضافية" **without** `analysis_id` |
| Confirm submit | 422 `errors.attachment_id` | Upload expired/claimed: pop to New request with the image error; it clears `attachment_id` and re-uploads |
| Confirm submit | 422 `errors.analysis_id` | Analysis expired (24 h) or used: drop `analysis_id`, new key, show the `errors.analysis_id` text in the banner, student taps send again (the request goes without the analysis) |
| Confirm submit | 422 only `errors.department_id` | Return to AI analysis; show the error on the picker and reload departments; the student picks again |
| Confirm submit | 422 other fields | Pop to New request; show under the fields |
| Confirm submit | 422 `idempotency_key_reused` | New key, show message (already implemented) |
| Confirm submit | 422 `errors.idempotency_key` | The key is malformed (should not happen with the UUID generator): new key, show the banner, student taps send again |
| Confirm submit | 429 | `RetryCooldown` on "إرسال الطلب" |
| Any step | 401 | `handleUnauthorized` / `SessionExpired` as everywhere else |

## 5. IDs and their lifetimes

| ID | Created by | Valid for | Becomes invalid when |
|---|---|---|---|
| `attachment_id` | New request (`POST /uploads`) | 24 h, one use | the request is created, or it expires |
| `analysis_id` | AI analysis (`POST /requests/analyze`) | 24 h, one use | submitted with a request, marked solved, or expired |
| `Idempotency-Key` | Confirm submission (`initState`) | the payload it was made for | any payload field changes, `idempotency_key_reused`, or success |

Key rules (contract §10): reuse the key only when retrying the **same** payload after
a network failure or 5xx; the payload includes `attachment_id` and `analysis_id`.
Confirm submission cannot edit fields, so its key changes only when it drops
`analysis_id` (§4) or the server says `idempotency_key_reused`.

## 6. Back navigation

- AI analysis → back to New request: the analysis and the department pick are
  abandoned (the analysis expires on its own). Pressing "متابعة" again runs a **new** analysis. Mind the limit: 6 per
  minute, 30 per hour.
- Confirm submission → back to AI analysis: nothing is sent; the same
  `analysis_id` can be used again.
- New request keeps its `attachment_id` while the student goes back and forth, and
  clears it only when the image changes or the server rejects it.

## 7. Test impact (update in Phase 5)

- `new_request_test.dart`: 8 tests post `/requests` from New request. Move the
  POST-body, idempotency, 201/200-replay, 422 and 429 tests to a new
  `confirm_submission_test.dart`. New request tests check the draft it passes to
  `/ai_analysis` and the upload.
- `error_codes_test.dart` "new request" group: same move. Its 409 case is not a
  contract status (`idempotency_key_reused` is a 422); change it to 422.
- `clarification_test.dart`: remove it if the Clarification screen is deleted.
- `new_request_test.dart` also: no department picker, no `GET /departments`, and
  no `department_id` in the draft.
- `fixtures.dart`: add the six `analyze-*` examples from contract §5 and an
  `analysis_id` on the request fixture; update the "v1.2" header.
- New `ai_analysis_test.dart`: one test per row of the §3 table, plus solved
  204/409/422, analyze 429, the preselected suggestion, an override, the disabled
  button with no suggestion, a failed `GET /departments` and a 422
  `department_id` from Confirm.

## 8. Phase 5 build order

1. AI analysis (this file §2, §3, §4)
2. Confirm submission (§4, §5)
3. New request (decisions 2, 4, 6; draft in §2)
4. Remove the `/clarification` route and screen if nothing else uses them
5. Tests (§7), then the full `flutter test`

## 9. Questions for the backend team

1. §9 of the contract still says "Until the AI analysis exists, the student always
   chooses the department manually." This contradicts §5. Remove it?
2. Can an analysis with `status: "unavailable"` or `safety_risk: true` be sent as
   `analysis_id`? §5 only says it needs "no outcome and no linked ticket". We assume
   yes.
3. In §5, solved is described with `rag_status: "answered"` while the response
   field is `solution.status`. Same thing?
