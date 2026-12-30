import 'dart:convert';
import 'dart:io';

/// Repoint this checkout only. Nothing is written to the MNG host.
void main(List<String> args) {
  if (args.length != 1 || !RegExp(r'^N[0-9]+$').hasMatch(args.first)) {
    stderr.writeln(
      'Pass the assigned MNG code as the only argument, starting with N.',
    );
    exitCode = 64;
    return;
  }
  final file = File('iap_config/iap_products.json');
  final catalog = jsonDecode(file.readAsStringSync()) as Map;
  final before = catalog['remoteConfig'] as String;
  final after = 'https://api2.blwsmartware.net/${args.single}.json';
  final config = File('lib/config.dart');
  final src = config.readAsStringSync();
  final prior = Uri.parse(before);
  final old = File(
    'iap_config/${before.isEmpty ? 'unassigned.json' : prior.pathSegments.last}',
  );
  final next = File('iap_config/${args.single}.json');
  if ((before.isNotEmpty &&
          (prior.host != 'api2.blwsmartware.net' ||
              !RegExp(r'^/N[0-9]+\.json$').hasMatch(prior.path))) ||
      !src.contains("const configUrl = '$before';") ||
      !src.contains("const packageName = '${catalog['package']}';") ||
      jsonDecode(old.readAsStringSync())['id'] != catalog['package']) {
    throw StateError(
      'Config and catalog differ. Check the project before changing its endpoint.',
    );
  }
  if (before == after) {
    stdout.writeln('Already using $after');
    return;
  }
  if (next.existsSync()) throw StateError('Target JSON already exists.');
  catalog['remoteConfig'] = after;
  final updated = src.replaceFirst(
    "const configUrl = '$before';",
    "const configUrl = '$after';",
  );
  final encoded = const JsonEncoder.withIndent('  ').convert(catalog);
  final original = file.readAsStringSync();
  old.renameSync(next.path);
  try {
    config.writeAsStringSync(updated);
    file.writeAsStringSync('$encoded\n');
  } catch (_) {
    next.renameSync(old.path);
    config.writeAsStringSync(src);
    file.writeAsStringSync(original);
    rethrow;
  }
  stdout.writeln(
    'Updated local files for ${catalog['app']} to $after. Rebuild before testing.',
  );
}
