import 'dart:typed_data';

import 'models.dart';

/// A message the user can read, for example "wrong password".
class FanniException implements Exception {
  const FanniException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Everything the screens show, loaded in one go.
class Snapshot {
  const Snapshot({
    required this.technicians,
    required this.posts,
    required this.requests,
    required this.problems,
    required this.notices,
  });

  final List<Technician> technicians;
  final List<Post> posts;
  final List<JobRequest> requests;
  final List<ProblemPost> problems;
  final List<AppNotice> notices;
}

class NewAccount {
  const NewAccount({
    required this.name,
    required this.email,
    required this.phone,
    required this.password,
    required this.area,
    this.trade,
  });

  final String name;
  final String email;
  final String phone;
  final String password;
  final Area area;

  /// Set for technicians only.
  final Trade? trade;
}

class NewJob {
  const NewJob({
    required this.title,
    required this.details,
    required this.area,
    required this.when,
  });

  final String title;
  final String details;
  final Area area;
  final String when;
}

/// Where the app's data comes from. The screens never know which one is in
/// use: sample data in memory, or the Fanni server.
abstract class DataSource {
  /// True when a real server is behind the app.
  bool get live;

  Future<List<Area>> areas();
  Future<Account> signIn(String login, String password);
  Future<Account> register(NewAccount account);
  Future<void> signOut();
  Future<Snapshot> load(Account user, {required bool asTech});

  Future<int> sendRequest(Technician tech, NewJob job);
  Future<void> sendQuote(JobRequest request, int from, int to, String note);
  Future<void> acceptQuote(JobRequest request);
  Future<void> declineQuote(JobRequest request);
  Future<void> cancelRequest(JobRequest request);
  Future<void> markDone(JobRequest request);
  Future<void> rate(
    JobRequest request,
    int stars,
    List<String> tags,
    String comment,
  );
  Future<void> reply(Review review, String text);

  Future<int> publishProblem(NewJob job, Trade trade, Uint8List? photo);
  Future<void> showInterest(ProblemPost post);
  Future<int> chooseTechnician(ProblemPost post, Technician tech);

  /// The account kept from last time, or null.
  Future<Account?> restore();
  Future<Profile> profile();
  Future<Account> saveProfile(Profile profile);
  Future<void> deleteAccount(String password);

  /// [type] is review, post or user.
  Future<void> report(String type, int id, String reason);

  Future<void> deleteWork(Work work);
  Future<void> addWork(String title, int from, int to, Uint8List? photo);
  Future<void> uploadLicence(int level, Uint8List photo);
  Future<void> readNotices();
}
