part of 'studio_ui.dart';

extension _PreviewFrame on PreviewPhone {
  Widget _buildPreview(BuildContext context) {
    final primary = Color(draft.primaryColor);
    final bg =
        draft.dark && draft.backgroundColor == 0xFFF7F5FF
            ? const Color(0xFF151C30)
            : Color(draft.backgroundColor);
    final fg = Color(draft.textColor ?? (draft.dark ? 0xFFFFFFFF : 0xFF182039));
    final current =
        screen ??
        (draft.screens.isEmpty
            ? StudioScreen(id: 'placeholder', name: draft.name)
            : draft.screens.first);
    final elements =
        current.generated ? current.elements : _previewElements(current);
    final compact = !wide;
    final placement =
        draft.navigationPlacement == 'Auto'
            ? (wide ? 'None' : 'Legacy')
            : draft.navigationPlacement;
    Widget navigation({bool vertical = false}) {
      final items = draft.screens.take(4).toList();
      if (items.isEmpty) return const SizedBox.shrink();
      Widget entry(StudioScreen item) => InkWell(
        onTap: onNavigate == null ? null : () => onNavigate!(item.id),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Text(
            item.name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              color: item.id == current.id ? primary : fg,
            ),
          ),
        ),
      );
      return Container(
        key: ValueKey('project-navigation-$placement'),
        color: Color(
          draft.surfaceColor ?? (draft.dark ? 0xFF1F2842 : 0xFFFFFFFF),
        ),
        child:
            vertical
                ? SizedBox(
                  width: compact ? 68 : 98,
                  child: SingleChildScrollView(
                    child: Column(
                      children: [for (final item in items) entry(item)],
                    ),
                  ),
                )
                : Row(
                  children: [
                    for (final item in items) Expanded(child: entry(item)),
                  ],
                ),
      );
    }

    final renderDevice = device ?? draft.target;
    final family = switch (draft.font) {
      'Serif' => 'Georgia',
      'Monospace' => 'Courier New',
      'Arial' => 'Arial',
      _ => 'Roboto',
    };
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(
        textScaler: TextScaler.linear(
          (draft.bodyFontSize / 12).clamp(.8, 1.7).toDouble(),
        ),
      ),
      child: DefaultTextStyle.merge(
        style: TextStyle(fontFamily: family, height: draft.lineSpacing),
        child: Container(
          width:
              wide
                  ? (renderDevice == 'Tablet'
                      ? 420
                      : renderDevice == 'Desktop'
                      ? 560
                      : 488)
                  : 258,
          height:
              wide
                  ? (renderDevice == 'Tablet'
                      ? 560
                      : renderDevice == 'Desktop'
                      ? 330
                      : 285)
                  : 515,
          decoration: BoxDecoration(
            color: const Color(0xFF161A2C),
            borderRadius: BorderRadius.circular(wide ? 20 : 34),
            boxShadow: const [
              BoxShadow(
                color: Color(0x1E1A2342),
                blurRadius: 22,
                offset: Offset(0, 12),
              ),
            ],
          ),
          padding: EdgeInsets.all(wide ? 6 : 8),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(wide ? 15 : 27),
            child: Container(
              decoration: BoxDecoration(
                color: bg,
                gradient:
                    draft.gradientEnabled
                        ? LinearGradient(
                          colors: [bg, Color(draft.gradientEnd)],
                          transform: GradientRotation(
                            draft.gradientAngle * math.pi / 180,
                          ),
                        )
                        : null,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (!wide)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(18, 10, 18, 8),
                      child: Row(
                        children: [
                          Text(
                            '9:41',
                            style: TextStyle(
                              fontSize: 9,
                              color: fg,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const Spacer(),
                          Icon(Icons.wifi_rounded, color: fg, size: 12),
                          const SizedBox(width: 4),
                          Icon(Icons.battery_full_rounded, color: fg, size: 12),
                        ],
                      ),
                    ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 15,
                    ),
                    color: Color(
                      draft.surfaceColor ??
                          (draft.dark ? 0xFF1F2842 : 0xFFFFFFFF),
                    ),
                    child: Row(
                      children: [
                        logoPreview(draft, size: 24),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            draft.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: fg,
                              fontSize: compact ? 11 : 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        Icon(Icons.menu_rounded, color: fg, size: 17),
                      ],
                    ),
                  ),
                  if (placement == 'Top') navigation(),
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (placement == 'Sidebar') navigation(vertical: true),
                        Expanded(
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(15),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  current.name,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign:
                                      draft.textAlign == 'Center'
                                          ? TextAlign.center
                                          : draft.textAlign == 'Right'
                                          ? TextAlign.right
                                          : TextAlign.left,
                                  style: TextStyle(
                                    fontSize:
                                        draft.headingFontSize *
                                        (compact ? 0.83 : 1.0),
                                    fontWeight:
                                        draft.fontWeight == 'Bold'
                                            ? FontWeight.w900
                                            : FontWeight.w700,
                                    color: fg,
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  draft.audiences.isEmpty
                                      ? (draft.audience.isEmpty
                                          ? 'Project preview'
                                          : draft.audience)
                                      : draft.audiences.join(' · '),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: fg.withValues(alpha: .6),
                                    fontSize: 10,
                                  ),
                                ),
                                const SizedBox(height: 13),
                                if (visibleState != 'Default')
                                  _stateNotice(visibleState, primary, fg),
                                if (visibleState != 'Empty')
                                  Opacity(
                                    opacity:
                                        visibleState == 'Disabled' ? 0.35 : 1.0,
                                    child: Column(
                                      children: [
                                        ...elements
                                            .where(
                                              (e) =>
                                                  current.properties[e]?['hidden'] !=
                                                      true &&
                                                  !hiddenElements.contains(e),
                                            )
                                            .take(wide ? 10 : 24)
                                            .map(
                                              (e) => KeyedSubtree(
                                                key: elementKeys[e],
                                                child: _element(
                                                  e,
                                                  current,
                                                  primary,
                                                  fg,
                                                  compact,
                                                ),
                                              ),
                                            ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (placement == 'Bottom') navigation(),
                  if (placement == 'Legacy')
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 11),
                      color: Color(
                        draft.surfaceColor ??
                            (draft.dark ? 0xFF1F2842 : 0xFFFFFFFF),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          Icon(Icons.home_filled, size: 18, color: primary),
                          Icon(
                            Icons.search,
                            size: 18,
                            color: fg.withValues(alpha: .5),
                          ),
                          Icon(
                            Icons.favorite_border,
                            size: 18,
                            color: fg.withValues(alpha: .5),
                          ),
                          Icon(
                            Icons.person_outline,
                            size: 18,
                            color: fg.withValues(alpha: .5),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
