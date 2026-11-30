import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'catalog.dart';

class DesignViewport extends StatelessWidget {
  const DesignViewport({
    required this.screen,
    required this.onAction,
    required this.readValue,
    required this.buildField,
    required this.isSelected,
    this.onSwipeUp,
    this.pauseIcon = false,
    super.key,
  });

  final DesignScreen screen;
  final void Function(String) onAction;
  final String? Function(String) readValue;
  final Widget Function(String, String, TextStyle) buildField;
  final bool Function(String) isSelected;
  final VoidCallback? onSwipeUp;
  final bool pauseIcon;

  @override
  Widget build(BuildContext context) {
    final navigation = screen.navigation;
    final parts = screen.layout.children.where((layer) => layer != navigation);
    final background = screen.layout.paints.firstOrNull;
    final color = background is String
        ? designColor(background)
        : Theme.of(context).scaffoldBackgroundColor;
    final keyboardVisible = MediaQuery.viewInsetsOf(context).bottom > 0;
    return ColoredBox(
      color: color,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compactWidth = onSwipeUp == null
              ? 480.0
              : constraints.maxHeight * canvasWidth / canvasHeight;
          final width = math.min(constraints.maxWidth, compactWidth);
          final height = constraints.maxHeight * canvasWidth / width;
          final bodyHeight = math.max(
            0.0,
            height - (navigation == null ? 0.0 : navigationHeight),
          );
          final contentHeight = parts.fold<double>(
            navigation == null ? canvasHeight : canvasHeight - navigationHeight,
            (height, layer) => math.max(height, layer.bounds.bottom),
          );
          final shift = height - canvasHeight;
          final body = SizedBox(
            width: canvasWidth,
            height: math.max(contentHeight, bodyHeight),
            child: Stack(
              clipBehavior: Clip.hardEdge,
              children: [
                for (final layer in parts)
                  if (!(layer.tag == 'keyboard' && keyboardVisible))
                    _positioned(layer, Offset.zero),
                for (final action in screen.actions)
                  if (!action.inNavigation &&
                      !action.inRail &&
                      !(action.key.startsWith('letter:') && keyboardVisible))
                    _hit(action),
              ],
            ),
          );
          return Center(
            child: SizedBox(
              width: width,
              height: constraints.maxHeight,
              child: FittedBox(
                alignment: Alignment.topCenter,
                fit: BoxFit.fill,
                child: SizedBox(
                  width: canvasWidth,
                  height: height,
                  child: Stack(
                    clipBehavior: Clip.hardEdge,
                    children: [
                      Positioned(
                        width: canvasWidth,
                        height: bodyHeight,
                        child: onSwipeUp == null
                            ? SingleChildScrollView(
                                keyboardDismissBehavior:
                                    ScrollViewKeyboardDismissBehavior.onDrag,
                                child: body,
                              )
                            : GestureDetector(
                                onVerticalDragEnd: (event) {
                                  if ((event.primaryVelocity ?? 0) < -100) {
                                    onSwipeUp?.call();
                                  }
                                },
                                child: SingleChildScrollView(
                                  physics: const NeverScrollableScrollPhysics(),
                                  child: body,
                                ),
                              ),
                      ),
                      if (navigation != null) ...[
                        IgnorePointer(
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              _positioned(navigation, Offset(0, shift)),
                            ],
                          ),
                        ),
                        for (final action in screen.actions)
                          if (action.inNavigation)
                            _hit(action, offset: Offset(0, shift)),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _hit(DesignAction action, {Offset offset = Offset.zero}) {
    final selected = isSelected(action.key);
    return Positioned.fromRect(
      rect: action.bounds.shift(offset),
      child: Semantics(
        button: true,
        selected: selected ? true : null,
        label: action.label,
        onTap: () => onAction(action.key),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            key: ValueKey(action.key),
            excludeFromSemantics: true,
            customBorder: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            onTap: () => onAction(action.key),
            child: action.key == 'pause' && pauseIcon
                ? const DecoratedBox(
                    decoration: BoxDecoration(
                      color: Color(0xffeb7d43),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.play_arrow_rounded,
                      color: Colors.white,
                      size: 42,
                    ),
                  )
                : selected
                ? DecoratedBox(
                    decoration: BoxDecoration(
                      border: Border.all(color: accent, width: 2),
                      borderRadius: BorderRadius.circular(13),
                    ),
                  )
                : null,
          ),
        ),
      ),
    );
  }

  Widget _positioned(DesignLayer layer, Offset parent, {Offset? origin}) {
    final rect = layer.bounds;
    if (rect.width <= 0 || rect.height <= 0) return const SizedBox.shrink();
    final here = (origin ?? parent) + rect.topLeft;
    var child = _layer(layer, here);
    if (layer.opacity < 1) {
      child = Opacity(opacity: layer.opacity.clamp(0.0, 1.0), child: child);
    }
    return Positioned.fromRect(rect: rect.shift(parent), child: child);
  }

  Widget _layer(DesignLayer layer, Offset origin) {
    final asset = layer.asset;
    if (asset != null) {
      return Image.asset(
        'assets/art/$asset',
        fit: BoxFit.fill,
        filterQuality: FilterQuality.medium,
        excludeFromSemantics: true,
      );
    }
    final text = layer.text;
    if (text != null) return _text(layer, text);

    final border = _borderRadius(layer.radii);
    final width = layer.tag == 'workout-rail' ? 355.0 : layer.bounds.width;
    Widget child = Stack(
      clipBehavior: Clip.none,
      children: [
        for (final paint in layer.paints.reversed)
          Positioned.fill(
            child: DecoratedBox(
              decoration: _decoration(paint, border, layer.ellipse),
            ),
          ),
        for (final c in layer.children)
          _positioned(c, Offset.zero, origin: origin),
        if (layer.stroke case [final String color, final num strokeWidth])
          Positioned.fill(
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  borderRadius: layer.ellipse ? null : border,
                  shape: layer.ellipse ? BoxShape.circle : BoxShape.rectangle,
                  border: Border.all(
                    color: designColor(color),
                    width: strokeWidth.toDouble(),
                  ),
                ),
              ),
            ),
          ),
        if (layer.tag == 'workout-rail')
          for (final action in screen.actions)
            if (action.inRail) _hit(action, offset: -origin),
      ],
    );
    if (layer.tag == 'workout-rail') {
      child = Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: width,
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: SizedBox(
              width: layer.bounds.width,
              height: layer.bounds.height,
              child: child,
            ),
          ),
        ),
      );
    }
    if (layer.clip) {
      child = border == BorderRadius.zero
          ? ClipRect(child: child)
          : ClipRRect(borderRadius: border, child: child);
    }
    if (layer.shadows.isEmpty) return child;
    return Stack(
      fit: StackFit.expand,
      clipBehavior: Clip.none,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: border,
            boxShadow: _shadows(layer.shadows).toList(),
          ),
        ),
        child,
      ],
    );
  }

  Widget _text(DesignLayer layer, List<dynamic> text) {
    final original = text[0] as String;
    final style = designTextStyle(text[1] as List<dynamic>);
    final field = layer.field;
    if (field != null) return buildField(field, original, style);
    final replacement = layer.replacement;
    final visible = replacement == null ? null : readValue(replacement);
    final horizontal = switch (text[2]) {
      'CENTER' => 0.0,
      'RIGHT' => 1.0,
      _ => -1.0,
    };
    final align = switch (text[2]) {
      'CENTER' => TextAlign.center,
      'RIGHT' => TextAlign.right,
      'JUSTIFIED' => TextAlign.justify,
      _ => TextAlign.left,
    };
    final vertical = switch (text[3]) {
      'CENTER' => 0.0,
      'BOTTOM' => 1.0,
      _ => -1.0,
    };
    final segments = text[4] as List<dynamic>?;
    final lineHeight = style.fontSize! * (style.height ?? 1.4);
    final singleLine =
        !original.contains('\n') && layer.bounds.height < 1.7 * lineHeight;
    return Align(
      alignment: Alignment(horizontal, vertical),
      child: Text.rich(
        TextSpan(
          text: segments == null || visible != null
              ? visible ?? original
              : null,
          style: style,
          children: segments == null || visible != null
              ? null
              : [
                  for (final List<dynamic> item in segments)
                    TextSpan(
                      text: item[0] as String,
                      style: designTextStyle(item[1] as List<dynamic>),
                    ),
                ],
        ),
        textAlign: align,
        textScaler: TextScaler.noScaling,
        softWrap: !singleLine,
        maxLines: singleLine ? 1 : null,
        overflow: singleLine && visible != null
            ? TextOverflow.ellipsis
            : TextOverflow.visible,
      ),
    );
  }
}

