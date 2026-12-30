import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:erp_app/Features/Student/Assignment/screens/student_assignment_list_screen.dart';
import 'package:erp_app/Features/Student/Teaching%20Plan/screens/student_teaching_plan_screen.dart';
import '../../Announcement/screens/announcement_screen.dart';
import '../Bloc/student_subjects_bloc.dart';
import '../Bloc/student_subjects_event.dart';
import '../Bloc/student_subjects_state.dart';
import '../model/student_subject_model.dart';

const Color _page = Color(0xFFF6F7FB);
const Color _ink = Color(0xFF172033);
const Color _muted = Color(0xFF64748B);
const Color _border = Color(0xFFE8ECF2);
const Color _primary = Color(0xFF7656E8);

/// E-learning activities that need a subject first.
enum StudentActivity {
  assignments('Assignments'),
  teachingPlan('Teaching Plan'),
  announcements('Announcements');

  const StudentActivity(this.title);

  final String title;
}

/// Subject selection for an E-learning activity.
/// Pick a subject -> opens that activity for the subject.
class StudentWorkspaceScreen extends StatelessWidget {
  const StudentWorkspaceScreen({super.key, required this.activity});

  final StudentActivity activity;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => StudentSubjectsBloc()..add(const LoadStudentSubjects()),
      child: _WorkspaceView(activity: activity),
    );
  }
}

class _WorkspaceView extends StatelessWidget {
  const _WorkspaceView({required this.activity});

  final StudentActivity activity;

  void _reload(BuildContext context) {
    context.read<StudentSubjectsBloc>().add(const LoadStudentSubjects());
  }

  // Subject -> chosen activity screen
  Future<void> _openActivity(
    BuildContext context,
    StudentSubject subject,
  ) async {
    switch (activity) {
      case StudentActivity.assignments:
        Navigator.of(context).push(
          MaterialPageRoute(
            builder:
                (_) => StudentAssignmentListScreen(
                  subjectId: subject.id,
                  subjectName: subject.name,
                  courseName: subject.courseName,
                ),
          ),
        );
        break;

      case StudentActivity.teachingPlan:
        final preferences = await SharedPreferences.getInstance();
        if (!context.mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder:
                (_) => StudentTeachingPlanScreen(
                  subjectId: subject.id,
                  subjectName: subject.name,
                  courseId: subject.courseId,
                  courseName: subject.courseName,
                  academicSessionId: preferences.getInt('academic_session_id'),
                ),
          ),
        );
        break;

      case StudentActivity.announcements:
        final preferences = await SharedPreferences.getInstance();
        final studentId = preferences.getInt('student_id');
        if (studentId == null || !context.mounted) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder:
                (_) => StudentAnnouncementScreen(
                  studentId: studentId,
                  subjectId: subject.id,
                  courseId: subject.courseId,
                  subjectName: subject.name,
                  courseName: subject.courseName,
                  academicSessionId: preferences.getInt('academic_session_id'),
                ),
          ),
        );
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _page,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.white,
        foregroundColor: const Color(0xFF0F172A),
        title: Text(
          activity.title,
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        ),
      ),
      body: BlocBuilder<StudentSubjectsBloc, StudentSubjectsState>(
        builder: (context, state) {
          if (state is StudentSubjectsFailed) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, size: 44, color: _muted),
                    const SizedBox(height: 10),
                    Text(state.message, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: () => _reload(context),
                      style: FilledButton.styleFrom(backgroundColor: _primary),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is! StudentSubjectsLoaded) {
            return const Center(child: CircularProgressIndicator());
          }

          if (state.subjects.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.menu_book_outlined, size: 52, color: _muted),
                    SizedBox(height: 12),
                    Text(
                      'Good things are on the way!',
                      style: TextStyle(
                        color: _ink,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Your assigned subjects will be visible here as soon as the allocation is completed.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: _muted, fontSize: 13),
                    ),
                  ],
                ),
              ),
            );
          }

          return RefreshIndicator(
            onRefresh: () async => _reload(context),
            child: LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Select a subject to view ${activity.title.toLowerCase()}.',
                        style: const TextStyle(color: _muted, fontSize: 13),
                      ),
                      const SizedBox(height: 14),
                                         for (int i = 0; i < state.subjects.length; i += 2)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: _SubjectCard(
                                    subject: state.subjects[i],
                                    onTap: () => _openActivity(
                                      context,
                                      state.subjects[i],
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: i + 1 < state.subjects.length
                                      ? _SubjectCard(
                                          subject: state.subjects[i + 1],
                                          onTap: () => _openActivity(
                                            context,
                                            state.subjects[i + 1],
                                          ),
                                        )
                                      : const SizedBox(),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class _SubjectCard extends StatelessWidget {
  const _SubjectCard({required this.subject, required this.onTap});

  final StudentSubject subject;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _border),
            boxShadow: const [
              BoxShadow(
                color: Color(0x0D172033),
                blurRadius: 10,
                offset: Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 36,
                width: 36,
                decoration: BoxDecoration(
                  color: _primary.withValues(alpha: 0.11),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: const Icon(
                  Icons.menu_book_outlined,
                  color: _primary,
                  size: 20,
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: MediaQuery.textScalerOf(context).scale(13) * 1.25 * 3 + 2,
                child: Text(
                  subject.name,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: _ink,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    height: 1.25,
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subject.courseName,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: _muted, fontSize: 11.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
