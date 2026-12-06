import '../../../core/network/api_client.dart';
import '../../projects/data/project_members_repository.dart';
import '../domain/billing_models.dart';
import '../domain/simulated_payment.dart';

class BillingRepository {
  const BillingRepository(this.api);

  final ApiClient api;

  Map<String, dynamic> _object(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid billing response');
    }
    return Map<String, dynamic>.from(value);
  }

  String _project(String projectId) {
    if (!isProjectMemberGuid(projectId)) {
      throw ArgumentError('Invalid project ID');
    }
    return '/api/projects/$projectId/billing';
  }

  Future<ProjectPricing> pricing(String projectId) async {
    _project(projectId);
    return ProjectPricing.fromJson(
      _object(await api.get('/api/billing/pricing?projectId=$projectId')),
    );
  }

  Future<SimulatedPayment> simulate(
    String projectId,
    String attemptId,
    String testCard,
  ) async {
    if (!isProjectMemberGuid(attemptId) ||
        !const {'approved', 'declined', 'cancelled'}.contains(testCard)) {
      throw ArgumentError('Invalid simulation attempt or test card');
    }
    final result = SimulatedPayment.fromJson(
      _object(
        await api.post('${_project(projectId)}/simulated-checkout', {
          'attemptId': attemptId,
          'testCard': testCard,
        }),
      ),
    );
    final expectedStatus = switch (testCard) {
      'approved' => PaymentStatus.succeeded,
      'declined' => PaymentStatus.failed,
      _ => PaymentStatus.cancelled,
    };
    if (result.projectId != projectId.toLowerCase() ||
        result.status != expectedStatus) {
      throw const FormatException('Unexpected simulated payment result');
    }
    return result;
  }

  Future<List<SimulatedPayment>> simulatedHistory(String projectId) async {
    final raw = _object(
      await api.get('${_project(projectId)}/payments?pageSize=100'),
    );
    if (raw['items'] case final List items) {
      return [
            for (final entry in items)
              if (entry is Map && entry['simulated'] == true)
                SimulatedPayment.fromJson(_object(entry)),
          ]
          .where((payment) => payment.projectId == projectId.toLowerCase())
          .toList();
    }
    throw const FormatException('Invalid simulated payment history');
  }

  Future<String> simulatedReceipt(SimulatedPayment payment) async {
    final raw = _object(
      await api.get(
        '${_project(payment.projectId)}/payments/${payment.id}/receipt',
      ),
    );
    if (raw['documentType'] != 'simulated-payment-confirmation' ||
        raw['paymentId'] != payment.id ||
        raw['projectId'] != payment.projectId ||
        raw['receiptReference'] != payment.reference ||
        raw['officialTaxInvoice'] != false) {
      throw const FormatException('Unexpected simulated receipt');
    }
    return payment.reference;
  }

  Future<BillingCheckout> checkout({
    required String projectId,
    required CheckoutContact contact,
  }) async {
    final values = contact.toJson();
    final limits = {
      'firstName': 100,
      'lastName': 100,
      'email': 320,
      'phone': 40,
      'address': 300,
      'city': 100,
      'country': 100,
    };
    for (final entry in limits.entries) {
      final value = values[entry.key] as String;
      if (value.isEmpty ||
          value.length > entry.value ||
          value.runes.any((code) => code < 32)) {
        throw ArgumentError('Invalid checkout contact');
      }
    }
    if (!RegExp(
      r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
    ).hasMatch(values['email'] as String)) {
      throw ArgumentError('Invalid checkout email');
    }
    final result = BillingCheckout.fromJson(
      _object(await api.post('${_project(projectId)}/checkout', values)),
    );
    return result;
  }

  Future<PaymentDetails> status(String projectId) async {
    final result = PaymentDetails.fromJson(
      _object(await api.get('${_project(projectId)}/status')),
    );
    if (result.projectId.toLowerCase() != projectId.toLowerCase()) {
      throw const FormatException('Payment belongs to another project');
    }
    return result;
  }

  Future<PaymentDetails> payment(String paymentId) async {
    if (!isProjectMemberGuid(paymentId)) {
      throw ArgumentError('Invalid payment ID');
    }
    final result = PaymentDetails.fromJson(
      _object(await api.get('/api/billing/payments/$paymentId')),
    );
    if (result.id.toLowerCase() != paymentId.toLowerCase()) {
      throw const FormatException('Unexpected payment response');
    }
    return result;
  }

  Future<PaymentHistoryPage> history(
    String projectId, {
    int page = 1,
    int pageSize = 50,
  }) async {
    if (page < 1 || pageSize < 1 || pageSize > 100) {
      throw ArgumentError('Invalid payment history page');
    }
    final raw = _object(
      await api.get(
        '${_project(projectId)}/history?page=$page&pageSize=$pageSize',
      ),
    );
    final rawItems = raw['items'];
    if (raw['page'] != page ||
        raw['pageSize'] != pageSize ||
        raw['total'] is! int ||
        (raw['total'] as int) < 0 ||
        rawItems is! List) {
      throw const FormatException('Invalid payment history');
    }
    final items = rawItems
        .map((item) {
          final payment = PaymentDetails.fromJson(_object(item));
          if (payment.projectId.toLowerCase() != projectId.toLowerCase()) {
            throw const FormatException('Cross-project payment response');
          }
          return payment;
        })
        .toList(growable: false);
    if (items.length > raw['total'] ||
        items.map((item) => item.id.toLowerCase()).toSet().length !=
            items.length) {
      throw const FormatException('Invalid payment collection');
    }
    return PaymentHistoryPage(
      items: List.unmodifiable(items),
      page: page,
      pageSize: pageSize,
      total: raw['total'] as int,
    );
  }

  Future<RefundStatus> requestRefund({
    required String projectId,
    required String paymentId,
    required String reason,
  }) async {
    if (!isProjectMemberGuid(paymentId) ||
        !const {
          'duplicate_payment',
          'service_issue',
          'other',
        }.contains(reason)) {
      throw ArgumentError('Invalid refund request');
    }
    final result = RefundStatus.fromJson(
      _object(
        await api.post(
          '${_project(projectId)}/payments/$paymentId/refund-request',
          {'reason': reason},
        ),
      ),
    );
    if (result.paymentId.toLowerCase() != paymentId.toLowerCase()) {
      throw const FormatException('Unexpected refund payment response');
    }
    return result;
  }

  Future<RefundStatus> refundStatus({
    required String projectId,
    required String paymentId,
  }) async {
    if (!isProjectMemberGuid(paymentId)) {
      throw ArgumentError('Invalid payment ID');
    }
    final result = RefundStatus.fromJson(
      _object(
        await api.get(
          '${_project(projectId)}/payments/$paymentId/refund-request',
        ),
      ),
    );
    if (result.paymentId.toLowerCase() != paymentId.toLowerCase()) {
      throw const FormatException('Unexpected refund payment response');
    }
    return result;
  }
}
