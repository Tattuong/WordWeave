import 'package:flutter_test/flutter_test.dart';
import 'package:app_wordweave/config.dart';
import 'package:app_wordweave/play.dart';

void main() {
  test(
    'live MNG returns a valid purchase flag',
    () async {
      final access = await readFlag(configUrl);
      expect(access, anyOf(Access.ready, Access.disabled));
      // ignore: avoid_print
      print('MNG returned ${access.name}');
    },
    skip: !const bool.fromEnvironment('CHECK_MNG'),
  );
}
