import 'dart:js_interop';
@JS('reqvioraDictation.supported') external JSBoolean _supported();
@JS('reqvioraDictation.start') external void _start(JSString language,JSFunction text,JSFunction end,JSFunction error);
@JS('reqvioraDictation.stop') external void _stop();
@JS('reqvioraDictation.cancel') external void _cancel();
class StudioDictation {
 bool get supported=>_supported().toDart;
 void start(String language,void Function(String) text,void Function() end,void Function(String) error)=>_start(language.toJS,((JSString s)=>text(s.toDart)).toJS,(()=>end()).toJS,((JSString s)=>error(s.toDart)).toJS);
 void stop()=>_stop();
 void cancel()=>_cancel();
}
