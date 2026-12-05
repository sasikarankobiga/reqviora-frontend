part of 'studio_builder.dart';

extension _StudioBuilderSelection on _StudioBuilderPageState {
  Widget _chooseScreens(StudioController c) {
    final d = c.draft;

    final recommended = suggestScreensForDraft(d);
    return Column(
      children: [
        _templateChoices(c),
        const SizedBox(height: 14),
        studioCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              heading(
                'Choose screens',
                subtitle:
                    'Suggested for ${d.category}. Rename, add or remove anything — these are suggestions, not fixed requirements.',
                trailing: studioTag('${d.screens.length} selected'),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 9,
                runSpacing: 9,
                children: [
                  for (final name in recommended)
                    FilterChip(
                      label: Text(name),
                      selected: d.screens.any(
                        (s) =>
                            s.name.trim().toLowerCase() ==
                            name.trim().toLowerCase(),
                      ),
                      avatar: Icon(
                        d.screens.any(
                              (s) =>
                                  s.name.trim().toLowerCase() ==
                                  name.trim().toLowerCase(),
                            )
                            ? Icons.check_circle
                            : Icons.add_circle_outline,
                        size: 17,
                      ),
                      onSelected:
                          !_canEdit(c)
                              ? null
                              : (chosen) => update(c, () {
                                if (chosen) {
                                  d.screens.add(
                                    StudioScreen(
                                      id: c.newId(),
                                      name: name,
                                      features: <String>[],
                                    ),
                                  );
                                } else {
                                  final removed =
                                      d.screens
                                          .where(
                                            (s) =>
                                                s.name.trim().toLowerCase() ==
                                                name.trim().toLowerCase(),
                                          )
                                          .map((e) => e.id)
                                          .toSet();
                                  _removeScreens(d, removed);
                                }
                              }),
                    ),
                ],
              ),
              const SizedBox(height: 22),
              heading(
                'Selected screens',
                subtitle:
                    'Tap edit to rename or remove. Order is the initial screen flow.',
                trailing: OutlinedButton.icon(
                  onPressed:
                      !_canEdit(c)
                          ? null
                          : () async {
                            final t = await _safeBuilderEdit(
                              c,
                              title: 'Add custom screen',
                              hint: 'e.g. Lost Book Report',
                            );
                            if (t != null) {
                              if (_duplicateScreen(d, t)) {
                                message(
                                  'A screen with this name already exists.',
                                );
                                return;
                              }
                              update(
                                c,
                                () => d.screens.add(
                                  StudioScreen(
                                    id: c.newId(),
                                    name: t,
                                    features: <String>[],
                                  ),
                                ),
                              );
                            }
                          },
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add screen'),
                ),
              ),
              const SizedBox(height: 15),
              if (d.screens.isEmpty)
                const Text(
                  'Select at least one screen.',
                  style: TextStyle(color: muted),
                ),
              for (final s in d.screens)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: studioCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    color: const Color(0xFFFDFDFF),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.smartphone_outlined,
                          color: violet,
                          size: 19,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            s.name,
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ),
                        Flexible(
                          child: Text(
                            '${s.features.length} features',
                            style: const TextStyle(color: muted, fontSize: 11),
                            softWrap: true,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Rename',
                          onPressed:
                              !_canEdit(c)
                                  ? null
                                  : () async {
                                    final name = await _safeBuilderEdit(
                                      c,
                                      title: 'Rename screen',
                                      initial: s.name,
                                    );
                                    if (name != null) {
                                      if (_duplicateScreen(
                                        d,
                                        name,
                                        except: s,
                                      )) {
                                        message(
                                          'A screen with this name already exists.',
                                        );
                                        return;
                                      }
                                      update(c, () => s.name = name);
                                    }
                                  },
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: muted,
                            size: 18,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Remove',
                          onPressed:
                              !_canEdit(c)
                                  ? null
                                  : () => update(c, () {
                                    _removeScreens(d, {s.id});
                                  }),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
