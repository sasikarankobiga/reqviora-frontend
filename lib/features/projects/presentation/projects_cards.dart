part of 'projects_page.dart';

class _Metric extends StatelessWidget {
  const _Metric({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
    required this.tint,
  });
  final IconData icon;
  final String title;
  final String value;
  final Color color;
  final Color tint;
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: tint,
      borderRadius: BorderRadius.circular(16),
      border: Border.all(color: AppColors.line),
      boxShadow: const [BoxShadow(color: Color(0x080C0A2A), blurRadius: 12)],
    ),
    child: Row(
      children: [
        Container(
          width: 49,
          height: 49,
          decoration: BoxDecoration(
            color: color.withValues(alpha: .11),
            borderRadius: BorderRadius.circular(13),
          ),
          child: Icon(icon, color: color, size: 27),
        ),
        const SizedBox(width: 13),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.muted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                value,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  color: AppColors.ink,
                ),
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ProjectCard extends ConsumerWidget {
  const _ProjectCard({required this.project});
  final ProjectSummary project;

  String? get artwork {
    final c = project.category.toLowerCase();
    if (c.contains('health') ||
        c.contains('medical') ||
        c.contains('hospital')) {
      return 'assets/illustrations/project-healthcare.webp';
    }
    if (c.contains('commerce') || c.contains('retail') || c.contains('shop')) {
      return 'assets/illustrations/project-retail.webp';
    }
    if (c.contains('service') || c.contains('booking')) {
      return 'assets/illustrations/project-services.webp';
    }
    return null;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final access = ref.watch(projectAccessProvider(project.id)).asData?.value;
    final state = project.status.toLowerCase();
    final finished = state.contains('complete') || state.contains('approved');
    final status =
        finished
            ? uiText(context, 'Completed', 'முடிந்தது')
            : state.contains('draft')
            ? uiText(context, 'Draft', 'வரைவு')
            : uiText(context, 'In Progress', 'செயலில்');
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(17),
      child: InkWell(
        borderRadius: BorderRadius.circular(17),
        onTap: () => context.go('/projects/${project.id}/studio/input'),
        child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            border: Border.all(color: AppColors.line),
            borderRadius: BorderRadius.circular(17),
            boxShadow: const [
              BoxShadow(
                color: Color(0x080E0D2F),
                blurRadius: 17,
                offset: Offset(0, 5),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      width: 102,
                      height: 102,
                      color: const Color(0xFFF2EDFF),
                      child:
                          artwork == null
                              ? const Icon(
                                Icons.layers_outlined,
                                color: AppColors.purple,
                                size: 43,
                              )
                              : Image.asset(
                                artwork!,
                                fit: BoxFit.cover,
                                excludeFromSemantics: true,
                              ),
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          project.name,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w800,
                            color: AppColors.ink,
                          ),
                        ),
                        const SizedBox(height: 10),
                        SmallLabel(
                          status,
                          color: finished ? AppColors.green : AppColors.purple,
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.more_horiz_rounded, color: AppColors.muted),
                ],
              ),
              if (access != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: SmallLabel(projectAccessLabel(access)),
                ),
              if (project.referenceId case final reference?)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    uiText(
                      context,
                      'Project reference: $reference',
                      'திட்டக் குறிப்பு: $reference',
                    ),
                    key: ValueKey('project-reference-${project.id}'),
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.muted,
                    ),
                  ),
                ),
              const SizedBox(height: 15),
              Text(
                project.category.isEmpty
                    ? uiText(
                      context,
                      'UI/UX design workspace',
                      'UI/UX வடிவமைப்புப் பணியிடம்',
                    )
                    : project.category,
                style: const TextStyle(fontSize: 12, color: AppColors.muted),
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  const Icon(
                    Icons.layers_outlined,
                    size: 16,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      uiText(
                        context,
                        '8-step guided builder',
                        '8 படி வடிவமைப்பு வழிகாட்டி',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(
                    Icons.schedule_outlined,
                    size: 16,
                    color: AppColors.muted,
                  ),
                  const SizedBox(width: 7),
                  Flexible(
                    child: Text(
                      uiText(
                        context,
                        'Updated ${project.updatedAt.day}/${project.updatedAt.month}/${project.updatedAt.year}',
                        'புதுப்பிக்கப்பட்டது ${project.updatedAt.day}/${project.updatedAt.month}/${project.updatedAt.year}',
                      ),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.muted,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerRight,
                child: OutlinedButton.icon(
                  onPressed:
                      () => context.go('/projects/${project.id}/studio/input'),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: Text(uiText(context, 'Continue', 'தொடரவும்')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
