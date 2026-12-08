import '../../../core/network/api_client.dart';
import '../domain/privacy_models.dart';

class PrivacyRepository {
  PrivacyRepository(this._api);
  final ApiClient _api;
  bool _exporting = false;
  bool _deleting = false;

  Future<List<PrivacyReceipt>> list({int offset = 0, int limit = 50}) async {
    if (offset < 0 || limit < 1 || limit > 100) {
      throw ArgumentError('Invalid page');
    }
    final data = await _api.get(
      '/api/privacy/requests?offset=$offset&limit=$limit',
    );
    return _receipts(data);
  }

  Future<PrivacyReceipt> get(String id) async =>
      _receipt(await _api.get('/api/privacy/requests/${_guid(id)}'));

  Future<DeletionReadiness> deletionReadiness() async {
    final value = await _api.get('/api/privacy/deletion-readiness');
    if (value is! Map) {
      throw const FormatException('Invalid deletion readiness.');
    }
    return DeletionReadiness.fromJson(Map<String, dynamic>.from(value));
  }

  Future<OwnershipTransferReceipt> proposeOwnershipTransfer({
    required PrivacyReceipt deletion,
    required String projectId,
    required String recipientId,
  }) async => _transfer(
    await _api.post(
      '/api/privacy/deletions/${_guid(deletion.id)}/ownership-transfers',
      {
        'projectId': _guid(projectId),
        'recipientId': _guid(recipientId),
        'expectedRevision': _guid(deletion.revision),
      },
    ),
  );

  Future<List<OwnershipTransferReceipt>> incomingOwnershipTransfers() async {
    final value = await _api.get('/api/privacy/ownership-transfers/incoming');
    if (value is! List) {
      throw const FormatException('Invalid ownership transfers.');
    }
    return value.map(_transfer).toList(growable: false);
  }

  Future<OwnershipTransferReceipt> acceptOwnershipTransfer(
    OwnershipTransferReceipt transfer,
  ) async => _transfer(
    await _api.post(
      '/api/privacy/ownership-transfers/${_guid(transfer.id)}/accept',
      {'expectedRevision': _guid(transfer.revision)},
    ),
  );

  Future<PrivacyReceipt> requestExport(String password) async {
    if (_exporting) {
      throw StateError('An export request is already in progress.');
    }
    _password(password);
    _exporting = true;
    try {
      return _receipt(
        await _api.post('/api/privacy/exports', {'currentPassword': password}),
      );
    } finally {
      _exporting = false;
    }
  }

  Future<List<int>> download(String id) =>
      _api.getBytes('/api/privacy/exports/${_guid(id)}/download');

  Future<PrivacyReceipt> requestDeletion(
    String password,
    String confirmation,
  ) async {
    if (_deleting) {
      throw StateError('A deletion request is already in progress.');
    }
    _password(password);
    if (confirmation != 'DELETE MY ACCOUNT') {
      throw ArgumentError('Confirmation does not match.');
    }
    _deleting = true;
    try {
      return _receipt(
        await _api.post('/api/privacy/deletions', {
          'currentPassword': password,
          'confirmation': confirmation,
        }),
      );
    } finally {
      _deleting = false;
    }
  }

  Future<PrivacyReceipt> cancel(PrivacyReceipt receipt) async => _receipt(
    await _api.post('/api/privacy/deletions/${_guid(receipt.id)}/cancel', {
      'expectedRevision': _guid(receipt.revision),
    }),
  );

  static List<PrivacyReceipt> _receipts(Object? value) {
    if (value is! List) {
      throw const FormatException('Invalid privacy response.');
    }
    return value.map((item) => _receipt(item)).toList(growable: false);
  }

  static PrivacyReceipt _receipt(Object? value) {
    if (value is! Map) throw const FormatException('Invalid privacy receipt.');
    return PrivacyReceipt.fromJson(Map<String, dynamic>.from(value));
  }

  static OwnershipTransferReceipt _transfer(Object? value) {
    if (value is! Map) {
      throw const FormatException('Invalid ownership transfer.');
    }
    return OwnershipTransferReceipt.fromJson(Map<String, dynamic>.from(value));
  }

  static String _guid(String value) {
    if (!RegExp(
      r'^[a-fA-F0-9]{8}(?:-[a-fA-F0-9]{4}){3}-[a-fA-F0-9]{12}$',
    ).hasMatch(value)) {
      throw ArgumentError('Invalid identifier.');
    }
    return value;
  }

  static void _password(String value) {
    if (value.isEmpty || value.length > 1024) {
      throw ArgumentError('Current password is required.');
    }
  }
}
