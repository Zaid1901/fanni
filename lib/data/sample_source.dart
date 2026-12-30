import 'dart:typed_data';

import 'data_source.dart';
import 'mock_data.dart';
import 'models.dart';

/// Sample data kept in memory. It follows the same rules as the server, so the
/// demo on GitHub Pages works with no backend.
class SampleSource implements DataSource {
  final _accounts = <Account>[demoCustomer, demoTech];
  final _notices = <AppNotice>[];
  final _reviewed = <Review>[...myTech.reviews];
  final _works = <Work>[const Work('تركيب إنارة مخفية لصالون', 60, 90, 31)];
  int _nextId = 100;
  int? _level = myTech.certLevel;
  bool _verified = myTech.certReviewed;

  late final _requests = <JobRequest>[
    JobRequest(
      id: 1,
      customerName: demoCustomer.name,
      tech: sampleTechnicians[3],
      title: 'تسريب تحت المغسلة',
      area: 'الزرقاء الجديدة، الزرقاء',
      when: 'اليوم',
      status: RequestStatus.quoted,
      quoteFrom: 15,
      quoteTo: 25,
    ),
    JobRequest(
      id: 2,
      customerName: demoCustomer.name,
      tech: sampleTechnicians[5],
      title: 'صيانة مكيف غرفة النوم',
      area: 'خلدا، عمّان',
      when: 'هالأسبوع',
      status: RequestStatus.done,
      quoteFrom: 25,
      quoteTo: 40,
    ),
  ];

  late final _problems = <ProblemPost>[
    ProblemPost(
      id: 1,
      title: 'فيش الصالون ما بيشتغل',
      trade: Trade.electric,
      area: 'جبل الحسين، عمّان',
      when: 'بكرا',
      details: 'فيشين جنب التلفزيون وقفوا مرة وحدة.',
      interested: [sampleTechnicians[2]],
    ),
    ProblemPost(
      id: 2,
      title: 'قاطع الكهرباء بيفصل',
      trade: Trade.electric,
      area: 'طبربور، عمّان',
      when: 'اليوم',
      details: 'بيفصل كل ما نشغّل الفرن.',
      mine: false,
      author: 'أم خالد',
    ),
  ];

  @override
  bool get live => false;

  Technician get _me => Technician(
    id: myTech.id,
    name: myTech.name,
    trade: myTech.trade,
    city: myTech.city,
    district: myTech.district,
    distanceKm: myTech.distanceKm,
    rating: _reviewed.isEmpty
        ? 0
        : _reviewed.fold(0, (sum, r) => sum + r.rating) / _reviewed.length,
    reviewsCount: _reviewed.length,
    years: myTech.years,
    bio: myTech.bio,
    certLevel: _level,
    certReviewed: _verified,
    works: List.of(_works),
    reviews: List.of(_reviewed),
  );

  @override
  Future<List<Area>> areas() async => sampleAreas;

  Account? _find(String email) {
    final key = email.trim().toLowerCase();
    return _accounts.where((a) => a.email.toLowerCase() == key).firstOrNull;
  }

  @override
  Future<Account> signIn(String login, String password) async {
    final account = _find(login);
    if (account == null || account.password != password) {
      throw const FanniException(
        'الإيميل أو كلمة المرور غلط. جرّب حساب تجريبي من تحت.',
      );
    }
    return _user = account;
  }

  @override
  Future<Account> register(NewAccount a) async {
    if (_find(a.email) != null) {
      throw const FanniException('هاد الإيميل مسجّل. سجّل دخولك.');
    }
    final account = Account(
      id: _nextId++,
      name: a.name,
      email: a.email,
      password: a.password,
      isTech: a.trade != null,
    );
    _accounts.add(account);
    return _user = account;
  }

  @override
  Future<void> signOut() async {}

  @override
  Future<Snapshot> load(Account user, {required bool asTech}) async => Snapshot(
    technicians: [...sampleTechnicians, _me],
    posts: samplePosts,
    requests: [
      for (final r in _requests)
        if (!asTech || r.tech.id == myTech.id) r,
    ],
    problems: [
      for (final p in _problems)
        if (asTech ? p.open && p.trade == myTech.trade : p.mine) p,
    ],
    notices: List.of(_notices),
  );

  void _expect(JobRequest r, RequestStatus status) {
    if (r.status != status) {
      throw const FanniException('حالة الطلب تغيّرت. ارجع وافتحه من جديد.');
    }
  }

  @override
  Future<int> sendRequest(Technician tech, NewJob job) async {
    final id = _nextId++;
    _requests.insert(
      0,
      JobRequest(
        id: id,
        customerName: demoCustomer.name,
        tech: tech,
        title: job.title,
        details: job.details,
        area: job.area.label,
        when: job.when,
      ),
    );
    return id;
  }

