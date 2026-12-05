import 'dart:math' as math;
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import '../../../l10n/language_settings.dart';

part 'studio_preview_phone.dart';
part 'studio_preview_frame.dart';
part 'studio_preview_helpers.dart';
part 'studio_preview_basic_components.dart';
part 'studio_preview_input_components.dart';
part 'studio_preview_extra_components.dart';
part 'studio_ui_controls.dart';
part 'studio_ui_color_editor.dart';

const violet = Color(0xFF7134DE);
const ink = Color(0xFF17182E);
const muted = Color(0xFF74768C);
const border = Color(0xFFE5E3F1);
const canvas = Color(0xFFF9F8FF);

Widget studioCard({
  required Widget child,
  EdgeInsetsGeometry? padding,
  Color? color,
  double radius = 14,
}) => Container(
  padding: padding ?? const EdgeInsets.all(20),
  decoration: BoxDecoration(
    color: color ?? Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(color: border),
  ),
  child: child,
);

Widget heading(String title, {String? subtitle, Widget? trailing}) =>
    LayoutBuilder(
      builder: (context, constraints) {
        final description = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 20,
                color: ink,
              ),
            ),
            if (subtitle != null) ...[
              const SizedBox(height: 5),
              Text(
                subtitle,
                style: const TextStyle(color: muted, fontSize: 13),
              ),
            ],
          ],
        );

        if (trailing == null) return description;

        if (constraints.maxWidth < 440) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [description, const SizedBox(height: 8), trailing],
          );
        }

        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: description),
            const SizedBox(width: 8),
            trailing,
          ],
        );
      },
    );

Widget studioTag(String label, {Color? tint, IconData? icon}) => Container(
  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
  decoration: BoxDecoration(
    color: (tint ?? violet).withValues(alpha: .09),
    borderRadius: BorderRadius.circular(8),
  ),
  child: Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (icon != null) ...[
        Icon(icon, color: tint ?? violet, size: 14),
        const SizedBox(width: 5),
      ],
      Flexible(
        child: Text(
          label,
          softWrap: true,
          style: TextStyle(
            fontSize: 11,
            color: tint ?? violet,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  ),
);

Widget sectionSpace() => const SizedBox(height: 20);

Future<String?> editText(
  BuildContext context, {
  required String title,
  String initial = '',
  String hint = '',
  int lines = 1,
}) async {
  String value = initial;

  return showDialog<String>(
    context: context,
    builder:
        (ctx) => AlertDialog(
          title: Text(title),
          content: SizedBox(
            width: 430,
            child: TextFormField(
              initialValue: initial,
              autofocus: true,
              maxLines: lines,
              onChanged: (text) => value = text,
              decoration: InputDecoration(hintText: hint),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text(uiText(ctx, 'Cancel', 'ரத்து செய்')),
            ),
            FilledButton(
              onPressed: () {
                final trimmed = value.trim();
                if (trimmed.isNotEmpty) {
                  Navigator.pop(ctx, trimmed);
                }
              },
              child: Text(uiText(ctx, 'Save', 'சேமி')),
            ),
          ],
        ),
  );
}

Future<bool> confirmAction(
  BuildContext context,
  String title,
  String message,
) async =>
    await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(title),
            content: Text(message),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(uiText(ctx, 'Cancel', 'ரத்து செய்')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(uiText(ctx, 'Confirm', 'உறுதிப்படுத்து')),
              ),
            ],
          ),
    ) ??
    false;

Widget logoPreview(StudioDraft d, {double size = 44}) {
  final value = d.logoData;
  if (value != null &&
      value.startsWith('data:image/') &&
      value.contains('base64,')) {
    try {
      final image = base64Decode(value.split('base64,').last);
      return ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: Image.memory(
          Uint8List.fromList(image),
          width: size,
          height: size,
          fit: BoxFit.contain,
          errorBuilder:
              (_, error, stackTrace) => Icon(
                Icons.broken_image_outlined,
                color: Color(d.primaryColor),
                size: size * .55,
              ),
        ),
      );
    } catch (_) {
      /* invalid bytes */
    }
  }
  final icon = switch (d.logoPreset) {
    'Spark' => Icons.auto_awesome,
    'Globe' => Icons.public,
    'Network' => Icons.hub,
    _ => Icons.layers_rounded,
  };
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: Color(d.primaryColor),
      borderRadius: BorderRadius.circular(12),
    ),
    child: Icon(icon, color: Colors.white, size: size * .55),
  );
}
