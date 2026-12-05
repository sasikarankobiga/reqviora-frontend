part of 'studio_ui.dart';

extension _PreviewHelpers on PreviewPhone {
  List<String> _previewElements(StudioScreen current) {
    if (current.features.isEmpty) return <String>['Header'];
    final labels =
        '${current.name} ${current.features.join(' ')}'.toLowerCase();
    final parts = <String>['Header'];
    if (labels.contains('search') || labels.contains('filter')) {
      parts.add('Search');
    }
    if (labels.contains('name') ||
        labels.contains('password') ||
        labels.contains('form') ||
        labels.contains('email')) {
      parts.add('Input');
    }
    if (labels.contains('image') ||
        labels.contains('photo') ||
        labels.contains('product') ||
        labels.contains('gallery')) {
      parts.add('Image');
    }
    if (labels.contains('chart') ||
        labels.contains('report') ||
        labels.contains('statistic')) {
      parts.add('Chart');
    }
    if (labels.contains('tab') || labels.contains('navigation')) {
      parts.add('Tabs');
    }
    if (labels.contains('card') ||
        labels.contains('details') ||
        labels.contains('list') ||
        labels.contains('result')) {
      parts.add('Card');
    }
    if (labels.contains('action') ||
        labels.contains('submit') ||
        labels.contains('confirm') ||
        labels.contains('book') ||
        labels.contains('button')) {
      parts.add('Button');
    }
    if (parts.length == 1) parts.add('Card');
    return parts;
  }

  Widget _stateNotice(String value, Color primary, Color fg) {
    final icon = switch (value) {
      'Loading' => Icons.hourglass_top,
      'Success' => Icons.check_circle_outline,
      'Error' => Icons.error_outline,
      'Empty' => Icons.inbox_outlined,
      _ => Icons.block,
    };
    final label = switch (value) {
      'Loading' => 'Loading content…',
      'Success' => 'Action completed',
      'Error' => 'Could not load this screen',
      'Empty' => 'No results available',
      _ => 'Controls unavailable',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(11),
        decoration: BoxDecoration(
          color: primary.withValues(alpha: .12),
          borderRadius: BorderRadius.circular(9),
        ),
        child: Row(
          children: [
            Icon(icon, color: primary, size: 16),
            const SizedBox(width: 7),
            Expanded(
              child: Text(label, style: TextStyle(color: fg, fontSize: 10)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _assetImage(
    StudioDraft draft,
    Map<String, dynamic> properties,
    Color primary,
    double radius,
  ) {
    if (draft.assets.isEmpty) {
      return Icon(Icons.image_outlined, color: primary, size: 26);
    }
    try {
      final index =
          _previewNumber(
            properties['assetIndex'],
            0,
            0,
            (draft.assets.length - 1).toDouble(),
          ).toInt();
      final raw = base64Decode(
        draft.assets[index]['data']!.split('base64,').last,
      );
      return ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: Image.memory(
          Uint8List.fromList(raw),
          height: 74,
          width: double.infinity,
          fit: BoxFit.cover,
          errorBuilder:
              (_, error, stackTrace) =>
                  Icon(Icons.broken_image_outlined, color: primary, size: 26),
        ),
      );
    } catch (_) {
      return Icon(Icons.broken_image_outlined, color: primary, size: 26);
    }
  }
}
