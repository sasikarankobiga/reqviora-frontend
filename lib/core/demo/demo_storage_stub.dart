final Map<String, String> _memory = {};
String? demoRead(String key) => _memory[key];
void demoWrite(String key, String value) => _memory[key] = value;
void demoRemove(String key) => _memory.remove(key);
