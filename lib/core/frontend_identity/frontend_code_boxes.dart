import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Six individually editable, keyboard-accessible code cells.
class FrontendCodeBoxes extends StatefulWidget {
  const FrontendCodeBoxes({super.key, required this.controller});
  final TextEditingController controller;
  @override
  State<FrontendCodeBoxes> createState() => _FrontendCodeBoxesState();
}

class _FrontendCodeBoxesState extends State<FrontendCodeBoxes> {
  final _digits = List.generate(6, (_) => TextEditingController());
  final _focus = List.generate(6, (_) => FocusNode());
  @override
  void dispose() {
    for (final c in _digits) { c.dispose(); }
    for (final f in _focus) { f.dispose(); }
    super.dispose();
  }
  void _sync(int index, String value) {
    if (value.length > 1) {
      final input = value.replaceAll(RegExp('[^0-9]'), '').split('');
      for (int i = 0; i < input.length && index+i < 6; i++) {
        _digits[index+i].text = input[i];
      }
    }
    widget.controller.text = _digits.map((c) => c.text).join();
    if (value.isNotEmpty && index < 5) {
      _focus[index+1].requestFocus();
    } else if (value.isEmpty && index > 0) {
      _focus[index-1].requestFocus();
    }
  }
  @override
  Widget build(BuildContext context) => Row(children: [
    for (int i = 0; i < 6; i++) ...[
      Expanded(child: SizedBox(height: 60,
        child: TextField(
          controller: _digits[i], focusNode: _focus[i],
          autofocus: i == 0, textAlign: TextAlign.center,
          keyboardType: TextInputType.number,
          inputFormatters: [FilteringTextInputFormatter.digitsOnly,
            LengthLimitingTextInputFormatter(6)],
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w800),
          decoration: const InputDecoration(contentPadding: EdgeInsets.zero,
            counterText: '', border: OutlineInputBorder()),
          onChanged: (v) => _sync(i,v),
        ))),
      if (i != 5) const SizedBox(width: 9),
    ],
  ]);
}
