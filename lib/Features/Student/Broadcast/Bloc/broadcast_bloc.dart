import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../model/broadcast_model.dart';
import 'broadcast_event.dart';
import 'broadcast_state.dart';

/// Student: valid broadcasts for own programme, course and session.
/// The backend finds the student from the token, so no ids are sent.
class StudentBroadcastBloc
    extends Bloc<StudentBroadcastEvent, StudentBroadcastState> {
  StudentBroadcastBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const StudentBroadcastInitial()) {
    on<LoadStudentBroadcasts>(_onLoad);
  }

  final ApiClient _apiClient;

  Future<void> _onLoad(
    LoadStudentBroadcasts event,
    Emitter<StudentBroadcastState> emit,
  ) async {
    emit(const StudentBroadcastLoading());
    try {
      final response = await _apiClient.getData(ApiEndPoints.studentBroadcasts);
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(StudentBroadcastFailed(error));
        return;
      }

      final body = response.body;
      final items = (body is List ? body : const [])
          .whereType<Map>()
          .map((e) =>
              StudentBroadcastItem.fromJson(Map<String, dynamic>.from(e)))
          .toList();
      emit(StudentBroadcastLoaded(items));
    } catch (error) {
      emit(StudentBroadcastFailed('Unable to load broadcasts: $error'));
    }
  }
}