// Payloads shaped exactly like the contract (v1.4). Change here, not in tests.

Map<String, dynamic> errorJson(String code, String message, [Map<String, List<String>>? errors]) => {
      'code': code,
      'message': message,
      if (errors != null) 'errors': errors,
    };

Map<String, dynamic> userJson({
  String name = 'Student Example',
  String email = 'other.student@ypu.edu.sy',
  String studentId = '20259999',
}) =>
    {
      'user': {'id': 7, 'full_name': name, 'email': email, 'student_id': studentId, 'role': 'student'}
    };

const itDept = {
  'id': 1,
  'slug': 'it',
  'name': {'ar': 'الدعم التقني', 'en': 'IT Support'},
  'description': null,
};
const studentAffairsDept = {
  'id': 3,
  'slug': 'student-affairs',
  'name': {'ar': 'شؤون الطلاب', 'en': 'Student Affairs'},
  'description': {'ar': 'خدمات الطلاب', 'en': 'Student services'},
};
const maintenanceDept = {
  'id': 2,
  'slug': 'maintenance',
  'name': {'ar': 'الصيانة', 'en': 'Maintenance'},
  'description': null,
};

Map<String, dynamic> departmentsJson() => {
      'data': [itDept, maintenanceDept, studentAffairsDept]
    };

/// GET /requests/{id}. Every nullable field can be overridden with null.
Map<String, dynamic> requestDetail({
  int id = 123,
  String status = 'in_progress',
  Object? type = 'issue',
  Object? category = const {
    'key': 'network',
    'name': {'ar': 'الشبكات', 'en': 'Network'}
  },
  Object? priority = 'medium',
  Object? suggestedDepartment,
  Object? attachment = const {'mime': 'image/jpeg', 'size': 183422},
  List<Map<String, dynamic>>? timeline,
}) =>
    {
      'request': {
        'id': id,
        'title': 'Wi-Fi is down in building B',
        'description': 'No connection in the library since this morning.',
        'location': 'Building B, floor 2',
        'status': status,
        'type': type,
        'category': category,
        'priority': priority,
        'redirect_count': 1,
        'department': studentAffairsDept,
        'suggested_department': suggestedDepartment,
        'attachment': attachment,
        'created_at': '2026-11-09T23:30:00.000000Z',
        'updated_at': '2026-11-10T08:15:00.000000Z',
        'timeline': timeline ?? defaultTimeline(),
      }
    };

List<Map<String, dynamic>> defaultTimeline() => [
      {'type': 'created', 'created_at': '2026-11-09T23:30:00.000000Z'},
      {
        'type': 'status_changed',
        'from_status': 'new',
        'to_status': 'in_progress',
        'created_at': '2026-11-10T07:00:00.000000Z'
      },
      {
        'type': 'redirected',
        'from_department': itDept,
        'to_department': studentAffairsDept,
        'created_at': '2026-11-10T07:30:00.000000Z'
      },
      {
        'type': 'note',
        'message': 'Your request is being reviewed.',
        'created_at': '2026-11-10T08:15:00.000000Z'
      },
      // Contract §6: unknown event types must be ignored, never crash.
      {'type': 'event_from_the_future', 'created_at': '2026-11-10T08:16:00.000000Z'},
    ];

Map<String, dynamic> listItem(int id, String title,
        {String status = 'new', String createdAt = '2026-11-09T23:30:00.000000Z'}) =>
    {
      'id': id,
      'title': title,
      'status': status,
      'department': itDept,
      'created_at': createdAt,
    };

Map<String, dynamic> listPage(List<Map<String, dynamic>> items,
        {int page = 1, int lastPage = 1}) =>
    {
      'data': items,
      'meta': {'current_page': page, 'last_page': lastPage, 'per_page': 15, 'total': items.length},
    };

Map<String, dynamic> createdRequest() => {
      'request': {'id': 555, 'title': 'x', 'status': 'new'}
    };


// ---- Request flow (contract v1.4 §5, docs/request-flow.md §2) --------------

const _title = 'Wi-Fi is down';
const _description = 'No connection in the library since this morning.';

/// What New request passes to AI analysis.
Map<String, dynamic> requestDraft({
  int? departmentId,
  String? departmentName,
  String? attachmentId,
  String? location,
}) =>
    {
      'title': _title,
      'description': _description,
      'location': location,
      'department_id': departmentId,
      'department_name': departmentName,
      'attachment_id': attachmentId,
    };

/// What AI analysis passes to Confirm submission.
Map<String, dynamic> confirmPayload({int? analysisId = 101, String? attachmentId}) => {
      'title': _title,
      'description': _description,
      'location': null,
      'department_id': 1,
      'department_name': 'الدعم التقني',
      'attachment_id': attachmentId,
      'analysis_id': analysisId,
    };

/// POST /requests/analyze 200. Defaults = contract example `analyze-auto-answered`.
Map<String, dynamic> analysisJson({
  int id = 101,
  String status = 'success',
  String mode = 'auto',
  bool safetyRisk = false,
  bool needsManualDepartment = false,
  Object? department = itDept,
  Object? category = const {
    'key': 'network',
    'name': {'ar': 'الشبكة', 'en': 'Network'}
  },
  Object? type = 'issue',
  Object? priority = 'medium',
  Object? summary = 'The student cannot connect to campus Wi-Fi.',
  String solutionStatus = 'answered',
  List<String> steps = const ['Restart the device and reconnect to the campus network.'],
  List<Map<String, Object>> sources = const [
    {'article_id': 25, 'title': 'Connecting to campus Wi-Fi'}
  ],
}) {
  final answered = solutionStatus == 'answered';
  return {
    'analysis': {
      'id': id,
      'status': status,
      'mode': mode,
      'safety_risk': safetyRisk,
      'needs_manual_department': needsManualDepartment,
      'suggestion': {
        'department': department,
        'category': category,
        'type': type,
        'priority': priority,
        'summary': summary,
      },
      'solution': {
        'status': solutionStatus,
        'steps': answered ? steps : <String>[],
        'sources': answered ? sources : <Map<String, Object>>[],
      },
    }
  };
}

/// Contract example `analyze-auto-safety`.
Map<String, dynamic> analysisSafety() => analysisJson(
      id: 103,
      safetyRisk: true,
      department: maintenanceDept,
      category: const {
        'key': 'electricity',
        'name': {'ar': 'الكهرباء', 'en': 'Electricity'}
      },
      priority: 'high',
      summary: 'A possible electrical hazard was reported.',
      solutionStatus: 'safety_blocked',
    );

/// Contract example `analyze-auto-unavailable-ai-failure` (safety_risk true!).
Map<String, dynamic> analysisAiFailure() => analysisJson(
      id: 104,
      status: 'unavailable',
      safetyRisk: true,
      needsManualDepartment: true,
      department: null,
      category: null,
      type: null,
      priority: null,
      summary: null,
      solutionStatus: 'safety_blocked',
    );

/// Contract example `analyze-auto-needs-manual-department`.
Map<String, dynamic> analysisNeedsManual() => analysisJson(
      id: 105,
      needsManualDepartment: true,
      department: null,
      category: null,
      summary: 'Please choose the department that should handle this request.',
      solutionStatus: 'unavailable',
    );
