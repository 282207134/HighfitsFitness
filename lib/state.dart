import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

const goalTypes = ['Loss weight', 'Gain Muscle', 'Get Fitter'];
const goalWorkouts = [
  'Hand grip muscle',
  'Cardio workout',
  'Legs and calves muscle',
  'Arm & shoulder muscle',
];

const episodes = [
  (title: 'Diamond Push-up', reps: '13X2', duration: '15m 10s'),
  (title: 'Jumping Rope', reps: '25X2', duration: '15m 10s'),
  (title: 'Squats', reps: '13X2', duration: '15m 10s'),
];

final _email = RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$');
bool validEmail(String value) => _email.hasMatch(value.trim());
bool validPassword(String value) => value.length >= 6;

class Goal {
  Goal({
    this.name = 'Reach my dream body',
    this.type = 0,
    this.icon = 0,
    this.workout = 1,
    this.range,
    this.reminder = const TimeOfDay(hour: 17, minute: 30),
    this.strike = false,
  });

  factory Goal.fromJson(Map<String, dynamic> data) => Goal(
    name: data['name'] as String,
    type: data['type'] as int,
    icon: data['icon'] as int,
    workout: data['workout'] as int,
    range: data['start'] == null
        ? null
        : DateTimeRange(
            start: DateTime.parse(data['start'] as String),
            end: DateTime.parse(data['end'] as String),
          ),
    reminder: TimeOfDay(
      hour: data['hour'] as int,
      minute: data['minute'] as int,
    ),
    strike: data['strike'] as bool,
  );

  String name;
  int type, icon, workout;
  DateTimeRange? range;
  TimeOfDay reminder;
  bool strike;

  Map<String, dynamic> toJson() => {
    'name': name,
    'type': type,
    'icon': icon,
    'workout': workout,
    'start': range?.start.toIso8601String(),
    'end': range?.end.toIso8601String(),
    'hour': reminder.hour,
    'minute': reminder.minute,
    'strike': strike,
  };

  Goal copy() => Goal.fromJson(toJson());
}

class HighfitsState extends ChangeNotifier {
  HighfitsState.preview() : _prefs = null, preview = true;

  HighfitsState._(this._prefs) : preview = false;

  final SharedPreferencesAsync? _prefs;
  final bool preview;
  final _history = <String>['splash'];
  final _fields = <String, TextEditingController>{};
  final _visible = <String>{};

  bool dark = false;
  bool signedIn = false;
  String name = 'Alexander Arnold';
  String email = 'Alexanold@mail.com';
  String phone = '+7652562352';
  String birthday = '08/06/2000';
  String homeView = 'home-1';
  String statisticsView = 'statistics-2';
  String workout = 'Home Workout';
  String period = 'Weekly';
  String otp = '';
  Goal? savedGoal;
  Goal goal = Goal();
  int episode = 1;
  int elapsed = 92;
  int otpIndex = 0;
  bool playing = true;
  bool upperCase = false;
  bool numberKeys = false;

  String get route => _history.last;
  bool get canGoBack => _history.length > 1;
  bool get isTraining => route == 'training';

  static Future<HighfitsState> load() async {
    final prefs = SharedPreferencesAsync();
    final state = HighfitsState._(prefs)
      ..dark = await prefs.getBool('dark') ?? false
      ..signedIn = await prefs.getBool('signed-in') ?? false
      ..name = await prefs.getString('name') ?? 'Alexander Arnold'
      ..email = await prefs.getString('email') ?? 'Alexanold@mail.com'
      ..phone = await prefs.getString('phone') ?? '+7652562352'
      ..birthday = await prefs.getString('birthday') ?? '08/06/2000'
      ..homeView = await prefs.getString('home-view') ?? 'home-1'
      ..statisticsView =
          await prefs.getString('statistics-view') ?? 'statistics-2';
    if (await prefs.getString('goal') case final String json) {
      state.savedGoal = Goal.fromJson(jsonDecode(json) as Map<String, dynamic>);
    }
    return state;
  }

  void start() => replaceAll(signedIn ? homeView : 'intro-1');

