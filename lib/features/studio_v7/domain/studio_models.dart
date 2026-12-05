import '../../../core/business_reference.dart';

/// REQVIORA V8 - owner-editable project design specification.
/// UI-only design target. Backend projects are deliberately not created here.
part 'studio_model_catalogue.dart';

class StudioScreen {
  StudioScreen({required this.id, required this.name, List<String>? features, List<String>? elements, Map<String, Map<String, dynamic>>? properties, this.generated = false})
      : features = features ?? <String>[],
        elements = elements ?? <String>['Header', 'Search', 'Card', 'Button'],
        properties = properties ?? <String, Map<String, dynamic>>{};
  String id;
  String name;
  List<String> features;
  List<String> elements;
  Map<String, Map<String, dynamic>> properties;
  bool generated;
  factory StudioScreen.fromJson(Map<String, dynamic> v) => StudioScreen(
    id: '${v['id'] ?? ''}', name: '${v['name'] ?? 'Screen'}',
    features: (v['features'] as List? ?? []).map((e) => '$e').toList(),
    elements: (v['elements'] as List? ?? []).map((e) => '$e').toList(),
    generated: v['generated'] == true,
    properties: (v['properties'] is Map ? Map<String, dynamic>.from(v['properties'] as Map) : <String,dynamic>{}).map((k, val) => MapEntry(k, val is Map ? Map<String, dynamic>.from(val) : <String,dynamic>{})),
  );
  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'features': features, 'elements': elements, 'properties': properties, 'generated': generated};
}

class StudioRule {
  StudioRule({required this.screenId, required this.source, this.action = 'Navigate', this.target = '', this.message = ''});
  String screenId;
  String source;
  String action;
  String target;
  String message;
  factory StudioRule.fromJson(Map<String, dynamic> v) => StudioRule(
    screenId: '${v['screenId'] ?? ''}', source: '${v['source'] ?? ''}',
    action: '${v['action'] ?? 'Navigate'}', target: '${v['target'] ?? ''}', message: '${v['message'] ?? ''}',
  );
  Map<String, dynamic> toJson() => {'screenId': screenId, 'source': source, 'action': action, 'target': target, 'message': message};
}

class StudioDraft {
  String name = 'Untitled project';
  String category = 'Education';
  String target = 'Mobile';
  final List<String> targets = ['Mobile'];
  String webStack = 'Default (recommended)';
  String audience = '';
  final List<String> audiences = [];
  String selectedScreenId = '';
  String previewDevice = 'Mobile';
  // Auto retains the original preview behavior for existing drafts.
  String navigationPlacement = 'Auto';
  String previewState = 'Default';
  String aiPrompt = '';
  final List<Map<String, String>> aiSuggestions = [];
  final List<Map<String, String>> stitchDesigns = [];
  double headingFontSize = 18;
  double bodyFontSize = 12;
  String fontWeight = 'Regular';
  String textAlign = 'Left';
  double lineSpacing = 1.35;
  String idea = '';
  String purpose = 'UI/UX Design';
  String? logoData;
  final List<String> sourceNames = [];
  final Map<String, String> documentIds = {};
  final Map<String, String> documentReferences = {};
  String palette = 'Violet Bloom';
  String font = 'Roboto';
  String logoPreset = 'Layers';
  String iconPreset = 'Spark';
  String density = 'Comfortable';
  String surface = 'Rounded';
  bool dark = false;
  int primaryColor = 0xFF7661ED;
  int accentColor = 0xFFB8A7FF;
  int backgroundColor = 0xFFF7F5FF;
  int? surfaceColor;
  int? textColor;
  int borderColor=0xFFE5E3F1;
  bool gradientEnabled=false;
  int gradientEnd=0xFFB8A7FF;
  double gradientAngle=90;
  final Map<String,List<double>> framePositions={};
  final Map<String,Map<String,String>> customPacks={};
  final Map<String,String> sourceTexts={};
  String voiceTranscript=''; String? typedBrief; final Map<String,String> screenStates={};
  String componentPack = 'Aurora';
  final Map<String, String> overrides = {};
  final List<Map<String, String>> assets = [];
  bool snapToGrid = true;
  bool showCanvasGuides = true;
  bool compactEditor = false;
  final List<StudioScreen> screens = [];
  final List<StudioRule> rules = [];
  final List<Map<String, dynamic>> revisions = [];
  int highestStep = 1;
  int reviewSection = 0;
  bool screenSuggestionsShown = false;
  bool approved = false;
  int revision = 0;
  String lastSavedAt = '';

