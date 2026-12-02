import 'package:flutter/material.dart';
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
        title: const Text('REQVIORA · Admin UI Preview'),
        actions: [
          TextButton.icon(
            onPressed: () => context.go('/projects'),
            icon: const Icon(Icons.arrow_back),
            label: const Text('User workspace'),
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
              const Padding(
                padding: EdgeInsets.fromLTRB(12, 10, 12, 16),
                child: Text('ADMINISTRATION', style: TextStyle(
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
                    title: Text(_sections[i].$1, style: TextStyle(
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
              studioTag('LOCAL UI PREVIEW ONLY', icon: Icons.visibility_outlined),
              const SizedBox(height: 12),
              heading(_sections[selected].$1,
                subtitle: 'Administrative layout example. No real user, payment, project or security records are loaded.'),
              const SizedBox(height: 18),
              studioCard(
                color: const Color(0xFFFFFAED),
                child: const Row(children: [
                  Icon(Icons.lock_outline, color: Color(0xFFAA7826)),
                  SizedBox(width: 12),
                  Expanded(child: Text(
                    'Admin features are a visual preview only. Real /admin access requires server-side admin role authorization and MFA. No actions or private records are available in this mode.',
                    style: TextStyle(fontSize: 12, color: Color(0xFF7A5A21), height: 1.5),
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
                  heading('Operational overview', subtitle: 'Connect an authorized backend to display real metrics.'),
                  const SizedBox(height: 18),
                  const _DemoRow('Database status', 'Not connected'),
                  const _DemoRow('Authentication', 'Frontend only'),
                  const _DemoRow('AI processing', 'Unavailable'),
                  const _DemoRow('Payments', 'Unavailable'),
                ])),
              ] else ...[
                studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  heading('${_sections[selected].$1} workspace',
                    subtitle: 'Designed administrator tools and safe empty state'),
                  const SizedBox(height: 20),
                  TextField(enabled: false, decoration: InputDecoration(
                    hintText: 'Search ${_sections[selected].$1.toLowerCase()} (requires API)',
                    prefixIcon: const Icon(Icons.search),
                  )),
                  const SizedBox(height: 35),
                  const Center(child: Column(children: [
                    Icon(Icons.cloud_off_outlined, size: 42, color: muted),
                    SizedBox(height: 10),
                    Text('Administrative data requires a connected server', style: TextStyle(
                      fontSize: 14, color: ink, fontWeight: FontWeight.w800,
                    )),
                    SizedBox(height: 6),
                    Text('Connect an authorized server to enable these features.',
                      style: TextStyle(fontSize: 12, color: muted)),
                  ])),
                  const SizedBox(height: 28),
                  const Align(alignment: Alignment.centerRight,
                    child: OutlinedButton(onPressed: null, child: Text('Action unavailable'))),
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
                child: ChoiceChip(label: Text(_sections[i].$1), selected: i == selected,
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
      Text(label, style: const TextStyle(color: muted, fontSize: 11)),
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
      Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, color: ink))),
      studioTag(value, icon: Icons.info_outline),
    ]),
  );
}
