part of 'studio_ui.dart';

double _previewNumber(
  Object? value,
  double fallback,
  double minimum,
  double maximum,
) {
  final number =
      value is num
          ? value.toDouble()
          : value is String
          ? double.tryParse(value)
          : null;

  if (number == null || !number.isFinite) {
    return fallback.clamp(minimum, maximum).toDouble();
  }

  return number.clamp(minimum, maximum).toDouble();
}

class PreviewPhone extends StatelessWidget {
  const PreviewPhone({
    super.key,
    required this.draft,
    this.screen,
    this.wide = false,
    this.onElementTap,
    this.selectedElement,
    this.device,
    this.state,
    this.onNavigate,
    this.hiddenElements = const <String>{},
    this.disabledElements = const <String>{},
    this.elementKeys = const <String, GlobalKey>{},
  });
  final StudioDraft draft;
  final StudioScreen? screen;
  final bool wide;
  final String? device;
  final void Function(String)? onElementTap;
  final void Function(String)? onNavigate;
  final String? selectedElement;
  final String? state;
  final Set<String> hiddenElements, disabledElements;
  final Map<String, GlobalKey> elementKeys;
  String get visibleState => state ?? draft.previewState;
  @override
  Widget build(BuildContext context) => _buildPreview(context);

  Widget _element(
    String name,
    StudioScreen current,
    Color primary,
    Color fg,
    bool compact,
  ) {
    final properties = current.properties[name] ?? <String, dynamic>{};
    final declaredKind = (properties['kind'] ?? '').toString().toLowerCase();
    final lowercase = declaredKind.isEmpty ? name.toLowerCase() : declaredKind;
    final type =
        lowercase.contains('search')
            ? 'search'
            : lowercase.contains('button')
            ? 'button'
            : lowercase.contains('card')
            ? 'card'
            : lowercase.contains('image')
            ? 'image'
            : lowercase.contains('form') ||
                lowercase.contains('input') ||
                lowercase.contains('password')
            ? 'input'
            : lowercase.contains('table')
            ? 'table'
            : lowercase.contains('tab') || lowercase.contains('navigation')
            ? 'tabs'
            : lowercase.contains('chart')
            ? 'chart'
            : lowercase.contains('avatar')
            ? 'avatar'
            : lowercase.contains('toggle')
            ? 'toggle'
            : lowercase.contains('checkbox')
            ? 'checkbox'
            : lowercase.contains('dropdown')
            ? 'dropdown'
            : lowercase.contains('chip')
            ? 'chip'
            : lowercase.contains('modal')
            ? 'modal'
            : lowercase.contains('toast')
            ? 'toast'
            : lowercase.contains('header')
            ? 'header'
            : lowercase;
    final nameKey =
        type.isEmpty ? type : type[0].toUpperCase() + type.substring(1);
    final variant =
        (properties['style'] is String
            ? properties['style'] as String
            : null) ??
        draft.overrides[name] ??
        draft.overrides[nameKey] ??
        draft.componentPack;
    final displayText = (properties['label'] ?? name).toString();
    final isSharp =
        variant == 'Neo Brutal' ||
        variant == 'Outline' ||
        draft.surface == 'Square';
    final radius =
        isSharp
            ? 3.0
            : variant == 'Soft'
            ? 22.0
            : 10.0;
    final bg = Color(
      draft.surfaceColor ?? (draft.dark ? 0xFF293249 : 0xFFFFFFFF),
    );
    final compactPadding =
        draft.density == 'Compact'
            ? 8.0
            : draft.density == 'Spacious'
            ? 15.0
            : 11.0;
    final buttonFill =
        variant == 'Outline'
            ? Colors.transparent
            : variant == 'Glass'
            ? primary.withValues(alpha: .18)
            : variant == 'Pastel'
            ? Color(draft.accentColor).withValues(alpha: .32)
            : variant == 'Midnight'
            ? Color.lerp(primary, Colors.black, .18)!
            : primary;
    final buttonText =
        const ['Outline', 'Glass', 'Pastel'].contains(variant)
            ? primary
            : Colors.white;
    final content = switch (type) {
      'header' || 'search' || 'button' || 'card' => _renderBasic(
        type,
        current,
        displayText,
        variant,
        primary,
        fg,
        bg,
        radius,
        compactPadding,
        buttonFill,
        buttonText,
      ),
      'input' ||
      'tabs' ||
      'image' ||
      'avatar' ||
      'checkbox' ||
      'toggle' ||
      'dropdown' => _renderInput(
        type,
        displayText,
        properties,
        primary,
        fg,
        bg,
        radius,
        compactPadding,
      ),
      _ => _renderExtra(
        type,
        name,
        primary,
        fg,
        bg,
        radius,
        label: properties['label'] is String ? displayText : null,
      ),
    };

    final width = _previewNumber(properties['width'], 100, 40, 100);
    final align = (properties['alignment'] ?? 'left').toString();
    final alignment =
        align == 'right'
            ? Alignment.centerRight
            : align == 'center'
            ? Alignment.center
            : Alignment.centerLeft;
    final opacity = _previewNumber(properties['opacity'], 100, 25, 100) / 100;
    final gap = _previewNumber(properties['spacing'], 0, 0, 24);
    final body = FractionallySizedBox(
      widthFactor: width / 100,
      alignment: alignment,
      child: Opacity(
        opacity: opacity,
        child: Padding(padding: EdgeInsets.only(top: gap), child: content),
      ),
    );
    final framed =
        selectedElement == name
            ? Container(
              decoration: BoxDecoration(
                border: Border.all(color: primary, width: 2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: body,
            )
            : body;
    if (disabledElements.contains(name)) {
      return Opacity(opacity: .4, child: framed);
    }
    return onElementTap == null || visibleState == 'Disabled'
        ? framed
        : InkWell(onTap: () => onElementTap!(name), child: framed);
  }
}