  Map<String, dynamic> toJson() => {
    'schemaVersion': 'studio-v8.2', 'name': name, 'category': category,
    'target': target, 'targets': targets, 'webStack': webStack, 'audience': audience, 'audiences': audiences,
    'selectedScreenId': selectedScreenId, 'previewDevice': previewDevice,
    'navigationPlacement': navigationPlacement,
    'previewState': previewState, 'aiPrompt': aiPrompt, 'aiSuggestions': aiSuggestions,
    'stitchDesigns': stitchDesigns.take(40).toList(),
    'headingFontSize': headingFontSize, 'bodyFontSize': bodyFontSize,
    'fontWeight': fontWeight, 'textAlign': textAlign, 'lineSpacing': lineSpacing,
    'idea': idea,
    'purpose': purpose, 'logoData': logoData, 'sourceNames': sourceNames, 'documentIds': documentIds, 'documentReferences': documentReferences, 'palette': palette,
    'font': font, 'logoPreset': logoPreset, 'iconPreset': iconPreset, 'density': density, 'surface': surface, 'dark': dark,
    'primaryColor': primaryColor, 'accentColor': accentColor, 'backgroundColor': backgroundColor,
    'surfaceColor':surfaceColor,'textColor':textColor,'borderColor':borderColor,'gradientEnabled':gradientEnabled,'gradientEnd':gradientEnd,'gradientAngle':gradientAngle,
    'framePositions':framePositions,'customPacks':customPacks,'sourceTexts':sourceTexts,'voiceTranscript':voiceTranscript,'typedBrief':typedBrief,'screenStates':screenStates,
    'componentPack': componentPack, 'overrides': overrides, 'assets': assets,
    'snapToGrid': snapToGrid, 'showCanvasGuides': showCanvasGuides, 'compactEditor': compactEditor,
    'screens': screens.map((e) => e.toJson()).toList(),
    'rules': rules.map((e) => e.toJson()).toList(),
    'highestStep': highestStep, 'reviewSection': reviewSection,
    'screenSuggestionsShown': screenSuggestionsShown,
    'approved': approved, 'revision': revision, 'lastSavedAt': lastSavedAt,
    'revisions': revisions.take(20).toList(),
  };

