import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import 'data_source.dart';
import 'models.dart';

typedef _Json = Map<String, dynamic>;

/// Talks to the Fanni server over HTTP.
class ApiSource implements DataSource {
  ApiSource(this.base, {http.Client? client})
    : _client = client ?? http.Client();

  final String base;
  final http.Client _client;
  String? _token;
  List<Area> _areas = const [];

  static const _levels = {'limited': 2, 'skilled': 3, 'craftsman': 4};

  @override
  bool get live => true;

  Future<dynamic> _send(String method, String path, [_Json? body]) async {
    final http.Response res;
    try {
      final req = http.Request(method, Uri.parse('$base$path'));
      req.headers['content-type'] = 'application/json';
      if (_token != null) req.headers['authorization'] = 'Bearer $_token';
      if (body != null) req.body = jsonEncode(body);
      res = await http.Response.fromStream(
        await _client.send(req).timeout(const Duration(seconds: 15)),
      );
    } catch (_) {
      throw const FanniException('ما في اتصال بالسيرفر. جرّب مرة ثانية.');
    }
    if (res.statusCode < 400) return jsonDecode(utf8.decode(res.bodyBytes));
    throw FanniException(switch (res.statusCode) {
      401 when _token == null => 'الإيميل أو كلمة المرور غلط.',
      401 => 'انتهت الجلسة. سجّل دخولك من جديد.',
      403 when path == '/me/delete' => 'كلمة المرور غلط.',
      403 when path == '/auth/login' => 'هاد الحساب موقوف.',
      409 when path == '/reports' => 'بلّغت عن هاد الإشي من قبل.',
      409 when path == '/me' => 'رقم التلفون مستخدم بحساب ثاني.',
      409 when path == '/auth/register' => 'الإيميل أو رقم التلفون مسجّل.',
      409 => 'الحالة تغيّرت. حدّث الصفحة وجرّب مرة ثانية.',
      413 => 'الصورة كبيرة. الحد 10 ميجا.',
      429 => 'محاولات كثيرة. جرّب بعد 15 دقيقة.',
      _ => 'ما زبطت العملية. تأكد من المعلومات وجرّب مرة ثانية.',
    });
  }

  @override
  Future<List<Area>> areas() async {
    if (_areas.isEmpty) {
      final c = await _send('GET', '/catalog') as _Json;
      _areas = [
        for (final _Json a in c['areas'])
          Area(a['id'] as int, a['name'] as String, a['city'] as String),
      ];
    }
    return _areas;
  }

  Future<Account> _open(dynamic session, String email) async {
    final user = session['user'] as _Json;
    if (user['role'] == 'admin') {
      throw const FanniException('حساب المشرف بيدخل من صفحة الإدارة.');
    }
    _token = session['token'] as String;
    return _remember(
      Account(
        id: user['id'] as int,
        name: user['name'] as String,
        email: email,
        isTech: user['role'] == 'technician',
      ),
    );
  }

  /// Keeps the session on the phone, so the user signs in only once.
  Future<Account> _remember(Account a) async {
    final store = await SharedPreferences.getInstance();
    await store.setString(
      'session',
      jsonEncode({
        'token': _token,
        'id': a.id,
        'name': a.name,
        'email': a.email,
        'isTech': a.isTech,
      }),
    );
    return a;
  }

  Future<void> _forget() async {
    _token = null;
    await (await SharedPreferences.getInstance()).remove('session');
  }

  @override
  Future<Account?> restore() async {
    final saved = (await SharedPreferences.getInstance()).getString('session');
    if (saved == null) return null;
    final s = jsonDecode(saved) as _Json;
    _token = s['token'] as String;
    try {
      await _send('GET', '/me');
    } on FanniException {
      // Expired, suspended or no connection: the user signs in again.
      if (_token == null) return null;
      await _forget();
      return null;
    }
    return Account(
      id: s['id'] as int,
      name: s['name'] as String,
      email: s['email'] as String,
      isTech: s['isTech'] as bool,
    );
  }

  @override
  Future<Profile> profile() async {
    final m = await _send('GET', '/me') as _Json;
    return Profile(
      name: m['name'] as String,
      phone: m['phone'] as String,
      areaId: m['areaId'] as int,
      bio: m['bio'] as String? ?? '',
    );
  }

