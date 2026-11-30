import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'design/catalog.dart';
import 'design/viewport.dart';
import 'state.dart';

class HighfitsApp extends StatelessWidget {
  const HighfitsApp({required this.catalog, required this.state, super.key});

  final DesignCatalog catalog;
  final HighfitsState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) => MaterialApp(
        title: 'Highfits',
        debugShowCheckedModeBanner: false,
        theme: _theme(Brightness.light),
        darkTheme: _theme(Brightness.dark),
        themeMode: state.dark ? ThemeMode.dark : ThemeMode.light,
        home: _HighfitsShell(catalog: catalog, state: state),
      ),
    );
  }

  ThemeData _theme(Brightness brightness) => ThemeData(
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: accent,
      brightness: brightness,
    ),
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: brightness == Brightness.light
        ? const Color(0xfff7f7f7)
        : const Color(0xff1a1c1e),
  );
}

class _HighfitsShell extends StatefulWidget {
  const _HighfitsShell({required this.catalog, required this.state});

  final DesignCatalog catalog;
  final HighfitsState state;

  @override
  State<_HighfitsShell> createState() => _HighfitsShellState();
}

class _HighfitsShellState extends State<_HighfitsShell> {
  HighfitsState get state => widget.state;
  Timer? _splash;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    if (!state.preview) {
      _splash = Timer(const Duration(milliseconds: 1200), () {
        if (state.route == 'splash') state.start();
      });
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) => state.tick());
    }
  }

  @override
  void dispose() {
    _splash?.cancel();
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = state.route;
    final design = widget.catalog.screen(route, state.dark);
    return PopScope(
      canPop: !state.canGoBack,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          FocusManager.instance.primaryFocus?.unfocus();
          state.back();
        }
      },
      child: Scaffold(
        body: DesignViewport(
          key: ValueKey('route:$route'),
          screen: design,
          onAction: _handle,
          readValue: _readValue,
          buildField: _field,
          isSelected: _selected,
          onSwipeUp: state.isTraining ? _episodeMenu : null,
          pauseIcon: !state.playing,
        ),
      ),
    );
  }

  Widget _field(String id, String hint, TextStyle style) {
    final keyboard = switch (id) {
      final key when key.endsWith('-email') => TextInputType.emailAddress,
      'profile-phone' => TextInputType.phone,
      'profile-date' => TextInputType.datetime,
      _ => TextInputType.text,
    };
    return TextField(
      key: ValueKey(id),
      controller: state.input(id),
      style: style,
      cursorColor: accent,
      cursorHeight: (style.fontSize ?? 14) + 1,
      obscureText: state.obscure(id),
      obscuringCharacter: '*',
      keyboardType: keyboard,
      autocorrect: false,
      enableSuggestions: !state.obscure(id),
      textAlignVertical: TextAlignVertical.center,
      textInputAction: TextInputAction.done,
      scrollPadding: const EdgeInsets.only(bottom: 100),
      decoration: InputDecoration.collapsed(
        hintText: hint,
        hintStyle: style,
        border: InputBorder.none,
      ),
    );
  }

  String? _readValue(String key) {
    final material = MaterialLocalizations.of(context);
    final item = episodes[state.episode];
    final goal = state.route.startsWith('goal-') ? state.goal : state.savedGoal;
    final range = goal?.range;
    if (key.startsWith('otp-')) {
      if (state.preview && state.otp.isEmpty) return null;
      final index = int.parse(key.substring(4));
      return index < state.otp.length ? state.otp[index] : '–';
    }
    if (key.startsWith('keyboard-')) {
      final letter = key.substring(9);
      return state.numberKeys
          ? _symbols[letter]
          : state.upperCase
          ? letter
          : letter.toLowerCase();
    }
    return switch (key) {
      'greeting' => '${state.name} ! 🤟🏻',
      'profile-name' => state.name,
      'program' => state.workout,
      'episode' => item.title,
      'repetitions' => item.reps,
      'episode-duration' => item.duration,
      'recovery-message' =>
        state.preview ? null : 'Use demo code 4182 on the next screen.',
      'elapsed' =>
        '${(state.elapsed ~/ 60).toString().padLeft(2, '0')} :'
            '${(state.elapsed % 60).toString().padLeft(2, '0')}',
      'period' => state.period,
      'period-short' => const {
        'Daily': 'Day',
        'Weekly': 'Week',
        'Monthly': 'Month',
      }[state.period],
      'goal-name' => goal?.name,
      'goal-type' => goal == null ? null : goalTypes[goal.type],
      'goal-workout' => goal == null ? null : goalWorkouts[goal.workout],
      'goal-range' =>
        range == null
            ? null
            : '${material.formatShortDate(range.start)} – ${material.formatShortDate(range.end)}',
      'goal-length' =>
        range == null ? null : '${range.duration.inDays + 1} days',
      'reminder' =>
        goal == null ? null : material.formatTimeOfDay(goal.reminder),
      _ => null,
    };
  }

  bool _selected(String key) {
    final [action, value] = _split(key);
    return switch (action) {
      'goal-type' => value != '0' && state.goal.type.toString() == value,
      'goal-workout' => value != '1' && state.goal.workout.toString() == value,
      'goal-icon' => state.goal.icon.toString() == value && value != '0',
      'goal-strike' => state.goal.strike,
      'otp-cell' => !state.preview && state.otpIndex.toString() == value,
      _ => false,
    };
  }

  List<String> _split(String key) {
    final separator = key.indexOf(':');
    return separator < 0
        ? [key, '']
        : [key.substring(0, separator), key.substring(separator + 1)];
  }

  Future<void> _handle(String key) async {
    final [action, value] = _split(key);
    if (!['letter', 'visibility', 'digit', 'otp-cell'].contains(action)) {
      FocusManager.instance.primaryFocus?.unfocus();
    }
    switch (action) {
      case 'start':
        state.start();
      case 'go':
        state.go(value);
      case 'back':
        state.back();
      case 'phone':
        await _phone();
      case 'social':
        _message('$value sign-in is available as a local preview.');
        state.go('login');
      case 'notifications':
        await _notice();
      case 'visibility':
        state.toggleVisibility(value);
      case 'tab':
        await _tab(value);
      case 'theme':
        await state.toggleTheme();
      case 'login':
        await _signIn(register: false);
      case 'register':
        await _signIn(register: true);
      case 'recover':
        _recover();
      case 'verify':
        if (state.otp == '4182') {
          state.go('new-password');
        } else {
          _message('Enter the demo code 4182.');
        }
      case 'digit':
        state.enterDigit(value);
      case 'otp-cell':
        state.otpIndex = int.parse(value).clamp(0, state.otp.length);
        state.refresh();
      case 'resend':
        state.otp = '';
        state.otpIndex = 0;
        state.refresh();
        _message('Demo verification code: 4182');
      case 'letter':
        _typeLetter(value);
      case 'reset':
        _reset();
      case 'reset-done':
        state.replaceAll('login');
      case 'program':
        state.openProgram(value);
      case 'program-menu':
        await _programMenu();
      case 'description':
        await _dialog(
          state.workout,
          'One of the key benefits of home workouts is that they are '
          'cost-effective since they don’t require a gym membership or '
          'expensive equipment. Start with the listed episodes and choose '
          'a pace that works for you.',
        );
      case 'episode':
        state.openEpisode(int.parse(value));
      case 'episode-menu':
        await _episodeMenu();
      case 'pause':
        state.playing = !state.playing;
        state.refresh();
      case 'period':
        await _period();
      case 'statistics-menu':
        await _statisticsMenu();
      case 'profile-menu':
        await _profileMenu();
      case 'profile-avatar':
        await _dialog(
          'Profile photo',
          'The demo uses the Highfits reference photo.',
        );
      case 'invite':
        await Clipboard.setData(
          const ClipboardData(text: 'Train with me on Highfits!'),
        );
        if (mounted) _message('Invitation text copied.');
      case 'save-profile':
        await _saveProfile();
      case 'logout':
        await state.signOut();
      case 'begin-goal':
        state.beginGoal();
      case 'goal-type':
        state.goal.type = int.parse(value);
        state.refresh();
      case 'goal-icon':
        state.goal.icon = int.parse(value);
        state.refresh();
      case 'goal-workout':
        state.goal.workout = int.parse(value);
        state.refresh();
      case 'goal-strike':
        state.goal.strike = !state.goal.strike;
        state.refresh();
      case 'goal-date':
        await _goalDate();
      case 'goal-reminder':
        await _goalReminder();
      case 'goal-next':
        await _goalNext(int.parse(value));
      case 'goal-menu':
        await _goalMenu();
      case 'goal-done':
        await state.selectHome('home-4');
    }
  }

  Future<void> _tab(String tab) async {
    final destination = switch (tab) {
      'home' => state.homeView,
      'statistics' => state.statisticsView,
      _ => tab,
    };
    if (state.route == destination) {
      if (tab == 'home') await _homeMenu();
      if (tab == 'statistics') await _statisticsMenu();
    } else {
      state.replaceAll(destination);
    }
  }

  Future<void> _signIn({required bool register}) async {
    final prefix = register ? 'register' : 'login';
    final email = state.value('$prefix-email');
    final password = state.input('$prefix-password').text;
    final name = register ? state.value('register-name') : null;
    if ((name != null && name.isEmpty) ||
        !validEmail(email) ||
        !validPassword(password)) {
      _message(
        register
            ? 'Enter your name, a valid email and at least 6 password characters.'
            : 'Enter a valid email and at least 6 password characters.',
      );
      return;
    }
    if (register && password != state.input('repeat-register').text) {
      _message('The passwords must match.');
      return;
    }
    await state.signIn(email, fullName: name);
  }

  void _recover() {
    if (!validEmail(state.value('forgot-email'))) {
      _message('Enter a valid email address.');
      return;
    }
    state.go('email-sent');
  }

  void _reset() {
    final password = state.input('new-password').text;
    if (!validPassword(password) ||
        password != state.input('repeat-new').text) {
      _message('Enter matching passwords with at least 6 characters.');
      return;
    }
    state.clearPasswords();
    state.go('password-reset');
  }

  void _typeLetter(String letter) {
    final input = state.input('forgot-email');
    if (letter == 'submit') {
      _recover();
      return;
    }
    if (letter == 'shift' || letter == 'numbers') {
      if (letter == 'shift') state.upperCase = !state.upperCase;
      if (letter == 'numbers') state.numberKeys = !state.numberKeys;
      state.refresh();
      return;
    }
    final selection = input.selection;
    final start = selection.isValid ? selection.start : input.text.length;
    final end = selection.isValid ? selection.end : start;
    final deletes = letter == 'backspace';
    final from = deletes && start == end ? (start - 1).clamp(0, start) : start;
    final inserted = switch (letter) {
      'backspace' => '',
      'space' => ' ',
      _ => _readValue('keyboard-$letter') ?? letter,
    };
    input.value = TextEditingValue(
      text: input.text.replaceRange(from, end, inserted),
      selection: TextSelection.collapsed(offset: from + inserted.length),
    );
  }

  Future<void> _phone() async {
    var number = '';
    final confirmed = await showDialog<String>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('Continue with phone'),
        content: TextField(
          onChanged: (value) => number = value,
          keyboardType: TextInputType.phone,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Phone number'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, number.trim()),
            child: const Text('Continue'),
          ),
        ],
      ),
    );
    if (!mounted || confirmed == null) return;
    if (confirmed.replaceAll(RegExp(r'[^0-9]'), '').length < 7) {
      _message('Enter a valid phone number.');
      return;
    }
    state.phone = confirmed;
    state.go('login');
  }

  Future<void> _saveProfile() async {
    if (state.value('profile-name').isEmpty ||
        !validEmail(state.value('profile-email'))) {
      _message('Enter your name and a valid email address.');
      return;
    }
    await state.saveProfile();
    if (mounted) _message('Profile saved on this device.');
  }

  Future<void> _goalNext(int step) async {
    if (step == 2) {
      final name = state.value('goal-name');
      if (name.isEmpty) {
        _message('Enter a name for your goal.');
        return;
      }
      state.goal.name = name;
    }
    if (step == 5) {
      await state.finishGoal();
    } else {
      state.go('goal-${step + 1}');
    }
  }

  Future<void> _goalDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final selected = await showDateRangePicker(
      context: context,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 5),
      initialDateRange:
          state.goal.range ??
          DateTimeRange(start: today, end: today.add(const Duration(days: 30))),
    );
    if (!mounted || selected == null) return;
    state.goal.range = selected;
    state.refresh();
  }

  Future<void> _goalReminder() async {
    final time = await showTimePicker(
      context: context,
      initialTime: state.goal.reminder,
    );
    if (!mounted || time == null) return;
    state.goal.reminder = time;
    state.refresh();
  }

  Future<void> _notice() => _dialog(
    'Notifications',
    'Your weekly activity and workout progress are available in Statistics.',
  );

  Future<void> _homeMenu() async {
    final route = await _choose('Home layout', const {
      'home-1': 'Today’s activity',
      'home-2': 'Workout progress',
      'home-3': 'My workout',
      'home-4': 'Workout goals',
    });
    if (mounted && route != null) await state.selectHome(route);
  }

  Future<void> _statisticsMenu() async {
    final route = await _choose('Statistics layout', const {
      'statistics-1': 'Overall activity',
      'statistics-2': 'Weekly weight',
      'statistics-3': 'Wellness & goals',
    });
    if (mounted && route != null) await state.selectStatistics(route);
  }

  Future<void> _profileMenu() async {
    final route = await _choose('Profile options', const {
      'goal-1': 'Set my goal',
      'logout': 'Log out',
    });
    if (!mounted || route == null) return;
    if (route == 'goal-1') {
      state.beginGoal();
    } else {
      state.go(route);
    }
  }

  Future<void> _goalMenu() async {
    final result = await _choose('Goal options', const {
      'restart': 'Start over',
      'profile': 'Close setup',
    });
    if (!mounted || result == null) return;
    if (result == 'restart') {
      state.replaceAll('profile');
      state.beginGoal();
    } else {
      state.replaceAll('profile');
    }
  }

  Future<void> _programMenu() async {
    final item = await _choose('Popular exercises', const {
      'Home Workout': 'Home Workout',
      'Hand Workout': 'Hand Workout',
      'Chest & abdominal exercises': 'Chest & abdominal exercises',
    });
    if (mounted && item != null) state.openProgram(item);
  }

  Future<void> _episodeMenu() async {
    final selected = await _choose('Workout episodes', {
      for (var i = 0; i < episodes.length; i++) '$i': episodes[i].title,
    });
    if (mounted && selected != null) state.openEpisode(int.parse(selected));
  }

  Future<void> _period() async {
    final selected = await _choose('Time period', const {
      'Daily': 'Daily',
      'Weekly': 'Weekly',
      'Monthly': 'Monthly',
    });
    if (!mounted || selected == null) return;
    state.period = selected;
    state.refresh();
  }

  Future<String?> _choose(String title, Map<String, String> choices) =>
      showModalBottomSheet<String>(
        context: context,
        showDragHandle: true,
        builder: (sheet) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                child: Text(title, style: Theme.of(sheet).textTheme.titleLarge),
              ),
              for (final entry in choices.entries)
                ListTile(
                  title: Text(entry.value),
                  onTap: () => Navigator.pop(sheet, entry.key),
                ),
            ],
          ),
        ),
      );

  Future<void> _dialog(String title, String message) => showDialog<void>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog),
          child: const Text('Done'),
        ),
      ],
    ),
  );

  void _message(String text) => ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(text)));
}

const _symbols = {
  'Q': '1',
  'W': '2',
  'E': '3',
  'R': '4',
  'T': '5',
  'Y': '6',
  'U': '7',
  'I': '8',
  'O': '9',
  'P': '0',
  'A': '@',
  'S': '.',
  'D': '_',
  'F': '-',
  'G': '+',
  'H': '#',
  'J': '(',
  'K': ')',
  'L': '&',
  'Z': '*',
  'X': '!',
  'C': '?',
  'V': '=',
  'B': ':',
  'N': '/',
  'M': '%',
};
