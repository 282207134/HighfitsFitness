import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highfits_fitness/design/catalog.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('all 62 design variants reference bundled layer assets', () async {
    final catalog = await DesignCatalog.load();
    final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
    final files = manifest.listAssets().toSet();
    final ids = <String>{};

    void verifyLayer(DesignLayer layer) {
      expect(layer.bounds.isFinite, isTrue);
      if (layer.asset case final String filename) {
        expect(files, contains('assets/art/$filename'));
      }
      for (final child in layer.children) {
        verifyLayer(child);
      }
    }

    expect(catalog.keys, hasLength(31));
    for (final route in catalog.keys) {
      for (final dark in [false, true]) {
        final screen = catalog.screen(route, dark);
        expect(ids.add(screen.pixsoId), isTrue);
        expect(screen.actions, isNotEmpty);
        verifyLayer(screen.layout);
      }
    }
    expect(ids, hasLength(62));
  });
}
