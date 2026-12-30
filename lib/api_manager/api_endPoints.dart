class ApiEndPoints {
  ApiEndPoints._();

  static const String login = '/auth/login';
  static const String logout = '/auth/logout';
  static const String requestReset = '/auth/request-reset';
  static const String verifyOtp = '/auth/verify-otp';
  static const String fetchUserContact = '/auth/fetch-user-contact';
  static const String confirmReset = '/auth/confirm-reset';
  static const String getProfile = '/adminuser/get-profile';

  // Faculty dashboard : Attendance Marking
  static const String academicSession = '/academicsession';
  static const String allotmentsAll = '/allotments/all';
  static const String attendanceSessionConfigAll =
      '/api/attendance-session-config/all';
  static const String preferenceSelectionsAll = '/prefrenceselectionfinalall';
  static const String timeTable = '/time-table';
  static const String attendanceAll = '/get-all-attendance';
  static const String attendanceSessions = '/attendance-sessions';
  static const String daySequence = '/day-sequence';
  static const String timeTableByTeacherAndDay =
      '/time-table/by-teacher-and-day';
  static const String attendanceStatusAll = '/attendance-status/all';
  static const String filterStudents = '/subject-preference/filter-students';
  static const String topicsBySubject = '/topics/by-subject';
  static const String attendanceDetails = '/attendance-details';
  static const String markAttendance = '/mark-attendance';

  // QR attendance
  static const String qrSession = '/qr-attendance/session';
  static const String qrActiveSession = '/qr-attendance/session/active';
  static const String qrScan = '/qr-attendance/scan';
  static String qrToken(int id) => '/qr-attendance/session/$id/token';
  static String qrStatus(int id) => '/qr-attendance/session/$id/status';
  static String qrStudents(int id) => '/qr-attendance/session/$id/students';
  static String qrClose(int id) => '/qr-attendance/session/$id/close';

  // Lecture Overview
  static const String dashboardSummary = '/api/teacher/dashboard-summary';

  // Syllabus endpoints
  static const String getFacultySubjectsByUser = '/teacher/subjects/by-user';
  static const String getUnitsBySubject = '/units';
  static const String createUnit = '/unit/create';
  static const String updateUnit = '/unit/update';
  static const String getTopicsByUnit = '/topics';
  static const String createTopic = '/topic/create';
  static const String updateTopic = '/topic/update';
  static const String getAllTopics = '/get-all-topics';

  // Profile
  static const String updateUser = '/admin/update';
  static const String changeProfile = '/auth/change-profile';
  static const String deleteProfile = '/delete-profile';
  static const String changePassword = '/auth/change-password';

  // Quick Links
  static const String quickLinks = '/quick-links';
  static String quickLinksByUser(int userId) => '/user/$userId';
  static String deleteQuickLink(int id) => '/$id';

  // Assessment & Marks Entry
  static const String allTests = '/api/test/all/testmaster';
  static String testDistributions(int allotmentId) =>
      '/api/test/all-distributions/$allotmentId';
  static const String allAssignments = '/api/elearning-assignments/all';
  static String assignmentSubmissions(int assignmentId) =>
      '/api/elearning-assignments/$assignmentId/submissions';

  // Assignment module (faculty)
  static const String studentAdmissionsFilter = '/studentadmissions/filter';
  static const String createAssignment = '/api/elearning-assignments/subject';
  static const String downloadAssignment =
      '/api/elearning-assignments/download';
  static String assignmentsBySubject(int subjectId) =>
      '/api/elearning-assignments/$subjectId';
  static String updateAssignment(int subjectId, int assignmentId) =>
      '/api/elearning-assignments/$subjectId/$assignmentId';
  static String assignmentPublishStatus(int id) =>
      '/api/elearning-assignments/publish-status/$id';
  static String publishAssignment(int id) =>
      '/api/elearning-assignments/$id/publish';
  static String assessmentSubmissions(int assignmentId) =>
      '/api/assessment/submissions/$assignmentId';
  static String approveSubmissions(int assignmentId) =>
      '/api/assessment/approve/$assignmentId';

  // Assignment submission (student)
  static const String createSubmission = '/api/assessment/submission';
  static String submissionAttachments(int id) =>
      '/api/assessment/submission/$id/attachments';

  // Teaching Plan
  static const String teachingPlan = '/api/teaching-plan';
  static const String teachingPlanConflicts = '/api/teaching-plan/conflicts';
  static String teachingPlanByAllotment(int allotmentId) =>
      '/api/teaching-plan/allotment/$allotmentId';
  static String teachingPlanById(int planId) => '/api/teaching-plan/$planId';
  static const String teachingPlanBulkUpload = '/api/teaching-plan/bulk-upload';
  // Student teaching plan (read-only)
  static String studentTeachingPlan(int subjectId, String start, String end) =>
      '/api/teaching-plan/student/$subjectId?start=$start&end=$end';

  // Announcements
  static const String announcements = '/api/announcements';
  static String announcementsForStudent(int studentId) =>
      '/api/announcements/student?studentId=$studentId';
  static String announcementById(int id) => '/api/announcements/$id';
  static String announcementDownload(String fileName) =>
      '/api/announcements/download/$fileName';

  // Student attendance
  static String studentAttendance(int studentId) =>
      '/attendance/student/$studentId';

  // Role & Module Permissions
  static String roleMenus(int roleId) => '/menus/$roleId';
  static String instituteModules(int instituteId) =>
      '/api/institute-module/$instituteId';

  static String studentFinalPreferences(int studentId, int courseId) =>
      '/student/dashboard/final-preferences?studentId=$studentId&courseId=$courseId';

  // Student dashboard
  static String studentDashboardUser(int userId) =>
      '/student-dashboard/user/$userId';
  static const String studentDashboardPhoto = '/student-dashboard/photo';
  static String studentDashboardOutstanding(int studentId, [int? courseId]) =>
      '/student/dashboard/outstanding?studentId=$studentId&courseId=${courseId ?? ''}';
  static String studentDashboardFeeReceipts(int studentId, int courseId) =>
      '/student/dashboard/fee-receipts?studentId=$studentId&courseId=$courseId';
  static String studentDashboardOtherFees(int studentId, int courseId) =>
  static String studentDashboardOtherFees(int studentId, int courseId) =>
      '/student-dashboard/other-fees?studentId=$studentId&courseId=$courseId';
  static String studentDashboardCertificates(int studentId, int courseId) =>
      '/student-dashboard/certificates?studentId=$studentId&courseId=$courseId';
  static const String studentProjectConfiguration =
      '/student-dashboard/project-configuration';
  static String studentAdmissionData(int studentId, int courseId) =>
      '/student-dashboard/admission-data?studentId=$studentId&courseId=$courseId';
  static String payOutstandingOnline(int studentId, int courseId) =>
      '/pay-outstanding-online?studentId=$studentId&courseId=$courseId';
  static String payInstallmentOnline(int studentId, int courseId) =>
      '/pay-installment-online?studentId=$studentId&courseId=$courseId';
  static const String collectOtherFeesOnline = '/collect-other-fees-online';
  static const String certificateFeesPayOnline = '/certificate-fees-pay-online';

  // Discussion forum
  static const String discussionTopics = '/discussion/topics';
  static String discussionPosts(int topicId) =>
      '/discussion/topics/$topicId/posts';
  static String closeDiscussion(int topicId) =>
      '/discussion/topics/$topicId/close';
  static String discussionPost(int postId) => '/discussion/posts/$postId';
  static const String discussionDownload = '/discussion/download';

  static const String projectConfiguration = '/project-configuration';

  // Broadcast
  static const String broadcasts = '/api/broadcasts';
  static const String facultyBroadcastCourses =
      '/api/broadcasts/faculty/courses';
  static const String facultyBroadcasts = '/api/broadcasts/faculty';
  static const String studentBroadcasts = '/api/broadcasts/student';
  static String broadcastById(int id) => '/api/broadcasts/$id';
  static String broadcastAttachment(int id) => '/api/broadcasts/$id/attachment';
  static String broadcastAttachment(int id) => '/api/broadcasts/$id/attachment';
}
