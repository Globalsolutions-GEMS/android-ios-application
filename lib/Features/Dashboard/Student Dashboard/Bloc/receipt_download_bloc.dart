import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/receipt_download_state.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/services/receipt_pdf_service.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class ReceiptDownloadBloc
    extends Bloc<ReceiptDownloadEvent, ReceiptDownloadState> {
  ReceiptDownloadBloc() : super(const ReceiptDownloadInitial()) {
    on<DownloadReceipt>(_onDownload);
  }

  Future<void> _onDownload(
    DownloadReceipt event,
    Emitter<ReceiptDownloadState> emit,
  ) async {
    emit(ReceiptDownloadLoading(event.item.number));
    try {
      await ReceiptPdfService.generateAndOpen(event.item);
      emit(ReceiptDownloadLoaded(event.item.number));
    } catch (error) {
      emit(
        ReceiptDownloadFailed(
          error.toString().replaceFirst('Exception: ', ''),
        ),
      );
    }
  }
}