TextStyle designTextStyle(List<dynamic> font) {
  final weight = switch (font[1]) {
    'ExtraBold' => FontWeight.w800,
    'Bold' => FontWeight.w700,
    'SemiBold' => FontWeight.w600,
    'Medium' => FontWeight.w500,
    _ => FontWeight.w400,
  };
  final family = font[0] as String;
  return TextStyle(
    inherit: false,
    fontFamily: family.startsWith('SF Pro') ? 'Inter' : family,
    fontWeight: weight,
    fontVariations: [FontVariation('wght', weight.value.toDouble())],
    fontSize: designNumber(font[2]),
    textBaseline: TextBaseline.alphabetic,
    color: designColor(font[3]),
    height: font[4] == null ? null : designNumber(font[4]),
    letterSpacing: designNumber(font[5]),
    decoration: switch (font[6]) {
      'u' => TextDecoration.underline,
      's' => TextDecoration.lineThrough,
      _ => TextDecoration.none,
    },
  );
}

BorderRadius _borderRadius(List<dynamic> values) {
  if (values.isEmpty) return BorderRadius.zero;
  if (values.length == 1) {
    return BorderRadius.circular(designNumber(values[0]));
  }
  return BorderRadius.only(
    topLeft: Radius.circular(designNumber(values[0])),
    topRight: Radius.circular(designNumber(values[1])),
    bottomRight: Radius.circular(designNumber(values[2])),
    bottomLeft: Radius.circular(designNumber(values[3])),
  );
}