  @override
  Future<Account> saveProfile(Profile p) async {
    final m = await _send('POST', '/me', {
      'name': p.name,
      'phone': p.phone,
      'areaId': p.areaId,
      'bio': p.bio,
    }) as _Json;
    return _remember(
      Account(
        id: m['id'] as int,
        name: m['name'] as String,
        email: m['email'] as String,
        isTech: m['role'] == 'technician',
      ),
    );
  }

  @override
  Future<void> deleteAccount(String password) async {
    await _send('POST', '/me/delete', {'password': password});
    await _forget();
  }

  @override
  Future<void> report(String type, int id, String reason) => _send(
    'POST',
    '/reports',
    {'targetType': type, 'targetId': id, 'reason': reason},
  );

  @override
  Future<void> deleteWork(Work work) =>
      _send('DELETE', '/me/works/${work.seed}');

  @override
  Future<Account> signIn(String login, String password) async {
    _token = null;
    return _open(
      await _send('POST', '/auth/login', {
        'login': login,
        'password': password,
      }),
      login,
    );
  }

  @override
  Future<Account> register(NewAccount a) async {
    _token = null;
    return _open(
      await _send('POST', '/auth/register', {
        'name': a.name,
        'email': a.email,
        'phone': a.phone,
        'password': a.password,
        'areaId': a.area.id,
        'role': a.trade == null ? 'customer' : 'technician',
        if (a.trade != null) 'trades': [a.trade!.name],
      }),
      a.email,
    );
  }

  @override
  Future<void> signOut() async {
    try {
      await _send('POST', '/auth/logout');
    } on FanniException {
      // The user is leaving anyway; the session expires on the server.
    } finally {
      await _forget();
    }
  }

  static String _ago(String iso) {
    final d = DateTime.now().difference(DateTime.parse(iso).toLocal());
    if (d.inMinutes < 2) return 'هلأ';
    if (d.inHours < 1) return 'قبل ${d.inMinutes} دقيقة';
    if (d.inDays < 1) return 'قبل ${d.inHours} ساعة';
    if (d.inDays == 1) return 'أمس';
    return 'قبل ${d.inDays} يوم';
  }

  String? _photo(Object? name) => name == null ? null : '$base/photos/$name';

  Technician _tech(_Json t) {
    final trades = [
      for (final c in t['trades'] as List) Trade.values.byName(c as String),
    ];
    final licence = t['licence'] as _Json?;
    return Technician(
      id: t['id'] as int,
      name: t['name'] as String,
      trade: trades.first,
      trades: trades,
      city: t['city'] as String,
      district: t['district'] as String,
      distanceKm: (t['distanceKm'] as num).toDouble(),
      rating: (t['rating'] as num).toDouble(),
      reviewsCount: t['reviewsCount'] as int,
      years: t['years'] as int,
      bio: t['bio'] as String,
      certLevel: licence == null ? null : _levels[licence['level']],
      certReviewed: licence?['verified'] == true,
      works: [
        for (final _Json w in t['works'])
          Work(
            w['title'] as String,
            w['priceFrom'] as int,
            w['priceTo'] as int,
            w['id'] as int,
            photoUrl: _photo(w['photo']),
          ),
      ],
      reviews: [
        for (final _Json r in t['reviews'])
          Review(
            r['author'] as String,
            r['rating'] as int,
            [
              r['comment'] as String,
              ...(r['tags'] as List).cast<String>(),
            ].where((x) => x.isNotEmpty).join(' · '),
            _ago(r['createdAt'] as String),
            id: r['id'] as int,
            reply: r['reply'] as String?,
          ),
      ],
    );
  }

