abstract class ReceiptDownloadState {
  const ReceiptDownloadState();
}

class ReceiptDownloadInitial extends ReceiptDownloadState {
  const ReceiptDownloadInitial();
}

class ReceiptDownloadLoading extends ReceiptDownloadState {
  const ReceiptDownloadLoading(this.receiptNumber);

  final String receiptNumber;
}

class ReceiptDownloadLoaded extends ReceiptDownloadState {
  const ReceiptDownloadLoaded(this.receiptNumber);

  final String receiptNumber;
}

class ReceiptDownloadFailed extends ReceiptDownloadState {
  const ReceiptDownloadFailed(this.message);

  final String message;
}