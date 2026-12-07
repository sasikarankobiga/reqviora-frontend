import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:qr/qr.dart';

import '../../../../l10n/language_settings.dart';
import '../../data/repositories/admin_mfa_repository.dart';

/// Paints validated provisioning data entirely in the Flutter canvas.
class AdminMfaQr extends StatefulWidget {
  const AdminMfaQr({super.key, required this.provision});

  final AdminMfaProvision provision;

  @override
  State<AdminMfaQr> createState() => _AdminMfaQrState();
}

class _AdminMfaQrState extends State<AdminMfaQr> {
  late QrImage _image = _encode();

  QrImage _encode() => QrImage(
    QrCode.fromData(
      data: widget.provision.uri,
      errorCorrectLevel: QrErrorCorrectLevel.M,
    ),
  );

  @override
  void didUpdateWidget(covariant AdminMfaQr oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.provision != widget.provision) _image = _encode();
  }

  @override
  Widget build(BuildContext context) => Semantics(
    image: true,
    label: uiText(
      context,
      'Private authenticator QR code. A manual setup key follows.',
      'தனிப்பட்ட அங்கீகார QR குறியீடு. அடுத்து அமைப்புச் சாவி உள்ளது.',
    ),
    child: CustomPaint(
      key: const ValueKey('admin-enrollment-qr'),
      size: const Size.square(240),
      painter: _AdminMfaQrPainter(_image),
    ),
  );
}

class _AdminMfaQrPainter extends CustomPainter {
  const _AdminMfaQrPainter(this.image);

  final QrImage image;

  @override
  void paint(Canvas canvas, Size size) {
    final extent = math.min(size.width, size.height);
    final module = extent / (image.moduleCount + 8);
    final left = (size.width - extent) / 2 + 4 * module;
    final top = (size.height - extent) / 2 + 4 * module;
    canvas.drawRect(Offset.zero & size, Paint()..color = Colors.white);
    final dark = Paint()..isAntiAlias = false;
    for (var row = 0; row < image.moduleCount; row++) {
      for (var column = 0; column < image.moduleCount; column++) {
        if (image.isDark(row, column)) {
          canvas.drawRect(
            Rect.fromLTRB(
              left + column * module,
              top + row * module,
              left + (column + 1) * module,
              top + (row + 1) * module,
            ),
            dark,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _AdminMfaQrPainter oldDelegate) =>
      oldDelegate.image != image;
}