  static StudioDraft fromJson(Map<String, dynamic> json) {
    final m = StudioDraft();
    m.name = '${json['name'] ?? m.name}';
    m.category = '${json['category'] ?? m.category}';
    m.target = '${json['target'] ?? m.target}';
    m.targets.clear();
    if(json['targets'] is List) {
      m.targets.addAll(
      (json['targets'] as List).map((v) => '$v')
        .where((v) => ['Mobile','Web','Desktop'].contains(v)));
    }
    if(m.targets.isEmpty) m.targets.add(m.target);
    m.webStack = '${json['webStack'] ?? m.webStack}';
    m.audience = '${json['audience'] ?? ''}';
    if (json['audiences'] is List) m.audiences.addAll((json['audiences'] as List).map((e)=>'$e'));
    if (m.audiences.isEmpty && m.audience.trim().isNotEmpty) {
      m.audiences.addAll(m.audience.split(',').map((s)=>s.trim()).where((s)=>s.isNotEmpty));
    }
    m.selectedScreenId = '${json['selectedScreenId'] ?? ''}';
    m.previewDevice = '${json['previewDevice'] ?? m.previewDevice}';
    final placement = json['navigationPlacement'];
    if (const ['Auto', 'Bottom', 'Top', 'Sidebar', 'None'].contains(placement)) {
      m.navigationPlacement = placement as String;
    }
    m.previewState = '${json['previewState'] ?? m.previewState}';
    m.aiPrompt = '${json['aiPrompt'] ?? ''}';
    if(json['aiSuggestions'] is List) {
      for(final entry in json['aiSuggestions'] as List) {
        if(entry is Map) m.aiSuggestions.add(entry.map((k,v)=>MapEntry('$k','$v')));
      }
    }
    if (json['stitchDesigns'] is List) {
      for (final entry in (json['stitchDesigns'] as List).take(40)) {
        if (entry is Map && entry['designRef'] is String &&
            (entry['designRef'] as String).isNotEmpty &&
            (entry['designRef'] as String).length <= 2048 &&
            entry['name'] is String &&
            !m.stitchDesigns.any((item) => item['designRef'] == entry['designRef'])) {
          m.stitchDesigns.add({
            'designRef': entry['designRef'] as String,
            'name': entry['name'] as String,
          });
        }
      }
    }
    m.headingFontSize = (json['headingFontSize'] as num?)?.toDouble() ?? 18;
    m.bodyFontSize = (json['bodyFontSize'] as num?)?.toDouble() ?? 12;
    m.fontWeight = '${json['fontWeight'] ?? 'Regular'}';
    m.textAlign = '${json['textAlign'] ?? 'Left'}';
    m.lineSpacing = (json['lineSpacing'] as num?)?.toDouble() ?? 1.35;
    m.idea = '${json['idea'] ?? ''}';
    m.purpose = '${json['purpose'] ?? m.purpose}';
    m.logoData = json['logoData']?.toString();
    if (json['sourceNames'] is List) m.sourceNames.addAll((json['sourceNames'] as List).map((e) => '$e'));
    if (json['documentIds'] case Map ids) {
      for (final entry in ids.entries) {
        if (entry.key is String && entry.value is String) {
          m.documentIds[entry.key as String] = entry.value as String;
        }
      }
    }
    if (json['documentReferences'] case Map references) {
      for (final entry in references.entries) {
        final name = entry.key;
        final reference = readBusinessReference(entry.value, 'DOC');
        if (name is String &&
            m.sourceNames.contains(name) &&
            m.documentIds.containsKey(name) &&
            reference != null) {
          m.documentReferences[name] = reference;
        }
      }
    }
    m.palette = '${json['palette'] ?? m.palette}';
    m.font = '${json['font'] ?? m.font}';
    m.logoPreset = '${json['logoPreset'] ?? m.logoPreset}';
    m.iconPreset = '${json['iconPreset'] ?? m.iconPreset}';
    m.density = '${json['density'] ?? m.density}';
    m.surface = '${json['surface'] ?? m.surface}';
    m.dark = json['dark'] == true;
    m.primaryColor = (json['primaryColor'] as num?)?.toInt() ?? m.primaryColor;
    m.accentColor = (json['accentColor'] as num?)?.toInt() ?? m.accentColor;
    m.backgroundColor = (json['backgroundColor'] as num?)?.toInt() ?? m.backgroundColor;
    m.surfaceColor=(json['surfaceColor'] as num?)?.toInt();
    m.textColor=(json['textColor'] as num?)?.toInt();
    m.borderColor=(json['borderColor'] as num?)?.toInt()??m.borderColor;
    m.gradientEnabled=json['gradientEnabled']==true;
    m.gradientEnd=(json['gradientEnd'] as num?)?.toInt()??m.gradientEnd;
    m.gradientAngle=(json['gradientAngle'] as num?)?.toDouble()??90;
    if(json['framePositions'] is Map)for(final e in (json['framePositions'] as Map).entries){if(e.value is List && (e.value as List).length==2)m.framePositions['${e.key}']=(e.value as List).map((v)=>(v as num).toDouble()).toList();}
    if(json['customPacks'] is Map)for(final e in (json['customPacks'] as Map).entries){if(e.value is Map)m.customPacks['${e.key}']=(e.value as Map).map((k,v)=>MapEntry('$k','$v'));}
    if(json['sourceTexts'] is Map)m.sourceTexts.addAll((json['sourceTexts'] as Map).map((k,v)=>MapEntry('$k','$v')));
    m.voiceTranscript='${json['voiceTranscript']??''}';m.typedBrief=json['typedBrief']?.toString();if(json['screenStates'] is Map)m.screenStates.addAll((json['screenStates'] as Map).map((k,v)=>MapEntry('$k','$v')));
    m.componentPack = '${json['componentPack'] ?? m.componentPack}';
    if (json['overrides'] is Map) m.overrides.addAll((json['overrides'] as Map).map((k,v) => MapEntry('$k','$v')));
    if (json['assets'] is List) {
      for (final asset in (json['assets'] as List).take(10)) {
        if (asset is Map && asset['data'] is String && asset['name'] is String) {
          m.assets.add({'name': asset['name'].toString(), 'data': asset['data'].toString()});
        }
      }
    }
    m.snapToGrid = json['snapToGrid'] != false;
    m.showCanvasGuides = json['showCanvasGuides'] != false;
    m.compactEditor = json['compactEditor'] == true;
    if (json['screens'] is List) {
      for (final s in json['screens'] as List) {
        if (s is Map) m.screens.add(StudioScreen.fromJson(Map<String, dynamic>.from(s)));
      }
    }
    if (json['rules'] is List) {
      for (final r in json['rules'] as List) {
        if (r is Map) m.rules.add(StudioRule.fromJson(Map<String, dynamic>.from(r)));
      }
    }
    final oldStep=(json['highestStep'] as num?)?.toInt()??1;
    m.highestStep=(json['schemaVersion']=='studio-v8.0' && oldStep>=3 ? oldStep+1 : oldStep).clamp(1,8).toInt();
    m.reviewSection = ((json['reviewSection'] as num?)?.toInt() ?? 0).clamp(0,5).toInt();
    m.screenSuggestionsShown = json['screenSuggestionsShown'] == true || m.screens.isNotEmpty;
    m.approved = json['approved'] == true;
    m.revision = (json['revision'] as num?)?.toInt() ?? 0;
    if (json['revisions'] is List) {
      for (final item in (json['revisions'] as List).take(20)) {
        if (item is Map) m.revisions.add(Map<String, dynamic>.from(item));
      }
    }
    if(m.audiences.isNotEmpty) m.audience=m.audiences.join(', ');
    m.lastSavedAt = '${json['lastSavedAt'] ?? ''}';
    return m;
  }

