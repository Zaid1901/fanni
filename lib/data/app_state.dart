import 'dart:async';

import 'package:flutter/foundation.dart';

import 'api_source.dart';
import 'data_source.dart';
import 'models.dart';
import 'sample_source.dart';

/// Build with --dart-define=FANNI_API=http://127.0.0.1:4000 to use the server.
/// Without it the app runs on sample data.
const _api = String.fromEnvironment('FANNI_API');

/// What the screens read and listen to. Every change goes through [run], which
/// asks the data source and then reloads, so all screens stay in step.
class AppState extends ChangeNotifier {
  AppState(this.source);

  static AppState instance = AppState(
    _api.isEmpty ? SampleSource() : ApiSource(_api),
  );

  final DataSource source;
  Timer? _timer;

  Account? user;

  /// False: customer screens. True: technician screens.
  bool isTech = false;

  List<Technician> technicians = const [];
  List<Post> posts = const [];
  List<JobRequest> requests = const [];
  List<ProblemPost> problems = const [];
  List<AppNotice> notices = const [];

  int get unread => notices.where((n) => !n.isRead).length;

  /// The signed-in technician's own profile.
  Technician? get me {
    final id = source.live ? user?.id : 99;
    return technicians.where((t) => t.id == id).firstOrNull;
  }

  JobRequest? request(int id) => requests.where((r) => r.id == id).firstOrNull;
  ProblemPost? problem(int id) => problems.where((p) => p.id == id).firstOrNull;
  Technician technician(Technician t) =>
      technicians.where((x) => x.id == t.id).firstOrNull ?? t;

  Future<void> signIn(String login, String password) async =>
      _enter(await source.signIn(login, password));

  /// Opens the last session if it is still valid.
  Future<bool> restore() async {
    try {
      final account = await source.restore();
      if (account == null) return false;
      await _enter(account);
      return true;
    } on FanniException {
      return false;
    }
  }

  Future<void> saveProfile(Profile profile) async {
    user = await source.saveProfile(profile);
    await refresh();
  }

  Future<void> deleteAccount(String password) async {
    await source.deleteAccount(password);
    _leave();
  }

  Future<void> register(NewAccount account) async =>
      _enter(await source.register(account));

  Future<void> _enter(Account account) async {
    user = account;
    isTech = account.isTech;
    await refresh();
    if (source.live) {
      // Another phone may change a request, so look again every few seconds.
      _timer?.cancel();
      _timer = Timer.periodic(const Duration(seconds: 4), (_) async {
        try {
          await refresh();
        } on FanniException {
          // Keep the last data on screen; the next round tries again.
        }
      });
    }
  }

  void _leave() {
    _timer?.cancel();
    user = null;
    isTech = false;
    notifyListeners();
  }

  Future<void> signOut() async {
    _leave();
    await source.signOut();
  }

  Future<void> setTechMode(bool value) async {
    isTech = value;
    await refresh();
  }

  Future<void> refresh() async {
    final account = user;
    if (account == null) return;
    final s = await source.load(account, asTech: isTech);
    if (user != account) return; // signed out while loading
    technicians = s.technicians;
    posts = s.posts;
    requests = s.requests;
    problems = s.problems;
    notices = s.notices;
    notifyListeners();
  }

  Future<T> run<T>(Future<T> Function(DataSource source) change) async {
    final result = await change(source);
    await refresh();
    return result;
  }
}
