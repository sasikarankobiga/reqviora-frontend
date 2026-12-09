import 'package:flutter/material.dart';
import '../../../l10n/language_settings.dart';
import 'package:go_router/go_router.dart';

import 'studio_ui.dart';

/// A strictly non-privileged admin *design preview*. It does not connect to
/// administrative APIs, disclose real account data, or grant admin access.
class StudioAdminPreviewPage extends StatefulWidget {
  const StudioAdminPreviewPage({super.key});

  @override
  State<StudioAdminPreviewPage> createState() => _StudioAdminPreviewPageState();
}

class _StudioAdminPreviewPageState extends State<StudioAdminPreviewPage> {
  int selected = 0;
  static const _sections = <(String, IconData)>[
    ('Overview', Icons.dashboard_outlined),
    ('Users & roles', Icons.people_outline),
    ('Project oversight', Icons.folder_copy_outlined),
    ('Security & audit', Icons.shield_outlined),
    ('AI operations', Icons.auto_awesome_outlined),
    ('Validation & exports', Icons.verified_outlined),
    ('MCP grants', Icons.hub_outlined),
    ('Billing', Icons.credit_card_outlined),
    ('Settings & incidents', Icons.settings_outlined),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: canvas,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(_adminPreviewLabel(context, 'REQVIORA · Admin UI Preview')),
        actions: [
          TextButton.icon(
            onPressed: () => context.go('/projects'),
            icon: const Icon(Icons.arrow_back),
            label: Text(_adminPreviewLabel(context, 'User workspace')),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: LayoutBuilder(builder: (context, constraints) {
        final wide = constraints.maxWidth >= 900;
        final nav = Container(
          width: wide ? 248 : double.infinity,
          color: Colors.white,
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 16),
                child: Text(_adminPreviewLabel(context, 'ADMINISTRATION'), style: const TextStyle(
                  color: muted, fontSize: 11, fontWeight: FontWeight.w800,
                  letterSpacing: 1.1,
                )),
              ),
              for (int i = 0; i < _sections.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: ListTile(
                    dense: true,
                    selected: selected == i,
                    selectedTileColor: const Color(0xFFF0EBFF),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                    leading: Icon(_sections[i].$2, size: 20, color: selected == i ? violet : muted),
                    title: Text(_adminPreviewLabel(context, _sections[i].$1), style: TextStyle(
                      fontSize: 12, fontWeight: selected == i ? FontWeight.w800 : FontWeight.w600,
                    )),
                    onTap: () => setState(() => selected = i),
                  ),
                ),
            ],
          ),
        );
        final content = SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Center(child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1100),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              studioTag(_adminPreviewLabel(context, 'LOCAL UI PREVIEW ONLY'), icon: Icons.visibility_outlined),
              const SizedBox(height: 12),
              heading(_adminPreviewLabel(context, _sections[selected].$1),
                subtitle: _adminPreviewLabel(context, 'Administrative layout example. No real user, payment, project or security records are loaded.')),
              const SizedBox(height: 18),
              studioCard(
                color: const Color(0xFFFFFAED),
                child: Row(children: [
                  const Icon(Icons.lock_outline, color: Color(0xFFAA7826)),
                  const SizedBox(width: 12),
                  Expanded(child: Text(
                    _adminPreviewLabel(context, 'Admin features are a visual preview only. Real /admin access requires server-side admin role authorization and MFA. No actions or private records are available in this mode.'),
                    style: const TextStyle(fontSize: 12, color: Color(0xFF7A5A21), height: 1.5),
                  )),
                ]),
              ),
              const SizedBox(height: 20),
              if (selected == 0) ...[
                Wrap(spacing: 12, runSpacing: 12, children: [
                  _metric('Active users', '—', Icons.people_outline),
                  _metric('Projects', '—', Icons.folder_outlined),
                  _metric('AI jobs', '—', Icons.auto_awesome_outlined),
                  _metric('Pending reviews', '—', Icons.fact_check_outlined),
                ]),
                const SizedBox(height: 20),
                studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  heading(_adminPreviewLabel(context, 'Operational overview'), subtitle: _adminPreviewLabel(context, 'Connect an authorized backend to display real metrics.')),
                  const SizedBox(height: 18),
                  const _DemoRow('Database status', 'Not connected'),
                  const _DemoRow('Authentication', 'Frontend only'),
                  const _DemoRow('AI processing', 'Unavailable'),
                  const _DemoRow('Payments', 'Unavailable'),
                ])),
              ] else ...[
                studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  heading(uiText(context, '${_sections[selected].$1} workspace', '${_adminPreviewLabel(context, _sections[selected].$1)} பணியிடம்'),
                    subtitle: _adminPreviewLabel(context, 'Designed administrator tools and safe empty state')),
                  const SizedBox(height: 20),
                  TextField(enabled: false, decoration: InputDecoration(
                    hintText: uiText(context, 'Search ${_sections[selected].$1.toLowerCase()} (requires API)', '${_adminPreviewLabel(context, _sections[selected].$1)} தேடல் (API தேவை)'),
                    prefixIcon: const Icon(Icons.search),
                  )),
                  const SizedBox(height: 35),
                  Center(child: Column(children: [
                    const Icon(Icons.cloud_off_outlined, size: 42, color: muted),
                    const SizedBox(height: 10),
                    Text(_adminPreviewLabel(context, 'Administrative data requires a connected server'), style: const TextStyle(
                      fontSize: 14, color: ink, fontWeight: FontWeight.w800,
                    )),
                    const SizedBox(height: 6),
                    Text(_adminPreviewLabel(context, 'Connect an authorized server to enable these features.'),
                      style: const TextStyle(fontSize: 12, color: muted)),
                  ])),
                  const SizedBox(height: 28),
                  Align(alignment: Alignment.centerRight,
                    child: OutlinedButton(onPressed: null, child: Text(_adminPreviewLabel(context, 'Action unavailable')))),
                ])),
              ],
            ]),
          )),
        );
        if (wide) {
          return Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          SizedBox(width: 248, child: SingleChildScrollView(child: nav)),
          Expanded(child: content),
        ]);
        }
        return Column(children: [
          SizedBox(height: 130, child: ListView(scrollDirection: Axis.horizontal, children: [
            for (int i = 0; i < _sections.length; i++)
              Padding(padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
                child: ChoiceChip(label: Text(_adminPreviewLabel(context, _sections[i].$1)), selected: i == selected,
                  onSelected: (_) => setState(() => selected = i))),
          ])),
          Expanded(child: content),
        ]);
      }),
    );
  }

  Widget _metric(String label, String value, IconData icon) => SizedBox(
    width: 218,
    child: studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Icon(icon, size: 21, color: violet),
      const SizedBox(height: 14),
      Text(value, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 24, color: ink)),
      Text(_adminPreviewLabel(context, label), style: const TextStyle(color: muted, fontSize: 11)),
    ])),
  );
}

