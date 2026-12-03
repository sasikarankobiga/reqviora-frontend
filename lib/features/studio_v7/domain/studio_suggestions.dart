import 'studio_models.dart';

/// Local, explainable keyword rules; never represented as generated AI output.
/// Confirmed screens/features are not overwritten by suggestions.
List<String> suggestScreensForDraft(StudioDraft draft) {
  final value = '${draft.name} ${draft.category} ${draft.idea}'.toLowerCase();
  final items = <String>[
    ...(suggestions[draft.category] ?? suggestions['Other']!),
  ];
  final evidence = <String,List<String>>{
    'booking appointment schedule reservation': ['Availability','Booking','Booking confirmation','My bookings'],
    'library books borrow loans': ['Search items','Item details','My requests','Approval queue'],
    'student learn courses school lessons': ['Learning dashboard','Courses','Lessons','Progress'],
    'food menu restaurant orders': ['Menu','Item details','Cart','Track order'],
    'product store shop cart checkout': ['Product catalog','Product details','Cart','Checkout'],
    'team employee staff approve': ['Team dashboard','Members','Review requests'],
    'chat discussion message group': ['Conversations','Messages','Group details'],
    'report analytics metrics': ['Analytics','Reports'],
    'payment invoice bill': ['Invoices','Payments'],
    'profile settings account': ['Profile','Settings'],
  };
  for(final entry in evidence.entries) {
    if(entry.key.split(' ').any(value.contains)) items.addAll(entry.value);
  }
  return items.toSet().toList();
}

List<String> suggestFeaturesForDraft(StudioDraft d,String screen) {
  final basics = suggestFeatures(d.category,screen);
  final context = '${d.idea} ${d.name} $screen'.toLowerCase();
  final features = <String>[...basics];
  if(context.contains('approve') || context.contains('approval')) {
    if(screen.toLowerCase().contains('request')) features.add('Approval status');
  }
  if(context.contains('search')) {
    if(!features.any((s)=>s.toLowerCase().contains('search'))) features.add('Search action');
  }
  if(context.contains('role') || context.contains('permission')) features.add('Role-aware controls');
  if(context.contains('notification') || context.contains('remind')) features.add('Notification status');
  return features.toSet().toList();
}

List<String> audienceSuggestions(StudioDraft d) {
  final text = '${d.name} ${d.category} ${d.idea}'.toLowerCase();
  final result = <String>[];
  final groups = <String,List<String>>{
    'Education': ['Students','Teachers','Parents','School administrators'],
    'E-commerce': ['Customers','Store owners','Order managers'],
    'Healthcare': ['Patients','Clinicians','Care coordinators'],
    'Food & Beverage': ['Customers','Restaurant staff','Delivery partners'],
    'Finance': ['Account holders','Finance teams','Auditors'],
    'Travel & Tourism': ['Travelers','Tour guides','Operators'],
    'Productivity': ['Individuals','Project managers','Team members'],
    'Business / SaaS': ['Workspace owners','Editors','Viewers'],
  };
  result.addAll(groups[d.category] ?? ['End users','Project owners','Administrators']);
  if(text.contains('student')) result.add('Students');
  if(text.contains('teacher')) result.add('Teachers');
  if(text.contains('librar')) result.add('Librarians');
  if(text.contains('booking')) result.add('People making bookings');
  if(text.contains('small business')) result.add('Small business owners');
  if(text.contains('customer')) result.add('Customers');
  return result.toSet().toList();
}

const templateDescriptions = <String,String>{
 'Starter': 'Essential screens and features required for the primary workflow.',
 'Standard': 'Core screens and features required for regular application functionality.',
 'Complete': 'Comprehensive screens, features, roles and extended workflows.',
};
