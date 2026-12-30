import 'dart:typed_data';

import 'package:fanni/data/app_state.dart';
import 'package:fanni/data/data_source.dart';
import 'package:fanni/data/mock_data.dart';
import 'package:fanni/data/models.dart';
import 'package:fanni/data/sample_source.dart';
import 'package:flutter_test/flutter_test.dart';

/// The rules of the app in sample mode. Names start with the report's case ID.
void main() {
  late AppState state;
  setUp(() async {
    state = AppState(SampleSource());
    await state.signIn(demoCustomer.email, demoCustomer.password);
  });
  const job = NewJob(
    title: 'تركيب ثريا',
    details: '',
    area: Area(11, 'طبربور', 'عمّان'),
    when: 'بكرا',
  );

  test('TF-01 a wrong password does not sign in', () async {
    final s = AppState(SampleSource());
    await expectLater(
      s.signIn(demoCustomer.email, 'wrong'),
      throwsA(isA<FanniException>()),
    );
    expect(s.user, isNull);
  });

  test('TF-02 customer and technician finish a job together', () async {
    final id = await state.run((s) => s.sendRequest(state.me!, job));
    expect(state.request(id)!.status, RequestStatus.sent);
    await state.setTechMode(true);
    await state.run((s) => s.sendQuote(state.request(id)!, 20, 30, ''));
    await state.setTechMode(false);
    await state.run((s) => s.acceptQuote(state.request(id)!));
    expect(state.request(id)!.status, RequestStatus.scheduled);
    await state.run((s) => s.markDone(state.request(id)!));
    final before = state.me!.reviewsCount;
    await state.run((s) => s.rate(state.request(id)!, 5, ['النظافة'], ''));
    expect(state.request(id)!.status, RequestStatus.rated);
    expect(state.me!.reviewsCount, before + 1);
  });

  test('TF-03 a job cannot be rated before it is done', () async {
    final id = await state.run((s) => s.sendRequest(state.me!, job));
    await expectLater(
      state.run((s) => s.rate(state.request(id)!, 5, [], '')),
      throwsA(isA<FanniException>()),
    );
  });

  test('TF-04 a declined quote cancels the request', () async {
    final id = await state.run((s) => s.sendRequest(state.me!, job));
    await state.run((s) => s.sendQuote(state.request(id)!, 20, 30, ''));
    await state.run((s) => s.declineQuote(state.request(id)!));
    expect(state.request(id)!.status, RequestStatus.cancelled);
  });

  test('TF-05 choosing a technician closes the post', () async {
    final id = await state.run(
      (s) => s.publishProblem(job, Trade.electric, null),
    );
    await state.setTechMode(true);
    await state.run((s) => s.showInterest(state.problem(id)!));
    await state.setTechMode(false);
    final post = state.problem(id)!;
    final request = await state.run(
      (s) => s.chooseTechnician(post, post.interested.single),
    );
    expect(state.problem(id)!.open, isFalse);
    expect(state.request(request)!.tech.id, myTech.id);
    await expectLater(
      state.run((s) => s.chooseTechnician(post, post.interested.single)),
      throwsA(isA<FanniException>()),
    );
  });

  test('TF-06 a new licence photo goes back to under review', () async {
    await state.run((s) => s.uploadLicence(4, Uint8List(1)));
    expect(state.me!.certLevel, 4);
    expect(state.me!.certReviewed, isFalse);
  });

  test('TF-11 a user edits their details and deletes the account', () async {
    await state.saveProfile(
      const Profile(name: 'ليث الجديد', phone: '0791112223', areaId: 14),
    );
    expect(state.user!.name, 'ليث الجديد');
    await expectLater(
      state.deleteAccount('wrong'),
      throwsA(isA<FanniException>()),
    );
    await state.deleteAccount(demoCustomer.password);
    expect(state.user, isNull);
  });
}
