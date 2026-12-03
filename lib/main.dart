// coverage:ignore-file
import 'package:flutter/widgets.dart';

import 'app/services.dart';
import 'ui/app.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(ZhonkaApp(services: await AppServices.production()));
}
