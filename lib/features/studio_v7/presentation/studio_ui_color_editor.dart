part of 'studio_ui.dart';

class ColorEditor extends StatelessWidget {
  const ColorEditor({
    super.key,
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final int value;
  final void Function(int) onChanged;
  @override
  Widget build(BuildContext context) => InkWell(
    borderRadius: BorderRadius.circular(12),
    onTap: () async {
      int color = value;
      final result = await showDialog<int>(
        context: context,
        builder:
            (ctx) => StatefulBuilder(
              builder: (ctx, setDialogState) {
                final red = (color >> 16) & 255,
                    green = (color >> 8) & 255,
                    blue = color & 255;
                return AlertDialog(
                  title: Text(
                    uiText(ctx, 'Customize $label', '$label நிறத்தை மாற்று'),
                  ),
                  content: SizedBox(
                    width: 360,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 52,
                          decoration: BoxDecoration(
                            color: Color(color),
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        for (final item in <(String, int, int)>[
                          (uiText(ctx, 'Red', 'சிவப்பு'), red, 16),
                          (uiText(ctx, 'Green', 'பச்சை'), green, 8),
                          (uiText(ctx, 'Blue', 'நீலம்'), blue, 0),
                        ])
                          Row(
                            children: [
                              SizedBox(width: 52, child: Text(item.$1)),
                              Expanded(
                                child: Slider(
                                  value: item.$2.toDouble(),
                                  min: 0,
                                  max: 255,
                                  onChanged:
                                      (v) => setDialogState(
                                        () =>
                                            color =
                                                (color & ~(255 << item.$3)) |
                                                (v.toInt() << item.$3) |
                                                0xFF000000,
                                      ),
                                ),
                              ),
                              Text('${item.$2}'),
                            ],
                          ),
                      ],
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx),
                      child: Text(uiText(ctx, 'Cancel', 'ரத்து செய்')),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, color),
                      child: Text(uiText(ctx, 'Apply', 'பயன்படுத்து')),
                    ),
                  ],
                );
              },
            ),
      );
      if (result != null && context.mounted) {
        onChanged(result);
      }
    },
    child: Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border.all(color: border),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Container(
            width: 29,
            height: 29,
            decoration: BoxDecoration(
              color: Color(value),
              borderRadius: BorderRadius.circular(8),
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: muted)),
                Text(
                  '#${(value & 0xFFFFFF).toRadixString(16).padLeft(6, '0').toUpperCase()}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.tune, size: 17, color: muted),
        ],
      ),
    ),
  );
}
