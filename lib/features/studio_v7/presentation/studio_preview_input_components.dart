part of 'studio_ui.dart';

extension _PreviewInputComponents on PreviewPhone {
  Widget _renderInput(
    String type,
    String displayText,
    Map<String, dynamic> properties,
    Color primary,
    Color fg,
    Color bg,
    double radius,
    double compactPadding,
  ) => switch (type) {
    'input' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: EdgeInsets.all(compactPadding),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Color(draft.borderColor)),
      ),
      child: Text(
        displayText.contains('Input') || displayText.contains('input')
            ? 'Type your information...'
            : displayText,
        style: const TextStyle(color: muted, fontSize: 10),
      ),
    ),
    'tabs' => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          studioTag('Overview', tint: primary),
          const SizedBox(width: 6),
          const Text(
            'Activity    Settings',
            style: TextStyle(color: muted, fontSize: 10),
          ),
        ],
      ),
    ),
    'image' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      height: 74,
      decoration: BoxDecoration(
        color: primary.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(child: _assetImage(draft, properties, primary, radius)),
    ),
    'avatar' => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: CircleAvatar(
        backgroundColor: primary.withValues(alpha: .15),
        child: Icon(Icons.person, color: primary),
      ),
    ),
    'checkbox' => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Icon(Icons.check_box_outlined, color: primary, size: 17),
          const SizedBox(width: 6),
          Text('Remember choice', style: TextStyle(color: fg, fontSize: 10)),
        ],
      ),
    ),
    'toggle' => Padding(
      padding: const EdgeInsets.only(bottom: 9),
      child: Row(
        children: [
          Text('Notifications', style: TextStyle(color: fg, fontSize: 10)),
          const Spacer(),
          Icon(Icons.toggle_on, color: primary, size: 28),
        ],
      ),
    ),
    'dropdown' => Container(
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: Color(draft.borderColor)),
      ),
      child: Row(
        children: [
          Text('Select an option', style: TextStyle(color: fg, fontSize: 10)),
          const Spacer(),
          Icon(Icons.keyboard_arrow_down, color: fg, size: 18),
        ],
      ),
    ),
    _ => throw StateError('Unsupported input component'),
  };
}
