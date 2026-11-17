import 'dart:io';

import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() async {
  final Directory out = Directory(
    Platform.environment['VISWA_SCREENSHOT_DIR'] ?? 'build/screenshots',
  );
  await integrationDriver(
    onScreenshot: (String name, List<int> bytes, [Map<String, Object?>? args]) async {
      await out.create(recursive: true);
      await File('${out.path}/$name.png').writeAsBytes(bytes);
      return true;
    },
  );
}