  @override
  Future<void> sendQuote(JobRequest r, int from, int to, String note) async {
    _expect(r, RequestStatus.sent);
    r
      ..quoteFrom = from
      ..quoteTo = to
      ..quoteNote = note.isEmpty ? null : note
      ..status = RequestStatus.quoted;
  }

  @override
  Future<void> acceptQuote(JobRequest r) async {
    _expect(r, RequestStatus.quoted);
    r.status = RequestStatus.scheduled;
  }

  @override
  Future<void> declineQuote(JobRequest r) async {
    _expect(r, RequestStatus.quoted);
    r.status = RequestStatus.cancelled;
  }

  @override
  Future<void> cancelRequest(JobRequest r) async {
    if (r.status != RequestStatus.sent) _expect(r, RequestStatus.quoted);
    r.status = RequestStatus.cancelled;
  }

  @override
  Future<void> markDone(JobRequest r) async {
    _expect(r, RequestStatus.scheduled);
    r.status = RequestStatus.done;
  }

  @override
  Future<void> rate(
    JobRequest r,
    int stars,
    List<String> tags,
    String comment,
  ) async {
    _expect(r, RequestStatus.done);
    r
      ..myRating = stars
      ..status = RequestStatus.rated;
    if (r.tech.id == myTech.id) {
      final text = [comment, ...tags].where((t) => t.isNotEmpty).join(' · ');
      _reviewed.insert(
        0,
        Review(
          r.customerName.split(' ').first,
          stars,
          text,
          'هلأ',
          id: _nextId++,
        ),
      );
    }
  }

  @override
  Future<void> reply(Review review, String text) async {
    final i = _reviewed.indexOf(review);
    if (i < 0 || review.reply != null) return;
    _reviewed[i] = Review(
      review.author,
      review.rating,
      review.text,
      review.when,
      id: review.id,
      reply: text,
    );
  }

  @override
  Future<int> publishProblem(NewJob job, Trade trade, Uint8List? photo) async {
    final id = _nextId++;
    _problems.insert(
      0,
      ProblemPost(
        id: id,
        title: job.title,
        details: job.details,
        area: job.area.label,
        when: job.when,
        trade: trade,
        image: photo,
      ),
    );
    return id;
  }

  @override
  Future<void> showInterest(ProblemPost post) async {
    if (!post.open) {
      throw const FanniException('الزبون اختار فني لهاي المشكلة.');
    }
    if (post.iAmInterested) return;
    post.iAmInterested = true;
    post.interested.add(_me);
  }

  /// Demo only: pretend technicians of this trade tapped "interested".
  void simulateInterest(ProblemPost post) {
    for (final t in sampleTechnicians.where((t) => t.trade == post.trade)) {
      if (!post.interested.any((i) => i.id == t.id)) post.interested.add(t);
    }
  }

  @override
  Future<int> chooseTechnician(ProblemPost post, Technician tech) async {
    if (!post.open) {
      throw const FanniException('اخترت فني لهاي المشكلة من قبل.');
    }
    final request = JobRequest(
      id: _nextId++,
      customerName: demoCustomer.name,
      tech: tech,
      title: post.title,
      details: post.details,
      area: post.area,
      when: post.when,
    );
    post
      ..chosen = tech
      ..request = request;
    _requests.insert(0, request);
    return request.id;
  }

  late Account _user;
  var _profile = const Profile(
    name: '',
    phone: '0790000201',
    areaId: 11,
    bio: 'كهربائي منازل. تمديدات وإنارة وصيانة.',
  );

  @override
  Future<Account?> restore() async => null;

  @override
  Future<Profile> profile() async => Profile(
    name: _user.name,
    phone: _profile.phone,
    areaId: _profile.areaId,
    bio: _profile.bio,
  );

  @override
  Future<Account> saveProfile(Profile p) async {
    _profile = p;
    final old = _user;
    _user = Account(
      id: old.id,
      name: p.name,
      email: old.email,
      password: old.password,
      isTech: old.isTech,
    );
    _accounts[_accounts.indexOf(old)] = _user;
    return _user;
  }

  @override
  Future<void> deleteAccount(String password) async {
    if (password != _user.password) {
      throw const FanniException('كلمة المرور غلط.');
    }
    _accounts.remove(_user);
  }

  @override
  Future<void> report(String type, int id, String reason) async {}

  @override
  Future<void> deleteWork(Work work) async =>
      _works.removeWhere((w) => w.seed == work.seed);

  @override
  Future<void> addWork(String title, int from, int to, Uint8List? photo) async {
    _works.insert(0, Work(title, from, to, _nextId++, image: photo));
  }

  @override
  Future<void> uploadLicence(int level, Uint8List photo) async {
    _level = level;
    _verified = false;
  }

  @override
  Future<void> readNotices() async {}
}
