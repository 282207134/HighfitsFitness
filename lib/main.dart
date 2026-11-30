import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'design/catalog.dart';
import 'state.dart';

Future<void> configureDisplay() async {
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDisplay();
  final catalog = await DesignCatalog.load();
  final state = await HighfitsState.load();
  runApp(HighfitsApp(catalog: catalog, state: state));
}
