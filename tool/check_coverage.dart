// Fails when line coverage of any layer in coverage/lcov.info is below its minimum.
//
//   flutter test --coverage && dart run tool/check_coverage.dart
//
// Dart rather than CHUNGUS's Python, so the repo needs one toolchain.
import 'dart:io';

const minimumPercentByLayer = {'domain': 95, 'data': 90, 'app': 90, 'ui': 85};

void main(List<String> arguments) {
  final lcovPath = arguments.isEmpty ? 'coverage/lcov.info' : arguments.first;
  final hitAndTotalByLayer = <String, (int, int)>{};
  String? currentLayer;
  for (final line in File(lcovPath).readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      final pathParts = line.substring(3).split('/');
      final isInsideALayer = pathParts.length > 2;
      currentLayer = isInsideALayer ? pathParts[1] : 'root';
    } else if (line.startsWith('DA:') && currentLayer != null) {
      final wasHit = int.parse(line.split(',')[1]) > 0;
      final (hit, total) = hitAndTotalByLayer[currentLayer] ?? (0, 0);
      hitAndTotalByLayer[currentLayer] = (hit + (wasHit ? 1 : 0), total + 1);
    }
  }

  var anyLayerFailed = false;
  for (final layer in hitAndTotalByLayer.keys.toList()..sort()) {
    final (hit, total) = hitAndTotalByLayer[layer]!;
    final percent = 100 * hit / total;
    final minimum = minimumPercentByLayer[layer] ?? 0;
    final meetsMinimum = percent >= minimum;
    anyLayerFailed |= !meetsMinimum;
    stdout.writeln(
      '${meetsMinimum ? 'ok  ' : 'FAIL'} ${layer.padRight(8)} ${percent.toStringAsFixed(1).padLeft(5)}%  (min $minimum%)',
    );
  }
  exitCode = anyLayerFailed ? 1 : 0;
}
