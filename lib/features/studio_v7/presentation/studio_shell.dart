import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/auth/auth_session.dart';
import '../../auth/application/auth_providers.dart';
import '../../../core/config/app_config.dart';
import '../../../core/frontend_identity/frontend_identity.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';
import '../../../l10n/language_settings.dart';
import 'studio_stepper_v9.dart';
import 'studio_builder_labels.dart';
import 'studio_project_setup.dart';
import '../../auth/presentation/authenticated_identity.dart';

class StudioShell extends ConsumerWidget {
  const StudioShell({super.key, required this.projectId, required this.title, required this.child, this.step = 0});
  final String projectId;
  final String title;
  final Widget child;
  final int step;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controller = studioFor(projectId);
    return AnimatedBuilder(animation: controller, builder: (context, _) => LayoutBuilder(builder: (context, box) {
      final desktop = box.maxWidth >= 1000;
      final headerWidth = box.maxWidth - (desktop ? 252 : 0);
      String label(String value) => studioBuilderLabel(context, value);
      final compactHeader = headerWidth < 600;
      final savedLabel = label(controller.saving
          ? 'Saving...'
          : controller.serverSaved
              ? (isLocalDemo ? 'Saved on this device' : 'Saved on server')
              : 'Unsaved changes');
      final saveColor = controller.serverSaved
          ? const Color(0xFF078B68)
          : const Color(0xFFAB6E24);
      final saveIcon = controller.serverSaved
          ? (isLocalDemo ? Icons.save_outlined : Icons.cloud_done_outlined)
          : Icons.cloud_off_outlined;
      final canLogout = authSession.authenticated || (isLocalDemo && frontendIdentity.signedIn);
      Future<void> logout() async {
        if (!isLocalDemo) {
          try { await ref.read(authRepositoryProvider).logout(); }
          catch (_) { authSession.signOut(); }
        }
        if (isLocalDemo) frontendIdentity.signOut();
        if (context.mounted) context.go('/login');
      }
      final navigation = _StudioNavigation(projectId: projectId, active: step, controller: controller);
      final content = Column(children: [
        Container(height: 64, padding: EdgeInsets.symmetric(horizontal: compactHeader ? 12 : 26), decoration: const BoxDecoration(color:Colors.white,border:Border(bottom:BorderSide(color:border))), child: Row(children: [
          if (desktop) const Icon(Icons.menu_rounded, color: ink, size: 22),
          if (desktop) const SizedBox(width: 14),
          Expanded(child: Text(uiText(context, 'Builder / Project Studio', 'வடிவமைப்பு / திட்ட மையம்'), maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: ink, fontSize: 16,
              fontWeight: FontWeight.w800))),
          if(headerWidth>=1250) SizedBox(width: 320, height: 40,
            child: TextField(onSubmitted: (_) => context.go('/projects'),
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search, size: 19),
                hintText: label('Search projects, templates, or docs...'),
                contentPadding: const EdgeInsets.symmetric(vertical: 7),
                suffixIcon: const Padding(padding: EdgeInsets.all(10),
                  child: Text('Ctrl + K', style: TextStyle(fontSize: 10,
                    color: muted))),
              )),
          ),
          if(headerWidth>=950) IconButton(tooltip:label('Notifications'),
            onPressed: () => showDialog<void>(context:context, builder:(d) =>
              AlertDialog(title:Text(label('Notifications')),
                content:Text(label('No new notifications on this device.')),
                actions:[TextButton(onPressed:() => Navigator.pop(d),
                  child:Text(label('Close')))])),
            icon:const Icon(Icons.notifications_none_rounded)),
          if(headerWidth>=950) IconButton(tooltip:label('Help & Docs'),
            onPressed: () => context.go('/policies'),
            icon:const Icon(Icons.help_outline_rounded)),
          if (headerWidth >= 740) ...[
            if (controller.saving)
              const SizedBox(width: 16, height: 16,
                child: CircularProgressIndicator(strokeWidth: 2)),
            const SizedBox(width: 8),
            Semantics(liveRegion: true,
              child: studioTag(savedLabel, tint: saveColor, icon: saveIcon)),
          ] else
            Semantics(
              liveRegion: true,
              child: Tooltip(
                message: savedLabel,
                child: SizedBox(
                  key: const ValueKey('compact-studio-save-status'),
                  width: 24, height: 24,
                  child: Center(
                    child: controller.saving
                        ? const SizedBox(width: 16, height: 16,
                            child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(saveIcon, color: saveColor, size: 20),
                  ),
                ),
              ),
            ),
          SizedBox(width: compactHeader ? 4 : 14),
          IconButton(tooltip:label('Project settings'),onPressed:()=>context.go('/projects/$projectId/studio/settings'),icon:const Icon(Icons.settings_outlined,color:muted)),
          if (desktop) const LanguageSwitcher(),
          const AuthenticatedAvatar(radius: 16),
          const SizedBox(width: 8),
          if (headerWidth < 950)
            IconButton(tooltip: label('Logout'), onPressed: canLogout ? logout : null,
              icon: const Icon(Icons.logout, size: 20))
          else
            TextButton.icon(onPressed: canLogout ? logout : null,
              icon: const Icon(Icons.logout, size: 17), label: Text(label('Logout'))),
        ])),
        if(step>=1 && step<=8) StudioStepperV9(
          projectId:projectId,step:step,draft:controller.draft),
        if (step >= 1 && step <= 8 &&
            controller.draft.legacyStageBeforeMigration != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(23, 10, 23, 0),
            child: Semantics(
              liveRegion: true,
              child: studioCard(
                color: const Color(0xFFF5F0FF),
                child: Row(children: [
                  const Icon(Icons.info_outline, color: violet),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(uiText(context,
                      'Legacy draft: previous stage ${controller.draft.legacyStageBeforeMigration} maps to stage ${controller.draft.legacyStageAfterMigration} in the eight-stage builder. Review your saved content and continue. The existing review section is retained.',
                      'பழைய வரைவு: முந்தைய படி ${controller.draft.legacyStageBeforeMigration}, எட்டு படி வடிவமைப்பில் படி ${controller.draft.legacyStageAfterMigration} ஆக மாற்றப்பட்டுள்ளது. சேமித்த உள்ளடக்கத்தைச் சரிபார்த்து தொடரவும். முந்தைய மதிப்பாய்வுப் பகுதி தக்கவைக்கப்பட்டுள்ளது.'),
                      style: const TextStyle(fontSize: 12, color: ink)),
                  ),
                ]),
              ),
            ),
          ),
        Expanded(child: step>=3 && step<=6 && box.maxWidth>=1360
          ? Padding(padding:const EdgeInsets.fromLTRB(23,16,23,16),child:Column(children:[
              if(controller.error!=null)Text(controller.error!,style:const TextStyle(color:Colors.redAccent,fontSize:12)),
              Expanded(child:child),
            ]))
          : SingleChildScrollView(padding: const EdgeInsets.fromLTRB(23,24,23,34), child: Align(alignment:Alignment.topCenter,child:ConstrainedBox(constraints: const BoxConstraints(maxWidth:1470),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
          if(controller.error!=null) Padding(padding:const EdgeInsets.only(bottom:14),child:studioCard(color:const Color(0xFFFFF8EE),child:Row(children:[const Icon(Icons.info_outline,color:Color(0xFFAE6A20)),const SizedBox(width:10),Expanded(child:Text(controller.error!,style:const TextStyle(color:Color(0xFF85501F),fontSize:12)))]))),
          child,
        ]))))),
      ]);
      return Scaffold(
        backgroundColor:canvas,
        drawer:desktop?null:Drawer(width:266,child:navigation),
        appBar:desktop?null:AppBar(title:const Text('reqviora',style:TextStyle(color:ink,fontWeight:FontWeight.w900)),backgroundColor:Colors.white,actions:const [LanguageSwitcher(),SizedBox(width:8)]),
        body:SafeArea(child:Row(children:[if(desktop)SizedBox(width:252,child:navigation),Expanded(child:content)])),
      );
    }));
  }
}

