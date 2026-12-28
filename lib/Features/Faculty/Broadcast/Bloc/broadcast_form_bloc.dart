import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../model/broadcast_model.dart';
import 'broadcast_form_event.dart';
import 'broadcast_form_state.dart';

/// Loads the faculty's allotted courses and creates a broadcast.
class BroadcastFormBloc extends Bloc<BroadcastFormEvent, BroadcastFormState> {
  BroadcastFormBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const BroadcastFormLoading()) {
    on<LoadBroadcastCourses>(_onLoadCourses);
    on<SubmitBroadcast>(_onSubmit);
  }

  final ApiClient _apiClient;

  Future<void> _onLoadCourses(
    LoadBroadcastCourses event,
    Emitter<BroadcastFormState> emit,
  ) async {
    emit(const BroadcastFormLoading());
    try {
      final response =
          await _apiClient.getData(ApiEndPoints.facultyBroadcastCourses);
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(BroadcastFormLoadFailed(error));
        return;
      }

      final body = response.body;
      final courses = (body is List ? body : const [])
          .whereType<Map>()
          .map((e) => BroadcastCourse.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      emit(BroadcastFormReady(courses));
    } catch (error) {
      emit(BroadcastFormLoadFailed('Unable to load courses: $error'));
    }
  }

  Future<void> _onSubmit(
    SubmitBroadcast event,
    Emitter<BroadcastFormState> emit,
  ) async {
    final current = state;
    if (current is! BroadcastFormReady || current.submitting) return;

    emit(BroadcastFormReady(current.courses, submitting: true));
    try {
      // Backend expects multipart: JSON part "request" + optional "attachment"
      final response = await _apiClient.sendMultipart(
        'POST',
        ApiEndPoints.broadcasts,
        jsonField: 'request',
        jsonAsBlob: true,
        json: {
          'title': event.title.trim(),
          'message': event.message.trim(),
          'courseId': event.course.courseId,
          'academicSessionId': event.course.academicSessionId,
          'validTill': toBroadcastApiDateTime(event.validTill),
        },
        file: event.attachment,
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(BroadcastFormReady(current.courses, error: error));
        return;
      }
      emit(const BroadcastFormSaved());
    } catch (error) {
      emit(BroadcastFormReady(
        current.courses,
        error: 'Unable to create broadcast: $error',
      ));
    }
  }
}