import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Loads the real fonts (the bundled Inter and the Phosphor icons) so golden
/// images show readable text and icons instead of the default Ahem boxes.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();
  Future<void> load(String family, List<String> assets) async {
    final loader = FontLoader(family);
    for (final a in assets) {
      loader.addFont(rootBundle.load(a));
    }
    await loader.load();
  }

  await load('Inter', [
    for (final w in ['Regular', 'Medium', 'SemiBold', 'Bold', 'ExtraBold']) 'assets/fonts/Inter-$w.ttf',
  ]);
  const phosphor = 'packages/phosphoricons_flutter';
  await load('$phosphor/PhosphorRegular', ['$phosphor/lib/fonts/Phosphor.ttf']);
  await load('$phosphor/PhosphorFill', ['$phosphor/lib/fonts/Phosphor-Fill.ttf']);
  await testMain();
}