  List<String> validate() {
    final issues = <String>[];
    if (name.trim().length < 2) issues.add('Project name must contain at least two characters.');
    if (idea.trim().isEmpty) issues.add('Input Studio description is missing.');
    if (audiences.isEmpty && audience.trim().isEmpty) issues.add('Define the target audience.');
    if (screens.isEmpty) issues.add('Select at least one screen.');
    if (screens.any((s) => s.features.isEmpty)) issues.add('Every screen needs at least one confirmed feature.');
    if (screens.any((s) => s.elements.isEmpty)) issues.add('Every screen needs at least one UI component.');
    if (screens.length > 1 && rules.isEmpty) issues.add('Define at least one interaction between screens.');
    final ids = screens.map((e) => e.id).toSet();
    final routeKeys=<String>{};
    for (final r in rules) {
      if(!routeKeys.add('${r.screenId}|${r.source}|${r.action=='Navigate'?'route':'behavior'}'))issues.add('Duplicate or conflicting action for ${r.source}.');
      if (!ids.contains(r.screenId)) issues.add('Interaction has a missing source screen.');
      if (r.action == 'Navigate' && !ids.contains(r.target)) issues.add('Navigation target is missing for ${r.source}.');
      if (r.action == 'Popup' && r.message.trim().isEmpty) issues.add('Popup text is missing for ${r.source}.');
    }
    return issues.toSet().toList();
  }

  String get status => approved ? 'Approved local design snapshot' : 'Editable draft';
}
