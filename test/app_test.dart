import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:highfits_fitness/app.dart';
import 'package:highfits_fitness/design/catalog.dart';
import 'package:highfits_fitness/state.dart';

void main() {
  late DesignCatalog catalog;
  late HighfitsState state;

  setUpAll(() async {
    catalog = await DesignCatalog.load();
  });
  setUp(() {
    state = HighfitsState.preview();
  });

  Future<void> attach(
    WidgetTester tester, {
    Size size = const Size(375, 812),
  }) async {
    tester.view.devicePixelRatio = 1;
    tester.view.physicalSize = size;
    addTearDown(tester.view.reset);
    addTearDown(state.dispose);
    await tester.pumpWidget(HighfitsApp(catalog: catalog, state: state));
  }

  Future<void> tap(WidgetTester tester, String id) async {
    final control = find.byKey(ValueKey(id));
    await tester.ensureVisible(control.first);
    await tester.tap(control.first);
    await tester.pumpAndSettle();
  }

  testWidgets('login, discover and training work on a shorter display', (
    tester,
  ) async {
    state.showPreview('login', false);
    await attach(tester, size: const Size(360, 640));
    await tester.enterText(
      find.byKey(const ValueKey('login-email')),
      'demo@example.com',
    );
    await tester.enterText(
      find.byKey(const ValueKey('login-password')),
      'demo123',
    );
    await tap(tester, 'login');
    expect(state.route, 'home-1');
    expect(state.input('login-password').text, isEmpty);

    await tap(tester, 'tab:discover');
    await tap(tester, 'program:Home Workout');
    expect(state.route, 'workout');
    await tap(tester, 'episode:1');
    expect(state.route, 'training');
    await tap(tester, 'pause');
    expect(state.playing, isFalse);
  });

  testWidgets('theme and goal flow share state', (tester) async {
    state.showPreview('profile', false);
    await attach(tester);
    await tap(tester, 'theme');
    expect(state.dark, isTrue);
    await tap(tester, 'begin-goal');
    await tap(tester, 'goal-type:1');
    await tap(tester, 'goal-next:1');
    await tester.enterText(
      find.byKey(const ValueKey('goal-name')),
      'Build stamina',
    );
    await tap(tester, 'goal-next:2');
    await tap(tester, 'goal-next:3');
    await tap(tester, 'goal-workout:2');
    await tap(tester, 'goal-next:4');
    await tap(tester, 'goal-next:5');
    expect(state.route, 'goal-success');
    expect(state.savedGoal?.name, 'Build stamina');
    expect(state.savedGoal?.type, 1);
    expect(state.savedGoal?.workout, 2);
    await tap(tester, 'goal-done');
    expect(state.route, 'home-4');
  });

  testWidgets('password recovery uses the visual keypad', (tester) async {
    state.showPreview('forgot', false);
    await attach(tester);
    await tester.enterText(
      find.byKey(const ValueKey('forgot-email')),
      'demo@example.com',
    );
    await tap(tester, 'recover');
    await tap(tester, 'go:otp');
    for (final digit in '4182'.split('')) {
      await tap(tester, 'digit:$digit');
    }
    await tap(tester, 'verify');
    expect(state.route, 'new-password');
    await tester.enterText(
      find.byKey(const ValueKey('new-password')),
      'sample123',
    );
    await tester.enterText(
      find.byKey(const ValueKey('repeat-new')),
      'sample123',
    );
    await tap(tester, 'reset');
    expect(state.route, 'password-reset');
    await tap(tester, 'reset-done');
    expect(state.route, 'login');
  });
}