class _DemoRow extends StatelessWidget {
  const _DemoRow(this.label, this.value);
  final String label;
  final String value;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 15),
    child: Row(children: [
      Expanded(child: Text(_adminPreviewLabel(context, label), style: const TextStyle(fontWeight: FontWeight.w700, color: ink))),
      studioTag(_adminPreviewLabel(context, value), icon: Icons.info_outline),
    ]),
  );
}

String _adminPreviewLabel(BuildContext context, String value) =>
    uiText(context, value, _adminPreviewTamil[value] ?? value);

const _adminPreviewTamil = <String, String>{
  'REQVIORA · Admin UI Preview': 'REQVIORA · நிர்வாக முன்னோட்டம்',
  'User workspace': 'பயனர் பணியிடம்',
  'ADMINISTRATION': 'நிர்வாகம்',
  'Overview': 'மேலோட்டம்',
  'Users & roles': 'பயனர்கள் மற்றும் பங்குகள்',
  'Project oversight': 'திட்ட மேற்பார்வை',
  'Security & audit': 'பாதுகாப்பு மற்றும் தணிக்கை',
  'AI operations': 'AI செயல்பாடுகள்',
  'Validation & exports': 'சரிபார்ப்பு மற்றும் ஏற்றுமதி',
  'MCP grants': 'MCP அனுமதிகள்',
  'Billing': 'கட்டணம்',
  'Settings & incidents': 'அமைப்புகள் மற்றும் நிகழ்வுகள்',
  'LOCAL UI PREVIEW ONLY': 'உள்ளூர் UI முன்னோட்டம் மட்டும்',
  'Administrative layout example. No real user, payment, project or security records are loaded.': 'நிர்வாக அமைப்பின் மாதிரி. உண்மையான பயனர், கட்டணம், திட்டம் அல்லது பாதுகாப்புப் பதிவுகள் ஏற்றப்படவில்லை.',
  'Admin features are a visual preview only. Real /admin access requires server-side admin role authorization and MFA. No actions or private records are available in this mode.': 'நிர்வாக அம்சங்கள் காட்சி முன்னோட்டம் மட்டுமே. உண்மையான /admin அணுகலுக்குச் சேவையக நிர்வாக அனுமதியும் பலகாரணி அங்கீகாரமும் தேவை. இந்த முறையில் செயல்களோ தனிப்பட்ட பதிவுகளோ கிடையாது.',
  'Active users': 'செயலில் உள்ள பயனர்கள்',
  'Projects': 'திட்டங்கள்',
  'AI jobs': 'AI பணிகள்',
  'Pending reviews': 'நிலுவை மதிப்பாய்வுகள்',
  'Operational overview': 'செயல்பாட்டு மேலோட்டம்',
  'Connect an authorized backend to display real metrics.': 'உண்மையான அளவீடுகளைக் காட்ட அனுமதிக்கப்பட்ட பின்தளத்தை இணைக்கவும்.',
  'Database status': 'தரவுத்தள நிலை',
  'Not connected': 'இணைக்கப்படவில்லை',
  'Authentication': 'அங்கீகாரம்',
  'Frontend only': 'முன்தளம் மட்டும்',
  'AI processing': 'AI செயலாக்கம்',
  'Unavailable': 'கிடைக்கவில்லை',
  'Payments': 'கட்டணங்கள்',
  'Designed administrator tools and safe empty state': 'நிர்வாகக் கருவிகளின் வடிவமைப்பும் பாதுகாப்பான வெற்று நிலையும்',
  'Administrative data requires a connected server': 'நிர்வாகத் தரவுக்கு இணைக்கப்பட்ட சேவையகம் தேவை',
  'Connect an authorized server to enable these features.': 'இந்த அம்சங்களை இயக்க அனுமதிக்கப்பட்ட சேவையகத்தை இணைக்கவும்.',
  'Action unavailable': 'செயல் கிடைக்கவில்லை',
};
