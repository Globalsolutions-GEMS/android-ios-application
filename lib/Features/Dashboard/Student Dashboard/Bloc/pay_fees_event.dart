enum PayType { outstanding, installment, otherFees, certificate }

class PayItem {
  const PayItem({required this.id, this.amount = 0});

  final int id;
  final num amount;
}

class PayRequest {
  const PayRequest({
    required this.type,
    required this.amount,
    required this.items,
    this.courseId,
  });

  final PayType type;
  final num amount;
  final List<PayItem> items;
  final int? courseId;
}

abstract class PayFeesEvent {
  const PayFeesEvent();
}

class StartPay extends PayFeesEvent {
  const StartPay(this.request);

  final PayRequest request;
}

class ConfirmPay extends PayFeesEvent {
  const ConfirmPay(this.request);

  final PayRequest request;
}