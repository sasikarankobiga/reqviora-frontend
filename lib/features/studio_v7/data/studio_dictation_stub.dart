class StudioDictation {
 bool get supported=>false;
 void start(String language,void Function(String) text,void Function() end,void Function(String) error){error('Browser dictation unavailable');end();}
 void stop(){}
 void cancel(){}
}
