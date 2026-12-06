import '../../projects/data/project_members_repository.dart';
import 'billing_models.dart';

class SimulatedPayment {
  SimulatedPayment.fromJson(Map<String, dynamic> json)
    : id = (json['paymentId'] as String).toLowerCase(),
      projectId = (json['projectId'] as String).toLowerCase(),
      reference = json['orderReference'] as String,
      amount = (json['amount'] as num).toDouble(),
      status = PaymentStatus.parse(json['status']) {
    if (json['simulated'] != true ||
        json['currency'] != 'USD' ||
        !isProjectMemberGuid(id) ||
        !isProjectMemberGuid(projectId) ||
        !RegExp(r'^[0-9a-f]{32}$').hasMatch(reference) ||
        !const {
          PaymentStatus.succeeded,
          PaymentStatus.failed,
          PaymentStatus.cancelled,
        }.contains(status) ||
        !amount.isFinite ||
        amount <= 0) {
      throw const FormatException('Invalid simulated payment');
    }
  }

  final String id;
  final String projectId;
  final String reference;
  final double amount;
  final PaymentStatus status;
}
