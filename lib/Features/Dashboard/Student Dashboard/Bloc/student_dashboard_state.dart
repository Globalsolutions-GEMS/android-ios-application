import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';

abstract class StudentDashboardState {
  const StudentDashboardState();
}

class StudentDashboardInitial extends StudentDashboardState {
  const StudentDashboardInitial();
}

class StudentDashboardLoading extends StudentDashboardState {
  const StudentDashboardLoading();
}

// A section is null when its own API failed
class StudentDashboardLoaded extends StudentDashboardState {
  const StudentDashboardLoaded({
    this.profile,
    this.pendingFees,
    this.announcements,
    this.standardFees,
    this.otherFees,
  });

  final StudentProfile? profile;
  final PendingFees? pendingFees;
  final AnnouncementSummary? announcements;
  final StandardFees? standardFees;
  final OtherFees? otherFees;
}

class StudentDashboardFailed extends StudentDashboardState {
  const StudentDashboardFailed(this.message);
  final String message;
}