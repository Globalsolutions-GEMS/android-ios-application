import 'package:erp_app/Features/Dashboard/Student%20Dashboard/model/student_dashboard_model.dart';

abstract class ReceiptDownloadEvent {
  const ReceiptDownloadEvent();
}

class DownloadReceipt extends ReceiptDownloadEvent {
  const DownloadReceipt(this.item);

  final FeeReceiptItem item;
}