import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../app/app_shell.dart';
import '../../../app/theme.dart';
import '../../../app/widgets.dart';
import '../../../app/project_search_state.dart';
import '../application/projects_providers.dart';
import '../domain/project.dart';
import '../../auth/presentation/authenticated_identity.dart';
import '../../studio_v7/presentation/studio_project_setup.dart';
import '../../../core/config/app_config.dart';
import '../../billing/data/project_quota_repository.dart';
import '../../../l10n/language_settings.dart';
part 'projects_directory.dart';
part 'projects_cards.dart';

class ProjectsPage extends ConsumerWidget {
  const ProjectsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final projects = ref.watch(projectsProvider);
    final quota = ref.watch(projectQuotaProvider);
    final items = projects.asData?.value ?? <ProjectSummary>[];
    final count = projects.asData == null ? '—' : '${items.length}';
    final drafts = projects.asData == null ? '—'
        : '${items.where((p) => p.status.toLowerCase().contains('draft')).length}';
    final completed = projects.asData == null ? '—'
        : '${items.where((p) => p.status.toLowerCase().contains('approved') ||
              p.status.toLowerCase().contains('completed')).length}';
    final categories = projects.asData == null ? '—'
        : '${items.map((p) => p.category).where((s) => s.isNotEmpty).toSet().length}';

    return AppShell(pageTitle: uiText(context, 'My Projects', 'எனது திட்டங்கள்'), child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        LayoutBuilder(builder: (context, size) => Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 16, runSpacing: 16, children: [
            SizedBox(width: size.maxWidth > 720 ? size.maxWidth - 265 : size.maxWidth,
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                DefaultTextStyle(style: const TextStyle(fontSize: 27,
                    color: AppColors.ink, fontWeight: FontWeight.w900),
                  child: const PersonalizedGreeting()),
                const SizedBox(height: 5),
                const Text('Plan, design and organize your product ideas with REQVIORA.',
                  style: TextStyle(fontSize: 13, color: AppColors.muted)),
              ])),
            GradientActionButton(onPressed: () => openStudioProjectDialog(context, ref),
              label: uiText(context, 'Create New Project', 'புதிய திட்டத்தை உருவாக்கு')),
          ],
        )),
        const SizedBox(height: 24),
        _Hero(onCreate: () => openStudioProjectDialog(context, ref)),
        const SizedBox(height: 23),
        LayoutBuilder(builder: (context, size) {
          final columns = size.maxWidth >= 1060 ? 4 : size.maxWidth >= 680 ? 2 : 1;
          final width = (size.maxWidth - (columns - 1) * 13) / columns;
          return Wrap(spacing: 13, runSpacing: 13, children: [
            SizedBox(width: width, child: _Metric(
              icon: Icons.folder_open_rounded, title: uiText(context, 'Total Projects', 'மொத்த திட்டங்கள்'), value: count,
              color: AppColors.purple, tint: const Color(0xFFF5F0FF))),
            SizedBox(width: width, child: _Metric(
              icon: Icons.edit_note_rounded, title: uiText(context, 'Drafts', 'வரைவுகள்'), value: drafts,
              color: const Color(0xFFD7961A), tint: const Color(0xFFFFFBED))),
            SizedBox(width: width, child: _Metric(
              icon: Icons.check_circle_outline_rounded, title: uiText(context, 'Completed', 'முடிந்தவை'), value: completed,
              color: AppColors.green, tint: const Color(0xFFF0FFF8))),
            SizedBox(width: width, child: _Metric(
              icon: Icons.category_outlined, title: uiText(context, 'Categories', 'வகைகள்'), value: categories,
              color: AppColors.blue, tint: const Color(0xFFF2F6FF))),
          ]);
        }),
        quota.when(
          data: (allowance) {
            if (allowance == null) {
              return const SizedBox.shrink();
            }

            return Padding(
              padding: const EdgeInsets.only(top: 14),
              child: SurfaceCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      uiText(context,
                        'Project allowance',
                        'திட்ட ஒதுக்கீடு'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 18,
                      runSpacing: 8,
                      children: [
                        Text(uiText(context,
                          'Total projects: ${allowance.count}',
                          'மொத்த திட்டங்கள்: ${allowance.count}')),
                        Text(uiText(context,
                          'Free-project limit: ${allowance.limit}',
                          'இலவச திட்ட வரம்பு: ${allowance.limit}')),
                        Text(uiText(context,
                          'Free projects remaining: ${allowance.remaining}',
                          'மீதமுள்ள இலவச திட்டங்கள்: ${allowance.remaining}')),
                      ],
                    ),
                    if (!allowance.enabled) ...[
                      const SizedBox(height: 8),
                      Text(uiText(context,
                        'Free project quota enforcement is disabled by the server.',
                        'இலவச திட்ட வரம்பு சேவையகத்தில் முடக்கப்பட்டுள்ளது.')),
                    ],
                  ],
                ),
              ),
            );
          },
          loading: () => const Padding(
            padding: EdgeInsets.only(top: 14),
            child: LinearProgressIndicator(),
          ),
          error: (_, _) => Padding(
            padding: const EdgeInsets.only(top: 14),
            child: SurfaceCard(
              child: Wrap(
                spacing: 12,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(uiText(context,
                    'Project allowance unavailable. Please retry.',
                    'திட்ட ஒதுக்கீடு கிடைக்கவில்லை. மீண்டும் முயற்சிக்கவும்.')),
                  TextButton.icon(
                    key: const ValueKey('quota-refresh'),
                    onPressed: () => ref.invalidate(projectQuotaProvider),
                    icon: const Icon(Icons.refresh),
                    label: Text(uiText(context, 'Retry', 'மீண்டும் முயற்சி')),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 28),
        projects.when(
          data: (data) => data.isEmpty
              ? SurfaceCard(child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 36),
                  child: Column(children: [
                    const Icon(Icons.auto_awesome_rounded,
                      size: 42, color: AppColors.purple),
                    const SizedBox(height: 12),
                    Text('Your next big idea starts here',
                      style: Theme.of(context).textTheme.titleLarge),
                    const SizedBox(height: 8),
                    const Text('Create a project to start the 8-step guided design workflow.',
                      textAlign: TextAlign.center),
                    const SizedBox(height: 18),
                    FilledButton.icon(onPressed: () => openStudioProjectDialog(context, ref),
                      icon: const Icon(Icons.add), label: const Text('Create project')),
                  ])))
              : _ProjectDirectory(items: data),
          error: (error, _) => InlineError(error.toString(),
            onRetry: () => ref.invalidate(projectsProvider)),
          loading: () => const Center(child: Padding(
            padding: EdgeInsets.all(28), child: CircularProgressIndicator())),
        ),
        const SizedBox(height: 22),
        SurfaceCard(color: const Color(0xFFF9F6FF), child: Row(children: [
          const Icon(Icons.info_outline_rounded, color: AppColors.purple),
          const SizedBox(width: 11),
          Expanded(child: Text(isLocalDemo
            ? 'Your projects and design drafts are saved on this device. Export a ZIP backup before clearing browser data.'
            : 'Connected mode: projects and permissions follow your authenticated backend session.',
            style: const TextStyle(fontSize: 12, color: AppColors.muted))),
        ])),
      ],
    ));
  }
}

