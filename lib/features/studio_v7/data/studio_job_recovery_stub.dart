import 'dart:async';

final _memory = <String, String>{};
Stream<void> watch(String jobKey, String pendingKey) => const Stream.empty();
String? read(String key) => _memory[key];
void write(String key, String value) => _memory[key] = value;
void remove(String key) => _memory.remove(key);

Future<bool?> withLock(String name, Future<void> Function() action) async {
  await action();
  return true;
}
