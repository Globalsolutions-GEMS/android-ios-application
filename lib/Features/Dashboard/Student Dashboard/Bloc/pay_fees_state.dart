import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/pay_fees_event.dart';

abstract class PayFeesState {
  const PayFeesState();
}

class PayFeesInitial extends PayFeesState {
  const PayFeesInitial();
}

class PayFeesLoading extends PayFeesState {
  const PayFeesLoading();
}

class PayFeesRestricted extends PayFeesState {
  const PayFeesRestricted(this.message);

  final String message;
}

class PayFeesReady extends PayFeesState {
  const PayFeesReady(this.request);

  final PayRequest request;
}

class PayFeesLoaded extends PayFeesState {
  const PayFeesLoaded(this.amount);

  final num amount;
}

class PayFeesFailed extends PayFeesState {
  const PayFeesFailed(this.message);

  final String message;
}