import 'dart:convert';
import 'dart:developer';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:highfits_fitness/app.dart';
import 'package:highfits_fitness/design/catalog.dart';
import 'package:highfits_fitness/main.dart' show configureDisplay;
import 'package:highfits_fitness/state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDisplay();
  final catalog = await DesignCatalog.load();
  final state = HighfitsState.preview();
  registerExtension('ext.highfits.showScreen', (_, args) async {
    final screen = args['screen'];
    final theme = args['theme'];
    if (!catalog.keys.contains(screen) || !['light', 'dark'].contains(theme)) {
      return ServiceExtensionResponse.error(
        ServiceExtensionResponse.invalidParams,
        'Unknown screen or theme.',
      );
    }
    state.showPreview(screen!, theme == 'dark');
    await SchedulerBinding.instance.endOfFrame;
    return ServiceExtensionResponse.result(
      jsonEncode({'screen': screen, 'theme': theme}),
    );
  });
  runApp(HighfitsApp(catalog: catalog, state: state));
}