  @override
  Future<Snapshot> load(Account user, {required bool asTech}) async {
    final [ts, rs, ps, ns] = await Future.wait([
      _send('GET', '/technicians?all=true'),
      _send('GET', '/requests'),
      _send('GET', '/problems'),
      _send('GET', '/notifications'),
    ]);
    final techs = [for (final _Json t in ts) _tech(t)];
    Technician byId(Object? id) => techs.firstWhere((t) => t.id == id);
    final requests = [
      for (final _Json r in rs)
        JobRequest(
          id: r['id'] as int,
          customerName: r['customerName'] as String,
          phone: r[user.isTech ? 'customerPhone' : 'techPhone'] as String?,
          tech: byId(r['techId']),
          title: r['title'] as String,
          details: r['details'] as String,
          area: r['area'] as String,
          when: r['preferredTime'] as String,
          status: RequestStatus.values.byName(r['status'] as String),
          quoteFrom: r['quoteFrom'] as int?,
          quoteTo: r['quoteTo'] as int?,
          quoteNote: r['quoteNote'] as String?,
          myRating: r['myRating'] as int?,
        ),
    ];
    final works = [
      for (final _Json t in ts)
        if (t['suspended'] != true)
          for (final _Json w in t['works']) (t['id'], w),
    ]..sort((a, b) => (b.$2['id'] as int).compareTo(a.$2['id'] as int));
    return Snapshot(
      technicians: [
        for (final _Json t in ts)
          if (t['suspended'] != true) byId(t['id']),
      ],
      requests: requests,
      posts: [
        for (final (id, w) in works.take(12))
          Post(
            byId(id),
            w['title'] as String,
            byId(id).works.firstWhere((x) => x.seed == w['id']),
            _ago(w['createdAt'] as String),
          ),
      ],
      problems: [
        for (final _Json p in ps)
          ProblemPost(
              id: p['id'] as int,
              title: p['title'] as String,
              details: p['details'] as String,
              area: p['area'] as String,
              when: p['preferredTime'] as String,
              trade: Trade.values.byName(p['trade'] as String),
              photoUrl: _photo(p['photo']),
              mine: !user.isTech,
              author: p['author'] as String,
              iAmInterested: p['iAmInterested'] == true,
              interested: [
                for (final id in (p['interested'] as List? ?? [])) byId(id),
              ],
            )
            ..request = requests
                .where((r) => r.id == p['requestId'])
                .firstOrNull
            ..chosen = requests
                .where((r) => r.id == p['requestId'])
                .firstOrNull
                ?.tech,
      ],
      notices: [
        for (final _Json n in ns)
          AppNotice(
            n['body'] as String,
            _ago(n['createdAt'] as String),
            isRead: n['isRead'] == 1,
          ),
      ],
    );
  }

  _Json _job(NewJob j) => {
    'title': j.title,
    'details': j.details,
    'areaId': j.area.id,
    'preferredTime': j.when,
  };

  Future<int> _id(String path, _Json body) async =>
      (await _send('POST', path, body))['id'] as int;

  Future<void> _step(JobRequest r, String action, [_Json? body]) =>
      _send('POST', '/requests/${r.id}/$action', body ?? {});

  @override
  Future<int> sendRequest(Technician tech, NewJob job) =>
      _id('/requests', {..._job(job), 'techId': tech.id});

  @override
  Future<void> sendQuote(JobRequest r, int from, int to, String note) =>
      _step(r, 'quote', {'priceFrom': from, 'priceTo': to, 'note': note});

  @override
  Future<void> acceptQuote(JobRequest r) => _step(r, 'accept');

  @override
  Future<void> declineQuote(JobRequest r) => _step(r, 'decline');

  @override
  Future<void> cancelRequest(JobRequest r) => _step(r, 'cancel');

  @override
  Future<void> markDone(JobRequest r) => _step(r, 'done');

  @override
  Future<void> rate(
    JobRequest r,
    int stars,
    List<String> tags,
    String comment,
  ) => _step(r, 'review', {'stars': stars, 'tags': tags, 'comment': comment});

  @override
  Future<void> reply(Review review, String text) =>
      _send('POST', '/reviews/${review.id}/reply', {'reply': text});

  String? _encode(Uint8List? photo) =>
      photo == null ? null : base64Encode(photo);

  @override
  Future<int> publishProblem(NewJob job, Trade trade, Uint8List? photo) => _id(
    '/problems',
    {..._job(job), 'trade': trade.name, 'photo': _encode(photo)},
  );

  @override
  Future<void> showInterest(ProblemPost post) =>
      _send('POST', '/problems/${post.id}/interest', {});

  @override
  Future<int> chooseTechnician(ProblemPost post, Technician tech) =>
      _id('/problems/${post.id}/choose', {'techId': tech.id});

  @override
  Future<void> addWork(String title, int from, int to, Uint8List? photo) =>
      _send('POST', '/me/works', {
        'title': title,
        'priceFrom': from,
        'priceTo': to,
        'photo': _encode(photo),
      });

  @override
  Future<void> uploadLicence(int level, Uint8List photo) =>
      _send('POST', '/me/licence', {
        'level': _levels.entries.firstWhere((e) => e.value == level).key,
        'photo': _encode(photo),
      });

  @override
  Future<void> readNotices() => _send('POST', '/notifications/read', {});
}
