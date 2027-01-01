import 'dart:convert';

import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/pay_fees_event.dart';
import 'package:erp_app/Features/Dashboard/Student%20Dashboard/Bloc/pay_fees_state.dart';
import 'package:erp_app/api_manager/api_checker.dart';
import 'package:erp_app/api_manager/api_client.dart';
import 'package:erp_app/api_manager/api_endPoints.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class PayFeesBloc extends Bloc<PayFeesEvent, PayFeesState> {
  PayFeesBloc({ApiClient? apiClient})
      : _apiClient = apiClient ?? ApiClient(),
        super(const PayFeesInitial()) {
    on<StartPay>(_onStart);
    on<ConfirmPay>(_onConfirm);
  }

  final ApiClient _apiClient;

  static const String _restrictionMessage =
      'Application is not Submitted yet. Please complete and confirm your application first before proceeding with fee payment.';
  static const String _failMessage = 'Payment failed. Please try again.';

  dynamic _decode(dynamic body) {
    if (body is String) {
      try {
        return jsonDecode(body);
      } catch (_) {}
    }
    return body;
  }

  Future<void> _onStart(StartPay event, Emitter<PayFeesState> emit) async {
    emit(const PayFeesLoading());
    final preferences = await SharedPreferences.getInstance();
    final studentId = preferences.getInt('student_id');
    final courseId = preferences.getInt('course_id');
       if (studentId == null || courseId == null) {
      emit(const PayFeesFailed('Please login again.'));
      return;
    }
    final restricted = await _isRestricted(studentId, courseId);
    if (restricted) {
      emit(const PayFeesRestricted(_restrictionMessage));
      return;
    }
    emit(PayFeesReady(event.request));
  }

  Future<bool> _isRestricted(int studentId, int courseId) async {
    try {
      final configResponse = await _apiClient
          .getData(ApiEndPoints.studentProjectConfiguration);
      if (ApiChecker.checkApi(configResponse) != null) return false;
      final configBody = _decode(configResponse.body);
      final config = configBody is List
          ? (configBody.isEmpty ? null : configBody.first)
          : configBody;
      if (config is! Map || config['inhouseApplicationCompulsory'] != true) {
        return false;
      }

      final response = await _apiClient
          .getData(ApiEndPoints.studentAdmissionData(studentId, courseId));
      if (ApiChecker.checkApi(response) != null) return false;
      final data = _decode(response.body);
      if (data is! Map) return false;

      final rawId = data['admissionStatus'] is Map
          ? data['admissionStatus']['id']
          : null;
      final statusId = rawId is num ? rawId.toInt() : null;
      final hasApplication =
          data['application'] is Map && data['application']['exists'] == true;

      if ((statusId == 4 || statusId == 1) && !hasApplication) return true;
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _onConfirm(ConfirmPay event, Emitter<PayFeesState> emit) async {
    emit(const PayFeesLoading());
    try {
      final preferences = await SharedPreferences.getInstance();
      final studentId = preferences.getInt('student_id');
      final prefCourseId = preferences.getInt('course_id');
      final request = event.request;
      final courseId = request.courseId ?? prefCourseId;
      if (studentId == null || courseId == null) {
        emit(const PayFeesFailed('Please login again.'));
        return;
      }

      final ids = request.items.map((e) => e.id).toList();
      final response = switch (request.type) {
        PayType.outstanding => await _apiClient.postAuthData(
            ApiEndPoints.payOutstandingOnline(studentId, courseId),
            body: const {},
          ),
        PayType.installment => await _apiClient.postAuthList(
            ApiEndPoints.payInstallmentOnline(studentId, courseId),
            ids,
          ),
        PayType.otherFees => await _apiClient.patchData(
            ApiEndPoints.collectOtherFeesOnline,
            body: {
              'studentId': studentId,
              'courseId': courseId,
              'demandId': ids,
            },
          ),
        PayType.certificate => await _apiClient.patchData(
            ApiEndPoints.certificateFeesPayOnline,
            body: {
              'payments': request.items
                  .map((e) => {'demandId': e.id, 'paidAmount': e.amount})
                  .toList(),
            },
          ),
      };

      final error = ApiChecker.checkApi(response);
      if (error != null) {
        emit(PayFeesFailed(error.isEmpty ? _failMessage : error));
        return;
      }
      emit(PayFeesLoaded(request.amount));
    } catch (error) {
      emit(const PayFeesFailed(_failMessage));
    }
  }
}