class _StudioNavigation extends ConsumerWidget {
  const _StudioNavigation({required this.projectId,
    required this.active, required this.controller});
  final String projectId;
  final int active;
  final StudioController controller;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    String label(String value) => studioBuilderLabel(context, value);
    Widget item(IconData icon, String title, String url, bool selected,
        {String? subtitle}) => Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Material(color: selected ? const Color(0xFF7D3FE7) : Colors.transparent,
        borderRadius: BorderRadius.circular(13),
        child: ListTile(
          visualDensity: VisualDensity.compact,
          leading: Icon(icon, color: Colors.white, size: 20),
          title: Text(label(title), style: const TextStyle(color: Colors.white,
            fontWeight: FontWeight.w700, fontSize: 13)),
          subtitle: subtitle == null ? null : Text(label(subtitle),
            style: const TextStyle(color: Color(0xFFD8C9F6), fontSize: 10)),
          trailing: selected ? const Icon(Icons.chevron_right_rounded,
            size: 17, color: Colors.white) : null,
          onTap: () {
            if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
              Navigator.pop(context);
            }
            context.go(url);
          },
        ),
      ),
    );
    return Container(
      decoration: const BoxDecoration(gradient: LinearGradient(
        colors: [Color(0xFF20204D), Color(0xFF2B205F), Color(0xFF4D2685)],
        begin: Alignment.topLeft, end: Alignment.bottomRight)),
      padding: const EdgeInsets.fromLTRB(16, 28, 16, 17),
      child: ListView(children: [
        Row(children: [
          ColorFiltered(colorFilter: const ColorFilter.mode(
            Colors.white, BlendMode.srcIn),
            child: Image.asset('assets/logos/reqviora-v8-mark.png',
              width: 38, height: 38)),
          const SizedBox(width: 10),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('REQVIORA', style: TextStyle(color: Colors.white,
                fontSize: 19, fontWeight: FontWeight.w900)),
              Text('SECOND BRAIN PROJECT', style: TextStyle(
                color: Color(0xFFD0C2F1), fontSize: 7.6, letterSpacing: 1.2)),
            ])),
        ]),
        const SizedBox(height: 30),
        InkWell(onTap: () => context.go('/projects'),
          borderRadius: BorderRadius.circular(13),
          child: Container(padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(color: const Color(0x332D236C),
              border: Border.all(color: const Color(0x668B78C0)),
              borderRadius: BorderRadius.circular(13)),
            child: Row(children: [
              logoPreview(controller.draft, size: 34),
              const SizedBox(width: 8),
              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(controller.draft.name,
                    maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w800, fontSize: 12)),
                  const SizedBox(height: 2),
                  Text(controller.draft.target,
                    style: const TextStyle(color: Color(0xFFDACFF4), fontSize: 10)),
                ])),
              const Icon(Icons.keyboard_arrow_down, color: Colors.white, size: 18),
            ]),
          )),
        const SizedBox(height: 22),
        item(Icons.folder_outlined, 'My Projects', '/projects', false),
        item(Icons.dashboard_customize_outlined, 'Templates', '/projects', false),
        item(Icons.description_outlined, 'Input Studio',
          '/projects/$projectId/studio/input', active == 0),
        item(Icons.auto_fix_high_outlined, 'Builder / Project Studio',
          '/projects/$projectId/studio/1', active >= 1 && active <= 8,
          subtitle: '8 guided steps'),
        if (active >= 1 && active <= 8)
          for (var i = 1; i <= studioSteps.length; i++)
            item(Icons.chevron_right, '$i. ${studioStepLabel(context, i)}',
              '/projects/$projectId/studio/$i', active == i),
        const SizedBox(height: 11),
        const Divider(color: Color(0xFF69538E)),
        item(Icons.settings_outlined, 'Settings',
          '/projects/$projectId/studio/settings', active == 9),
        const SizedBox(height: 11),
        Container(padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: const LinearGradient(colors: [Color(0xFF443087), Color(0xFF322768)]),
            border: Border.all(color: const Color(0xFF7053B2)),
            borderRadius: BorderRadius.circular(16)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Center(child: Container(width: 75, height: 75,
              decoration: BoxDecoration(color: const Color(0x444C28CE),
                borderRadius: BorderRadius.circular(24)),
              child: Image.asset('assets/illustrations/reqviora-idea-bulb.webp',
                fit:BoxFit.cover))),
            const SizedBox(height: 13),
            Text(label('Turn your idea into a complete UI/UX blueprint'),
              style: const TextStyle(color: Colors.white,
                fontSize: 13, fontWeight: FontWeight.w800, height: 1.35)),
            const SizedBox(height: 14),
            SizedBox(width: double.infinity,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(backgroundColor: const Color(0xFFE7D9FF),
                  foregroundColor: const Color(0xFF5030AA)),
                onPressed: () => openStudioProjectDialog(context,ref),
                icon: const Icon(Icons.add), label: Text(label('Create Project')))),
          ])),
      ]),
    );
  }
}
