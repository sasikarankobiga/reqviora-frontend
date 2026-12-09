import 'package:flutter/material.dart';
import '../../../../l10n/language_settings.dart';
import '../../domain/requirement_impact.dart';

class RequirementImpactPanel extends StatefulWidget {
  const RequirementImpactPanel({super.key, required this.snapshot});
  final String snapshot;

  @override
  State<RequirementImpactPanel> createState() => _RequirementImpactPanelState();
}

class _RequirementImpactPanelState extends State<RequirementImpactPanel> {
  late RequirementImpactIndex? index;
  String? selected;

  @override
  void initState() {
    super.initState();
    index = RequirementImpactIndex.fromSnapshot(widget.snapshot);
  }

  @override
  void didUpdateWidget(covariant RequirementImpactPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.snapshot != widget.snapshot) {
      index = RequirementImpactIndex.fromSnapshot(widget.snapshot);
      selected = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = index;
    if (data == null || data.requirements.isEmpty) return const SizedBox.shrink();
    final impact = selected == null ? null : data.forRequirement(selected!);
    String t(String en, String ta) => uiText(context, en, ta);
    return ExpansionTile(
      title: Text(t('Requirement impact review', 'தேவை மாற்றத் தாக்க மதிப்பாய்வு')),
      childrenPadding: const EdgeInsets.all(12),
      expandedCrossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t(
          'Potential impacts derived from this approved revision. Indirect links are not explicit action assignments. No changes are saved.',
          'இந்த அங்கீகரிக்கப்பட்ட பதிப்பிலிருந்து பெறப்பட்ட சாத்தியமான தாக்கங்கள். மறைமுக இணைப்புகள் நேரடி செயல் ஒதுக்கீடுகள் அல்ல. மாற்றங்கள் சேமிக்கப்படாது.',
        )),
        const SizedBox(height: 8),
        DropdownButton<String>(
          key: const ValueKey('requirement-impact-select'),
          isExpanded: true,
          value: selected,
          hint: Text(t('Select confirmed requirement', 'உறுதிசெய்யப்பட்ட தேவையைத் தேர்ந்தெடு')),
          items: [
            for (final entry in data.requirements.entries)
              DropdownMenuItem(
                value: entry.key,
                child: Text(
                  '${entry.key}: ${entry.value}',
                  maxLines: 1, overflow: TextOverflow.ellipsis,
                ),
              ),
          ],
          onChanged: (value) => setState(() => selected = value),
        ),
        if (impact != null) ...[
          for (final row in <(String, List<String>)>[
            (t('Mapped features', 'இணைக்கப்பட்ட அம்சங்கள்'), impact.featureIds),
            (t('Mapped screens', 'இணைக்கப்பட்ட திரைகள்'), impact.screenIds),
            (t('Related components', 'தொடர்புடைய கூறுகள்'), impact.componentIds),
            (t('Potentially affected actions', 'பாதிக்கப்படக்கூடிய செயல்கள்'), impact.actionIds),
            (t('Related routes', 'தொடர்புடைய வழிகள்'), impact.routeIds),
            (t('Direct destinations to review', 'மதிப்பாய்வு செய்ய வேண்டிய நேரடி இலக்குகள்'), impact.destinationIds),
          ])
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: SelectableText(
                '${row.$1} (${row.$2.length}): ${row.$2.isEmpty ? t('None', 'இல்லை') : row.$2.join(', ')}',
              ),
            ),
        ],
      ],
    );
  }
}
