import 'package:flutter/material.dart';
import '../domain/studio_state.dart';
import 'studio_ui.dart';

class StudioPackLibrary extends StatefulWidget {
  const StudioPackLibrary({super.key, required this.controller});
  final StudioController controller;
  @override
  State<StudioPackLibrary> createState() => _StudioPackLibraryState();
}

class _StudioPackLibraryState extends State<StudioPackLibrary> {
  String? editing;
  String? replacing;
  Map<String, String> pending = {};
  int? editRevision;
  StudioController get controller => widget.controller;
  StudioDraft get d => controller.draft;

  Map<String, String> choices(String name) => Map.of(
    d.customPacks[name] ?? (d.componentPack == name ? d.overrides : <String, String>{}),
  );

  bool get currentEdit => editRevision == controller.localRevision && !d.approved;

  void use(String name) {
    final selected = choices(name);
    controller.change(() {
      d.componentPack = name;
      d.overrides..clear()..addAll(selected);
    });
  }

  void beginEdit(String name) {
    setState(() {
      editing = name;
      replacing = null;
      pending = choices(name);
      editRevision = controller.localRevision;
    });
  }

  void closeEditor() => setState(() {
    editing = null;
    replacing = null;
    pending = {};
    editRevision = null;
  });

  void save({required bool apply}) {
    final name = editing;
    if (name == null || !currentEdit) return;
    final selected = Map<String, String>.of(pending);
    controller.change(() {
      d.customPacks[name] = selected;
      if (apply || d.componentPack == name) {
        d.componentPack = name;
        d.overrides..clear()..addAll(selected);
      }
    });
    closeEditor();
  }