  void go(String destination) {
    if (route == destination) return;
    if (destination == 'profile-edit') {
      input('profile-name').text = name;
      input('profile-email').text = email;
      input('profile-phone').text = phone;
      input('profile-date').text = birthday;
    }
    if (destination == 'otp') {
      otp = '';
      otpIndex = 0;
    }
    _history.add(destination);
    refresh();
  }

  void replaceAll(String destination) {
    _history
      ..clear()
      ..add(destination);
    refresh();
  }

  void back() {
    if (!canGoBack) return;
    _history.removeLast();
    refresh();
  }

  void showPreview(String destination, bool darkMode) {
    dark = darkMode;
    replaceAll(destination);
  }

  void refresh() => notifyListeners();

  TextEditingController input(String key) =>
      _fields.putIfAbsent(key, TextEditingController.new);

  String value(String key) => input(key).text.trim();

  bool obscure(String key) =>
      (key.endsWith('password') || key.startsWith('repeat-')) &&
      !_visible.contains(key);

  void toggleVisibility(String key) {
    if (!_visible.add(key)) _visible.remove(key);
    refresh();
  }

  void clearPasswords() {
    for (final MapEntry(key: key, value: controller) in _fields.entries) {
      if (key.endsWith('password') || key.startsWith('repeat-')) {
        controller.clear();
      }
    }
    _visible.clear();
  }

  Future<void> toggleTheme() async {
    dark = !dark;
    refresh();
    await _prefs?.setBool('dark', dark);
  }

  Future<void> signIn(String address, {String? fullName}) async {
    name = fullName ?? name;
    email = address;
    signedIn = true;
    clearPasswords();
    replaceAll(homeView);
    await _saveProfile();
    await _prefs?.setBool('signed-in', true);
  }

  Future<void> signOut() async {
    signedIn = false;
    clearPasswords();
    replaceAll('welcome');
    await _prefs?.setBool('signed-in', false);
  }

  Future<void> saveProfile() async {
    name = value('profile-name');
    email = value('profile-email');
    phone = value('profile-phone');
    birthday = value('profile-date');
    clearPasswords();
    back();
    await _saveProfile();
  }

  Future<void> _saveProfile() async {
    await _prefs?.setString('name', name);
    await _prefs?.setString('email', email);
    await _prefs?.setString('phone', phone);
    await _prefs?.setString('birthday', birthday);
  }

  Future<void> selectHome(String route) async {
    homeView = route;
    replaceAll(homeView);
    await _prefs?.setString('home-view', route);
  }

  Future<void> selectStatistics(String route) async {
    if (route == 'statistics-1') {
      go(route);
      return;
    }
    statisticsView = route;
    replaceAll(route);
    await _prefs?.setString('statistics-view', route);
  }

  void openProgram(String title) {
    workout = title;
    go('workout');
  }

  void openEpisode(int index) {
    episode = index;
    elapsed = index == 1 ? 92 : 0;
    playing = true;
    if (isTraining) {
      refresh();
    } else {
      go('training');
    }
  }

  void tick() {
    if (!isTraining || !playing || preview) return;
    if (elapsed >= 910) {
      playing = false;
    } else {
      elapsed++;
    }
    refresh();
  }

  void beginGoal() {
    goal = savedGoal?.copy() ?? Goal();
    input('goal-name').text = goal.name;
    go('goal-1');
  }

  Future<void> finishGoal() async {
    savedGoal = goal.copy();
    go('goal-success');
    await _prefs?.setString('goal', jsonEncode(goal.toJson()));
  }

  void enterDigit(String char) {
    if (char == 'delete') {
      if (otp.isNotEmpty) {
        final index = (otpIndex - 1).clamp(0, otp.length - 1);
        otp = otp.replaceRange(index, index + 1, '');
        otpIndex = index;
      }
    } else if (otpIndex < 4) {
      final end = (otpIndex + 1).clamp(0, otp.length);
      otp = otp.replaceRange(otpIndex, end, char);
      otpIndex++;
    } else {
      otp = char;
      otpIndex = 1;
    }
    refresh();
  }

  @override
  void dispose() {
    for (final controller in _fields.values) {
      controller.dispose();
    }
    super.dispose();
  }
}
