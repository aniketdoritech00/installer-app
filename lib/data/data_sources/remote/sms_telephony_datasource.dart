import 'package:di_cqur/core/errors/exceptions.dart';
import 'package:di_cqur/core/services/sim_sms_service.dart';

abstract class SmsTelephonyDataSource {
  Future<bool> sendSms({
    required String phoneNumber,
    required String message,
    int? subId,
  });
}

class SmsTelephonyDataSourceImpl implements SmsTelephonyDataSource {
  @override
  Future<bool> sendSms({
    required String phoneNumber,
    required String message,
    int? subId,
  }) async {
    try {
      return await SimSmsService.sendSms(
        phoneNumber: phoneNumber,
        message: message,
        subId: subId,
      );
    } catch (e) {
      throw SmsException('Failed to dispatch SMS: $e');
    }
  }
}
