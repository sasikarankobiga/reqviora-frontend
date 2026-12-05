part of 'projects_page.dart';

class _ProjectDirectory extends StatefulWidget {
  const _ProjectDirectory({required this.items});
  final List<ProjectSummary> items;
  @override
  State<_ProjectDirectory> createState() => _ProjectDirectoryState();
}

class _ProjectDirectoryState extends State<_ProjectDirectory> {
  String query = '';
  String? category;
  String statusFilter = 'All';
  bool gridView = true;

  @override
  Widget build(BuildContext context) {
    final categories =
        widget.items
            .map((p) => p.category)
            .where((name) => name.isNotEmpty)
            .toSet()
            .toList()
          ..sort();
    return ValueListenableBuilder<String>(
      valueListenable: projectSearch,
      builder: (context, globalQuery, _) {
        final needle = query.trim().isNotEmpty ? query : globalQuery;
        final filtered = filterProjectSummaries(
          widget.items,
          query: needle,
          category: category,
        );
        final visible =
            filtered.where((p) {
              final value = p.status.toLowerCase();
              if (statusFilter == 'Drafts') return value.contains('draft');
              if (statusFilter == 'Completed') {
                return value.contains('complete') || value.contains('approved');
              }
              return true;
            }).toList();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder:
                  (context, box) => Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 12,
                    runSpacing: 12,
                    children: [
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Text(
                            uiText(context, 'My Projects', 'எனது திட்டங்கள்'),
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w900,
                              color: AppColors.ink,
                            ),
                          ),
                          const SizedBox(width: 10),
                          SmallLabel(
                            uiText(
                              context,
                              '${widget.items.length} Projects',
                              '${widget.items.length} திட்டங்கள்',
                            ),
                          ),
                        ],
                      ),
                      Wrap(
                        spacing: 9,
                        runSpacing: 8,
                        children: [
                          for (final filter in ['All', 'Drafts', 'Completed'])
                            ChoiceChip(
                              label: Text(
                                filter == 'All'
                                    ? uiText(
                                      context,
                                      'All (${widget.items.length})',
                                      'அனைத்தும் (${widget.items.length})',
                                    )
                                    : uiText(
                                      context,
                                      filter,
                                      filter == 'Drafts'
                                          ? 'வரைவுகள்'
                                          : 'முடிந்தவை',
                                    ),
                              ),
                              selected: statusFilter == filter,
                              onSelected:
                                  (_) => setState(() => statusFilter = filter),
                            ),
                          const SizedBox(width: 7),
                          IconButton(
                            tooltip: uiText(
                              context,
                              'Grid view',
                              'கட்டக் காட்சி',
                            ),
                            isSelected: gridView,
                            icon: const Icon(Icons.grid_view_rounded),
                            color:
                                gridView ? AppColors.purple : AppColors.muted,
                            onPressed: () => setState(() => gridView = true),
                          ),
                          IconButton(
                            tooltip: uiText(
                              context,
                              'List view',
                              'பட்டியல் காட்சி',
                            ),
                            isSelected: !gridView,
                            icon: const Icon(Icons.view_list_rounded),
                            color:
                                !gridView ? AppColors.purple : AppColors.muted,
                            onPressed: () => setState(() => gridView = false),
                          ),
                        ],
                      ),
                    ],
                  ),
            ),
            const SizedBox(height: 17),
            Wrap(
              spacing: 12,
              runSpacing: 10,
              children: [
                SizedBox(
                  width: 280,
                  child: TextField(
                    key: const ValueKey('project-search'),
                    onChanged: (value) => setState(() => query = value),
                    decoration: InputDecoration(
                      labelText: uiText(
                        context,
                        'Search projects',
                        'திட்டங்களைத் தேடுக',
                      ),
                      hintText: uiText(
                        context,
                        'Search your projects',
                        'உங்கள் திட்டங்களைத் தேடுங்கள்',
                      ),
                      prefixIcon: const Icon(Icons.search_rounded),
                    ),
                  ),
                ),
                if (categories.isNotEmpty)
                  SizedBox(
                    width: 255,
                    child: DropdownButtonFormField<String?>(
                      key: const ValueKey('project-category-filter'),
                      initialValue: category,
                      isExpanded: true,
                      decoration: InputDecoration(
                        labelText: uiText(context, 'Category', 'வகை'),
                        prefixIcon: const Icon(Icons.filter_list_rounded),
                      ),
                      hint: Text(
                        uiText(context, 'All categories', 'அனைத்து வகைகளும்'),
                      ),
                      items: [
                        DropdownMenuItem<String?>(
                          value: null,
                          child: Text(
                            uiText(
                              context,
                              'All categories',
                              'அனைத்து வகைகளும்',
                            ),
                          ),
                        ),
                        for (final c in categories)
                          DropdownMenuItem<String?>(
                            value: c,
                            child: Text(
                              c,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                      ],
                      onChanged: (value) => setState(() => category = value),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 18),
            if (visible.isEmpty)
              SurfaceCard(
                child: Padding(
                  padding: const EdgeInsets.all(25),
                  child: Text(
                    uiText(
                      context,
                      'No projects match your search or filters.',
                      'உங்கள் தேடல் அல்லது வடிகட்டிகளுக்குப் பொருந்தும் திட்டங்கள் இல்லை.',
                    ),
                  ),
                ),
              )
            else
              LayoutBuilder(
                builder: (context, box) {
                  final columns =
                      gridView
                          ? box.maxWidth >= 1120
                              ? 3
                              : box.maxWidth >= 680
                              ? 2
                              : 1
                          : 1;
                  final width = (box.maxWidth - (columns - 1) * 17) / columns;
                  return Wrap(
                    spacing: 17,
                    runSpacing: 17,
                    children: [
                      for (final project in visible)
                        SizedBox(
                          width: width,
                          child: _ProjectCard(project: project),
                        ),
                    ],
                  );
                },
              ),
          ],
        );
      },
    );
  }
}
