part of 'studio_ui.dart';

class PackCard extends StatelessWidget {
  const PackCard({
    super.key,
    required this.name,
    required this.selected,
    required this.onTap,
    this.compact = false,
    this.previewColor,
  });
  final Color? previewColor;
  final String name;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;
  @override
  Widget build(BuildContext context) {
    final color = previewColor ?? violet;
    final boxRadius =
        name == 'Neo Brutal' || name == 'Outline'
            ? 4.0
            : name == 'Soft' || name == 'Glass'
            ? 18.0
            : 10.0;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(
            color: selected ? violet : border,
            width: selected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    name,
                    style: const TextStyle(
                      color: ink,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                    ),
                  ),
                ),
                if (selected)
                  const Icon(Icons.check_circle, color: violet, size: 18),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              height: compact ? 25 : 32,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(boxRadius),
              ),
              alignment: Alignment.center,
              child: const Text(
                'Get started',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 10,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFFF9FAFC),
                border: Border.all(color: border),
                borderRadius: BorderRadius.circular(boxRadius),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search, color: muted, size: 12),
                  SizedBox(width: 5),
                  Text('Search', style: TextStyle(color: muted, fontSize: 9)),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: color.withValues(alpha: .2)),
                borderRadius: BorderRadius.circular(boxRadius),
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 9,
                    backgroundColor: color.withValues(alpha: .15),
                  ),
                  const SizedBox(width: 6),
                  const Expanded(
                    child: Text(
                      'Content card',
                      style: TextStyle(fontSize: 9, color: ink),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class EditableChip extends StatelessWidget {
  const EditableChip({
    super.key,
    required this.label,
    required this.onRemove,
    this.onEdit,
  });
  final String label;
  final VoidCallback onRemove;
  final VoidCallback? onEdit;
  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(10),
      border: Border.all(color: border),
    ),
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (onEdit != null)
          IconButton(
            onPressed: onEdit,
            icon: const Icon(Icons.edit_outlined, size: 14, color: muted),
            tooltip: uiText(context, 'Rename', 'பெயரை மாற்று'),
          ),
        Flexible(
          child: Padding(
            padding: EdgeInsets.only(left: onEdit == null ? 12 : 0),
            child: Text(
              label,
              softWrap: true,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        IconButton(
          onPressed: onRemove,
          icon: const Icon(Icons.close_rounded, size: 15, color: muted),
          tooltip: uiText(context, 'Remove', 'நீக்கு'),
        ),
      ],
    ),
  );
}
