import 'dart:convert';

import 'package:flutter/services.dart';

const canvasWidth = 375.0;
const canvasHeight = 812.0;
const navigationHeight = 81.0;
const accent = Color(0xff4ebfab);

class DesignCatalog {
  DesignCatalog._(this._screens);

  final Map<String, Map<String, DesignScreen>> _screens;

  static Future<DesignCatalog> load() async {
    final json = jsonDecode(
      await rootBundle.loadString('assets/design/screens.json'),
    ) as Map<String, dynamic>;
    return DesignCatalog._({
      for (final MapEntry(key: id, value: variants) in json.entries)
        id: {
          for (final MapEntry(key: theme, value: page)
              in (variants as Map<String, dynamic>).entries)
            theme: DesignScreen.fromJson(page as Map<String, dynamic>),
        },
    });
  }

  Iterable<String> get keys => _screens.keys;

  DesignScreen screen(String route, bool dark) =>
      _screens[route]![dark ? 'dark' : 'light']!;
}

class DesignScreen {
  DesignScreen.fromJson(Map<String, dynamic> json)
    : pixsoId = json['id'] as String,
      name = json['name'] as String,
      layout = DesignLayer.fromJson(json['layout'] as Map<String, dynamic>),
      actions = [
        for (final row in json['actions'] as List<dynamic>)
          DesignAction.fromJson(row as List<dynamic>),
      ];

  final String pixsoId;
  final String name;
  final DesignLayer layout;
  final List<DesignAction> actions;

  DesignLayer? get navigation =>
      layout.children.where((layer) => layer.tag == 'navigation').firstOrNull;
}

class DesignAction {
  DesignAction.fromJson(List<dynamic> json)
    : key = json[0] as String,
      label = json[1] as String,
      bounds = designRect(json[2] as List<dynamic>);

  final String key;
  final String label;
  final Rect bounds;

  bool get inRail => key.startsWith('program:') && bounds.height == 174;
  bool get inNavigation => key.startsWith('tab:') && bounds.top > 700;
}

class DesignLayer {
  DesignLayer.fromJson(Map<String, dynamic> json)
    : bounds = designRect(json['p'] as List<dynamic>),
      children = [
        for (final child in json['c'] as List<dynamic>? ?? const [])
          DesignLayer.fromJson(child as Map<String, dynamic>),
      ],
      asset = json['a'] as String?,
      tag = json['g'] as String?,
      replacement = json['d'] as String?,
      field = json['v'] as String?,
      text = json['t'] as List<dynamic>?,
      paints = _paintList(json['f']),
      stroke = json['s'] as List<dynamic>?,
      radii = json['r'] as List<dynamic>? ?? const [],
      shadows = json['h'] as List<dynamic>? ?? const [],
      opacity = (json['o'] as num?)?.toDouble() ?? 1,
      clip = json['k'] == 1,
      ellipse = json['e'] == 1;

  final Rect bounds;
  final List<DesignLayer> children;
  final String? asset, tag, replacement, field;
  final List<dynamic>? text, stroke;
  final List<dynamic> paints, radii, shadows;
  final double opacity;
  final bool clip, ellipse;

  static List<dynamic> _paintList(dynamic value) {
    if (value == null) return const [];
    if (value is String ||
        (value is List &&
            value.first is String &&
            (value.first as String).startsWith('GRADIENT_'))) {
      return [value];
    }
    return value as List<dynamic>;
  }
}

Rect designRect(List<dynamic> values) => Rect.fromLTWH(
  designNumber(values[0]),
  designNumber(values[1]),
  designNumber(values[2]),
  designNumber(values[3]),
);

double designNumber(dynamic number) => (number as num).toDouble();

Color designColor(dynamic hex) => Color(int.parse(hex as String, radix: 16));
