// These arguments are selected by the hook or control xmake invocation itself.
const _reservedOptions = {
  'plat',
  'arch',
  'toolchain',
  'ndk',
  'bin',
  'appledev',
  'mode',
  'kind',
  'keep_symbols',
  'project',
  'file',
  'clean',
  'verbose',
  'yes',
  'root',
  'diagnosis',
  'help',
  'confirm',
  'import',
  'export',
  'menu',
  'q',
  'y',
  'v',
  'D',
  'h',
  'F',
  'P',
  'c',
  'p',
  'a',
  'm',
  'k',
  'o',
};

/// Converts custom project options into deterministic, separate arguments.
List<String> configureArguments(Map<String, Object> options) {
  final keys = options.keys.toList()..sort();
  return [for (final key in keys) _argument(key, options[key]!)];
}

String _argument(String key, Object value) {
  if (!RegExp(r'^[a-zA-Z][a-zA-Z0-9_-]*$').hasMatch(key) ||
      _reservedOptions.contains(key)) {
    throw ArgumentError.value(
      key,
      'configureOptions',
      'Expected a non-reserved xmake project option name',
    );
  }
  final stringValue = switch (value) {
    String v => v,
    bool v => v ? 'y' : 'n',
    int v => v.toString(),
    _ => throw ArgumentError.value(
      value,
      'configureOptions[$key]',
      'Expected a string, boolean, or integer',
    ),
  };
  return '--$key=$stringValue';
}
