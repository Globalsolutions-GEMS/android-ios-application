import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:open_filex/open_filex.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';

import 'broadcast_attachment_event.dart';
import 'broadcast_attachment_state.dart';

/// Downloads a broadcast attachment, then opens or shares it.
class StudentBroadcastAttachmentBloc
    extends Bloc<StudentBroadcastAttachmentEvent, StudentBroadcastAttachmentState> {
  StudentBroadcastAttachmentBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const StudentBroadcastAttachmentIdle()) {
    on<OpenStudentBroadcastAttachment>(
      (e, emit) => _run(e.broadcastId, e.fileName, share: false, emit: emit),
    );
    on<ShareStudentBroadcastAttachment>(
      (e, emit) => _run(e.broadcastId, e.fileName, share: true, emit: emit),
    );
  }

  final ApiClient _apiClient;

  Future<void> _run(
    int broadcastId,
    String fileName, {
    required bool share,
    required Emitter<StudentBroadcastAttachmentState> emit,
  }) async {
    emit(const StudentBroadcastAttachmentBusy());
    try {
      final file = await _download(broadcastId, fileName);
      if (share) {
        await Share.shareXFiles([XFile(file.path)]);
      } else {
        final result = await OpenFilex.open(file.path);
        if (result.type != ResultType.done) {
          emit(StudentBroadcastAttachmentFailed(result.message));
          return;
        }
      }
      emit(const StudentBroadcastAttachmentIdle());
    } catch (error) {
      emit(StudentBroadcastAttachmentFailed(
        error.toString().replaceFirst('Exception: ', ''),
      ));
    }
  }

  Future<File> _download(int broadcastId, String fileName) async {
    final safeName = fileName.split(RegExp(r'[\\/]')).last;
    final bytes = await _apiClient.downloadBytes(
      ApiEndPoints.broadcastAttachment(broadcastId),
    );
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/$safeName');
    await file.writeAsBytes(bytes, flush: true);
    return file;
  }
}