Iterable<BoxShadow> _shadows(List<dynamic> shadows) sync* {
  for (final List<dynamic> s in shadows) {
    yield BoxShadow(
      color: designColor(s[0]),
      offset: Offset(designNumber(s[1]), designNumber(s[2])),
      blurRadius: designNumber(s[3]),
      spreadRadius: designNumber(s[4]),
    );
  }
}

BoxDecoration _decoration(dynamic paint, BorderRadius border, bool ellipse) {
  return BoxDecoration(
    color: paint is String ? designColor(paint) : null,
    gradient: paint is List<dynamic> ? _gradient(paint) : null,
    shape: ellipse ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: ellipse ? null : border,
  );
}

Gradient _gradient(List<dynamic> paint) {
  final matrix = paint[1] as List<dynamic>;
  final rowX = matrix[0] as List<dynamic>;
  final rowY = matrix[1] as List<dynamic>;
  final a = designNumber(rowX[0]);
  final b = designNumber(rowX[1]);
  final c = designNumber(rowY[0]);
  final d = designNumber(rowY[1]);
  final determinant = a * d - b * c;
  Alignment point(double x, double y) {
    if (determinant.abs() < 1e-6) return Alignment.center;
    final dx = x - designNumber(rowX[2]);
    final dy = y - designNumber(rowY[2]);
    return Alignment(
      2 * (d * dx - b * dy) / determinant - 1,
      2 * (a * dy - c * dx) / determinant - 1,
    );
  }

  final stops = (paint[2] as List<dynamic>).cast<List<dynamic>>();
  final colors = stops.map((s) => designColor(s[1])).toList();
  final positions = stops
      .map((s) => designNumber(s[0]).clamp(0.0, 1.0))
      .toList();
  return paint[0] == 'GRADIENT_LINEAR'
      ? LinearGradient(
          begin: point(0, 0.5),
          end: point(1, 0.5),
          colors: colors,
          stops: positions,
        )
      : RadialGradient(
          center: point(0.5, 0.5),
          colors: colors,
          stops: positions,
        );
}
