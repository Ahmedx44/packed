import 'dart:io';

import 'package:packed/packed.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await PackedCli().run(arguments);
}