class _Hero extends StatelessWidget {
  const _Hero({required this.onCreate});
  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) => Container(
    decoration: BoxDecoration(
      gradient: const LinearGradient(colors: [Color(0xFFF0EBFF), Color(0xFFF9F6FF), Color(0xFFE8E0FF)],
        begin: Alignment.topLeft, end: Alignment.bottomRight),
      borderRadius: BorderRadius.circular(19),
      border: Border.all(color: const Color(0xFFE8E0FF))),
    child: LayoutBuilder(builder: (context, constraints) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 25),
      child: Row(children: [
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text.rich(TextSpan(children: [
            TextSpan(text: 'From Idea to ', style: TextStyle(color: AppColors.ink)),
            TextSpan(text: 'UI/UX Blueprint', style: TextStyle(color: AppColors.purple)),
          ]), style: TextStyle(fontSize: 24, fontWeight: FontWeight.w900,
            letterSpacing: -.5)),
          const SizedBox(height: 10),
          const Text('Convert your product idea into structured requirements, screens, design and a developer-ready handoff — step by step.',
            style: TextStyle(color: Color(0xFF575471), fontSize: 13, height: 1.55)),
          const SizedBox(height: 20),
          Wrap(spacing: 9, runSpacing: 8, children: [
            for (final pair in <(IconData, String)>[
              (Icons.lightbulb_outline, 'Idea'), (Icons.layers_outlined, 'Plan'),
              (Icons.desktop_windows_outlined, 'Design'),
              (Icons.file_download_outlined, 'Export'),
            ]) Container(padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 9),
              decoration: BoxDecoration(color: const Color(0xCBFFFFFF),
                borderRadius: BorderRadius.circular(11)),
              child: Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(pair.$1, size: 19, color: AppColors.purple),
                const SizedBox(width: 6), Text(pair.$2,
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
              ])),
          ]),
        ])),
        if (constraints.maxWidth > 795) ...[
          const SizedBox(width: 16),
          SizedBox(width: constraints.maxWidth * .36,
            child: Image.asset('assets/illustrations/dashboard-devices.webp',
              fit: BoxFit.contain)),
        ],
      ]),
    )),
  );
}
