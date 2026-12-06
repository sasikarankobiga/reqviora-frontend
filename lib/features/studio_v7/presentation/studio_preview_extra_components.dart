part of 'studio_ui.dart';

extension _PreviewExtraComponents on PreviewPhone {
  Widget _renderExtra(
    String type,
    String name,
    Color primary,
    Color fg,
    Color bg,
    double radius, {
    String? label,
  }) => switch (type) {
    'chip' => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Align(
        alignment: Alignment.centerLeft,
        child: studioTag(label ?? 'Selected category', tint: primary),
      ),
    ),
    'table' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Column(
        children: [
          for (final v in [
            label ?? 'Name          Status',
            'Record 01     Active',
            'Record 02     Pending',
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 3),
              child: Text(v, style: TextStyle(fontSize: 10, color: fg)),
            ),
        ],
      ),
    ),
    'modal' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: primary.withValues(alpha: .25)),
      ),
      child: Text(
        label ?? 'Dialog preview · Confirm action',
        style: TextStyle(color: fg, fontSize: 10),
      ),
    ),
    'toast' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: primary.withValues(alpha: .12),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label ?? '✓  Changes saved',
        style: TextStyle(color: fg, fontSize: 10),
      ),
    ),
    'chart' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (label != null)
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 10),
            ),
          SizedBox(
            height: 58,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                for (final h in <double>[18.0, 32.0, 22.0, 42.0, 30.0])
                  Container(
                    width: 13,
                    height: h,
                    decoration: BoxDecoration(
                      color: primary.withValues(alpha: h / 50),
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    ),
    _ => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Icon(Icons.check_circle_outline, color: primary, size: 16),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              label ?? name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 10),
            ),
          ),
        ],
      ),
    ),
  };
}
