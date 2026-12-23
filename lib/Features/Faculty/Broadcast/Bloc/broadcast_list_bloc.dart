import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import '../model/broadcast_model.dart';
import 'broadcast_list_event.dart';
import 'broadcast_list_state.dart';

/// Faculty: own broadcasts (GET /api/broadcasts/faculty) and delete.
class BroadcastListBloc extends Bloc<BroadcastListEvent, BroadcastListState> {
  BroadcastListBloc({ApiClient? apiClient})
    : _apiClient = apiClient ?? ApiClient(),
      super(const BroadcastListInitial()) {
    on<LoadBroadcasts>(_onLoad);
    on<DeleteBroadcast>(_onDelete);
  }

  final ApiClient _apiClient;

  Future<void> _onLoad(
    LoadBroadcasts event,
    Emitter<BroadcastListState> emit,
  ) async {
    emit(const BroadcastListLoading());
    try {
      final response = await _apiClient.getData(ApiEndPoints.facultyBroadcasts);
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(BroadcastListFailed(error));
        return;
      }

      final body = response.body;
      final items =
          (body is List ? body : const [])
              .whereType<Map>()
              .map((e) => BroadcastItem.fromJson(Map<String, dynamic>.from(e)))
              .toList();
      emit(BroadcastListLoaded(items));
    } catch (error) {
      emit(BroadcastListFailed('Unable to load broadcasts: $error'));
    }
  }

  Future<void> _onDelete(
    DeleteBroadcast event,
    Emitter<BroadcastListState> emit,
  ) async {
    final current = state;
    if (current is! BroadcastListLoaded) return;

    try {
      final response = await _apiClient.deleteData(
        ApiEndPoints.broadcastById(event.id),
      );
      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(BroadcastListLoaded(current.items, error: error));
        return;
      }
      emit(
        BroadcastListLoaded(
          current.items.where((b) => b.id != event.id).toList(),
          info: 'Broadcast deleted Successfully!',
        ),
      );
    } catch (error) {
      emit(
        BroadcastListLoaded(
          current.items,
          error: 'Unable to delete broadcast: $error',
        ),
      );
    }
  }
}
