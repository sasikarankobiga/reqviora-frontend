part of 'studio_builder.dart';

extension _StudioBuilderScreens on _StudioBuilderPageState {
  Widget _screens(StudioController c) {
    final d = c.draft;
    if (substep == 0) return _chooseScreens(c);

    if (d.screens.isEmpty) {
      return studioCard(
        child: Text(studioBuilderLabel(context, 'No screens selected. Go back to choose screens.')),
      );
    }
    if (substep == 2) {
      return studioCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            heading(
              studioBuilderLabel(context, 'Screens & Features Summary'),
              subtitle: studioBuilderLabel(context, 'Review your selected screens and confirmed features.'),
            ),
            const SizedBox(height: 10),
            ...d.screens.map(
              (s) => Material(
                color: Colors.transparent,
                child: ListTile(
                  title: Text(s.name),
                  subtitle: Text(s.features.join(', ')),
                  onTap: _canEdit(c)
                      ? () => update(c, () => d.selectedScreenId = s.id)
                      : null,
                ),
              ),
            ),
          ],
        ),
      );
    }
    if (selectedScreen >= d.screens.length) selectedScreen = 0;
    final s = d.screens[selectedScreen];
    final suggested = suggestFeaturesForDraft(d, s.name);
    final editor = studioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            uiText(context, '${s.name} · features', '${s.name} · அம்சங்கள்'),
            subtitle:
                studioBuilderLabel(context, 'Only the items you confirm will be included in the screen design.'),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in suggested)
                FilterChip(
                  label: Text(f),
                  selected: _duplicateFeature(s, f),
                  onSelected:
                      !_canEdit(c)
                          ? null
                          : (chosen) => update(c, () {
                            if (chosen) {
                              if (!_duplicateFeature(s, f)) s.features.add(f);
                            } else {
                              for (final feature in List<String>.of(
                                s.features,
                              )) {
                                if (feature.trim().toLowerCase() ==
                                    f.trim().toLowerCase()) {
                                  _removeFeatureReferences(d, s, feature);
                                }
                              }
                            }
                            s.generated = false;
                          }),
                ),
            ],
          ),
          const SizedBox(height: 18),
          heading(
            studioBuilderLabel(context, 'Confirmed features'),
            trailing: OutlinedButton.icon(
              onPressed:
                  !_canEdit(c)
                      ? null
                      : () async {
                        final v = await _safeBuilderEdit(
                          c,
                          title: 'Add custom feature',
                          hint: 'e.g. Request a book',
                        );
                        if (v != null) {
                          if (_duplicateFeature(s, v)) {
                            message('A feature with this name already exists.');
                            return;
                          }
                          update(c, () {
                            s.features.add(v);
                            s.generated = false;
                          });
                        }
                      },
              icon: const Icon(Icons.add, size: 17),
              label: Text(studioBuilderLabel(context, 'Add feature')),
            ),
          ),
          const SizedBox(height: 14),
          if (s.features.isEmpty)
            Text(
              studioBuilderLabel(context, 'Add at least one feature.'),
              style: const TextStyle(color: Colors.redAccent),
            ),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final f in List<String>.of(s.features))
                !_canEdit(c)
                    ? Chip(label: Text(f))
                    : EditableChip(
                      label: f,
                      onRemove:
                          () => update(c, () {
                            for (final feature in List<String>.of(s.features)) {
                              if (feature.trim().toLowerCase() ==
                                  f.trim().toLowerCase()) {
                                _removeFeatureReferences(d, s, feature);
                              }
                            }
                            s.generated = false;
                          }),
                      onEdit: () async {
                        final v = await _safeBuilderEdit(
                          c,
                          title: 'Rename feature',
                          initial: f,
                        );
                        if (v != null) {
                          if (_duplicateFeature(s, v, except: f) ||
                              _featureReferenceCollision(s, f, v)) {
                            message('A feature with this name already exists.');
                            return;
                          }
                          update(c, () {
                            _renameFeatureReferences(d, s, f, v);
                          });
                        }
                      },
                    ),
            ],
          ),
        ],
      ),
    );
    final sidebar = studioCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          heading(
            studioBuilderLabel(context, 'Screens'),
            subtitle: studioBuilderLabel(context, 'Pick a screen to customize its features.'),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < d.screens.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Material(
                color: Colors.transparent,
                child: ListTile(
                  selected: selectedScreen == i,
                  selectedTileColor: const Color(0xFFF0EBFF),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                  title: Text(
                    d.screens[i].name,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  trailing:
                      d.screens[i].features.isNotEmpty
                          ? const Icon(
                            Icons.check_circle_outline,
                            color: Color(0xFF0D9770),
                            size: 16,
                          )
                          : null,
                  onTap: () {
                    _refreshBuilder(() => selectedScreen = i);
                    c.change(() => d.selectedScreenId = d.screens[i].id);
                  },
                ),
              ),
            ),
        ],
      ),
    );
    return LayoutBuilder(
      builder:
          (context, size) =>
              size.maxWidth > 800
                  ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SizedBox(width: 265, child: sidebar),
                      const SizedBox(width: 15),
                      Expanded(child: editor),
                    ],
                  )
                  : Column(
                    children: [sidebar, const SizedBox(height: 12), editor],
                  ),
    );
  }
}