  Future<void> view(String name) async {
    final selected = choices(name);
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('$name design pack'),
        content: SizedBox(width: 720, height: 440,
          child: SingleChildScrollView(child: Wrap(spacing: 10, runSpacing: 10,
            children: [
              for (final kind in componentKinds)
                SizedBox(width: 210, child: studioCard(child: Column(children: [
                  Text(kind),
                  _sample(kind, selected[kind] ?? name, d),
                  Text(selected[kind] ?? name),
                ]))),
            ],
          )),
        ),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close'))],
      ),
    );
  }

  Widget editor(String name) => studioCard(child: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      heading('Edit $name', subtitle: 'Replace only the selected component. Project colors stay unchanged.'),
      const SizedBox(height: 12),
      if (!currentEdit)
        const Text('Draft changed. Cancel and reopen this editor before saving.'),
      Wrap(spacing: 10, runSpacing: 10, children: [
        for (final kind in componentKinds)
          SizedBox(width: 210, child: studioCard(child: Column(children: [
            Text(kind),
            _sample(kind, pending[kind] ?? name, d),
            Text(pending[kind] ?? name),
            OutlinedButton(
              key: ValueKey('replace-$kind'),
              onPressed: currentEdit ? () => setState(() => replacing = kind) : null,
              child: const Text('Replace'),
            ),
          ]))),
      ]),
      if (replacing case final String kind) ...[
        const Divider(height: 30),
        heading('Replace $kind', subtitle: 'Choose a design alternative below. Nothing changes until you save.'),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final alternative in packNames)
            SizedBox(width: 210, child: studioCard(child: Column(children: [
              Text(alternative),
              _sample(kind, alternative, d),
              OutlinedButton(
                key: ValueKey('alternative-$alternative'),
                onPressed: currentEdit ? () => setState(() => pending[kind] = alternative) : null,
                child: Text((pending[kind] ?? name) == alternative ? 'Selected' : 'Choose'),
              ),
            ]))),
        ]),
      ],
      const SizedBox(height: 12),
      Wrap(spacing: 8, runSpacing: 8, children: [
        TextButton(onPressed: closeEditor, child: const Text('Cancel')),
        OutlinedButton(onPressed: currentEdit ? () => save(apply: false) : null,
          child: const Text('Save changes')),
        FilledButton(onPressed: currentEdit ? () => save(apply: true) : null,
          child: const Text('Save & use pack')),
      ]),
    ],
  ));

  Widget _sample(String kind,String pack,StudioDraft d){final color=const Color(0xFF475569),accent=const Color(0xFFCBD5E1);final r=pack=='Neo Brutal'?2.0:pack=='Soft'||pack=='Glass'?22.0:pack=='Minimal'?5.0:10.0;final outlined=pack=='Outline'||pack=='Neo Brutal';final soft=pack=='Pastel'||pack=='Glass';final fg=outlined||soft?color:Colors.white;return Container(height:64,padding:const EdgeInsets.all(8),alignment:Alignment.center,decoration:BoxDecoration(color:Color(d.surfaceColor??0xFFFFFFFF),borderRadius:BorderRadius.circular(r),border:Border.all(color:Color(d.borderColor))),child:switch(kind){
    'Button'=>Container(alignment:Alignment.center,decoration:BoxDecoration(color:outlined?Colors.transparent:soft?accent:color,gradient:pack=='Gradient'?LinearGradient(colors:[color,accent]):null,borderRadius:BorderRadius.circular(r),border:outlined?Border.all(color:color):null),child:Text('Continue',style:TextStyle(color:fg,fontSize:12))),
    'Input'||'Search'||'Dropdown'=>Container(padding:const EdgeInsets.all(8),decoration:BoxDecoration(border:Border.all(color:outlined?color:Color(d.borderColor)),borderRadius:BorderRadius.circular(r),color:soft?accent.withValues(alpha:.2):null),child:Row(children:[Icon(kind=='Search'?Icons.search:kind=='Dropdown'?Icons.expand_more:Icons.edit_outlined,size:16,color:color),const SizedBox(width:5),Expanded(child:Text(kind=='Search'?'Search':kind=='Dropdown'?'Choose option':'Enter value',style:const TextStyle(fontSize:11)))])),
    'Toggle'=>Switch(value:true,onChanged:(_){},activeThumbColor:color),
    'Checkbox'=>Checkbox(value:true,onChanged:(_){},activeColor:color),
    'Avatar'=>CircleAvatar(backgroundColor:accent,child:Icon(Icons.person,color:color)),
    'Navigation'||'Tabs'=>Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,children:[Icon(Icons.home,color:color),Icon(Icons.search,color:accent),Icon(Icons.person_outline,color:color)]),
    'Chart'=>Row(mainAxisAlignment:MainAxisAlignment.spaceEvenly,crossAxisAlignment:CrossAxisAlignment.end,children:[for(final h in [15.0,25.0,35.0,22.0])Container(width:15,height:h,color:color)]),
    _=>Container(padding:const EdgeInsets.all(6),decoration:BoxDecoration(color:soft?accent.withValues(alpha:.3):color.withValues(alpha:.08),borderRadius:BorderRadius.circular(r),border:outlined?Border.all(color:color):null),child:Row(children:[Icon(kind=='Image'?Icons.image_outlined:kind=='Table'?Icons.table_chart_outlined:kind=='Toast'?Icons.check_circle_outline:kind=='Modal'?Icons.web_asset:Icons.widgets_outlined,color:color),const SizedBox(width:8),Expanded(child:Text('$kind sample',style:TextStyle(color:color,fontSize:11)))])),
  });}

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: controller,
    builder: (context, _) => Column(children: [
      studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        heading('Component design packs', subtitle: 'View, Edit or Use a complete design system.'),
        const SizedBox(height: 12),
        LayoutBuilder(builder: (context, b) {
          final cols = b.maxWidth > 850 ? 4 : b.maxWidth > 560 ? 3 : b.maxWidth > 300 ? 2 : 1;
          return Wrap(spacing: 10, runSpacing: 10, children: [
            for (final name in packNames)
              SizedBox(width: (b.maxWidth - (cols - 1) * 10) / cols, child: Column(children: [
                PackCard(name: name, selected: d.componentPack == name,
                  previewColor: const Color(0xFF64748B), onTap: () => view(name)),
                const SizedBox(height: 5),
                Wrap(spacing: 5, runSpacing: 5, children: [
                  OutlinedButton(key: ValueKey('view-$name'),
                    onPressed: () => view(name), child: const Text('View')),
                  OutlinedButton(key: ValueKey('edit-$name'),
                    onPressed: d.approved || editing != null ? null : () => beginEdit(name),
                    child: const Text('Edit')),
                  FilledButton(key: ValueKey('use-$name'),
                    onPressed: d.approved || editing != null ? null : () => use(name),
                    child: Text(d.componentPack == name ? 'Selected' : 'Use')),
                ]),
              ])),
          ]);
        }),
      ])),
      if (editing case final String name) ...[
        const SizedBox(height: 12),
        editor(name),
      ],
      const SizedBox(height: 12),
      studioCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        heading('Navigation placement', subtitle: 'Choose the generated project navigation layout. The live preview shows the selection.'),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final placement in ['Auto', 'Bottom', 'Top', 'Sidebar', 'None'])
            ChoiceChip(key: ValueKey('navigation-$placement'), label: Text(placement),
              selected: d.navigationPlacement == placement,
              onSelected: d.approved || editing != null ? null : (_) => controller.change(() => d.navigationPlacement = placement)),
        ]),
        const Divider(height: 28),
        heading('Layout options'),
        const SizedBox(height: 10),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final x in ['Compact', 'Comfortable', 'Spacious'])
            ChoiceChip(label: Text(x), selected: d.density == x,
              onSelected: d.approved || editing != null ? null : (_) => controller.change(() => d.density = x)),
        ]),
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (final shape in ['Rounded', 'Square', 'Pill'])
            ChoiceChip(label: Text(shape), selected: d.surface == shape,
              onSelected: d.approved || editing != null ? null : (_) => controller.change(() => d.surface = shape)),
        ]),
      ])),
    ]),
  );
}
