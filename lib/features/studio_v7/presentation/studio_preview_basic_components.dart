part of 'studio_ui.dart';

extension _PreviewBasicComponents on PreviewPhone {
  Widget _renderBasic(
    String type,
    StudioScreen current,
    String displayText,
    String variant,
    Color primary,
    Color fg,
    Color bg,
    double radius,
    double compactPadding,
    Color buttonFill,
    Color buttonText,
  ) => switch (type) {
    'header' => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        displayText == 'Header' ? 'Welcome back' : displayText,
        style: TextStyle(color: fg, fontSize: 11, fontWeight: FontWeight.w800),
      ),
    ),
    'search' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: EdgeInsets.all(compactPadding),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Color(draft.borderColor)),
      ),
      child: Row(
        children: [
          Icon(Icons.search, color: fg, size: 15),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              displayText == 'Search' || displayText == 'Search bar'
                  ? 'Search anything...'
                  : displayText,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(color: fg, fontSize: 10),
            ),
          ),
        ],
      ),
    ),
    'button' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: EdgeInsets.symmetric(vertical: compactPadding + 1),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: buttonFill,
        gradient:
            variant == 'Gradient'
                ? LinearGradient(colors: [primary, Color(draft.accentColor)])
                : null,
        borderRadius: BorderRadius.circular(radius),
        border:
            variant == 'Outline' || variant == 'Neo Brutal'
                ? Border.all(
                  color: primary,
                  width: variant == 'Neo Brutal' ? 2 : 1.5,
                )
                : null,
        boxShadow:
            variant == 'Neo Brutal'
                ? [
                  BoxShadow(
                    color: primary.withValues(alpha: .65),
                    offset: const Offset(3, 3),
                  ),
                ]
                : null,
      ),
      child: Text(
        displayText == 'Button' ? 'Continue' : displayText,
        style: TextStyle(
          color: buttonText,
          fontWeight: FontWeight.w800,
          fontSize: 11,
        ),
      ),
    ),
    'card' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: EdgeInsets.all(compactPadding),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: primary.withValues(alpha: .14)),
      ),
      child: Row(
        children: [
          Container(
            height: 36,
            width: 36,
            decoration: BoxDecoration(
              color: primary.withValues(alpha: .15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              switch (draft.iconPreset) {
                'Heart' => Icons.favorite_outline,
                'Book' => Icons.menu_book_outlined,
                'Check' => Icons.check_circle_outline,
                'Bolt' => Icons.bolt_outlined,
                _ => Icons.auto_awesome,
              },
              color: primary,
              size: 19,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayText == 'Card'
                      ? (current.features.isEmpty
                          ? 'Featured content'
                          : current.features.first)
                      : displayText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: fg,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 3),
                const Text(
                  'Details and information',
                  style: TextStyle(color: muted, fontSize: 9),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
    _ => throw StateError('Unsupported basic component'),
  };
}
