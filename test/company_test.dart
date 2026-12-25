import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:redmine_tracker/firebase/firebase_client.dart';
import 'package:redmine_tracker/firebase/invitation.dart';
import 'package:redmine_tracker/redmine/redmine_client.dart';
import 'package:redmine_tracker/services/app_controller.dart';
import 'package:redmine_tracker/services/company.dart';
import 'package:redmine_tracker/services/entry_service.dart' show UserError;

import 'fake_firebase.dart';
import 'helpers.dart';

final _denied = throwsA(
  isA<FirebaseException>().having((e) => e.denied, 'denied', isTrue),
);

/// S `FIREBASE_EMULATOR=1` overuje skutočné pravidlá databázy.
void main() {
  late TestFirebase firebase;
  final random = Random();
  String mail(String name) => '$name${random.nextInt(1 << 32)}@example.com';

  Future<FirebaseClient> login(String email) async {
    final c = FirebaseClient(
      databaseUrl: firebase.url,
      apiKey: 'test',
      hosts: firebase.hosts,
      httpClient: firebase.client(),
    );
    await c.signIn(email, 'tajne-heslo');
    return c;
  }

  Future<FirebaseClient> newUser(String name) async {
    final email = mail(name);
    await firebase.addUser(email, 'tajne-heslo');
    return login(email);
  }

  Future<void> write(FirebaseClient c, [String? uid]) =>
      c.patch('users/${uid ?? c.uid}/entries', {
        'x': {'at': 1},
      });

  late FirebaseClient boss;
  late Company company;
  setUp(() async {
    firebase = TestFirebase();
    boss = await newUser('sef');
    company = Company(boss);
  });
  tearDown(() async {
    for (final (root, key) in [('company', 'config'), ('admins', boss.uid!)]) {
      await firebase.console('$root/$key', null);
    }
  });

  Future<void> found() async {
    await firebase.console('admins/${boss.uid}', true);
    await company.save(
      const CompanyConfig(
        name: 'Firma',
        redmineUrl: 'https://redmine.example.com',
      ),
      email: 'sef@example.com',
    );
  }

  test('správcom ani firmou sa databáza nestane sama', () async {
    expect(await company.isAdmin(), isFalse);
    expect(await company.config(), isNull);
    await write(boss);
    await expectLater(boss.patch('admins', {boss.uid!: true}), _denied);
    await expectLater(
      company.save(const CompanyConfig(name: 'X'), email: 'x'),
      _denied,
    );
  });

  test('do firemnej databázy sa dostane len pridaný používateľ', () async {
    await found();
    final user = await newUser('kolega');
    await expectLater(write(user), _denied);
    await expectLater(Company(user).config(), _denied);
    // Sám sa pridať nesmie.
    await expectLater(
      user.patch('members/${user.uid}', {'active': true}),
      _denied,
    );

    await company.addMember('kolega@example.com', existingUid: user.uid!);
    await write(user);
    expect((await Company(user).config())!.name, 'Firma');
    expect(await Company(user).isAdmin(), isFalse);
    await expectLater(Company(user).members(), _denied);
    await expectLater(
      user.patch('company', {
        'config': {'name': 'Y'},
      }),
      _denied,
    );
    await expectLater(user.patch('admins', {user.uid!: true}), _denied);

    final list = await company.members();
    final member = list.singleWhere((m) => m.uid == user.uid);
    await company.setActive(member, false);
    await expectLater(write(user), _denied);
    await expectLater(Company(user).config(), _denied);
  });

  test('ani správca nečíta a nemení čas kolegov', () async {
    await found();
    final user = await newUser('kolega');
    await company.addMember('kolega@example.com', existingUid: user.uid!);
    await write(user);
    await expectLater(boss.get('users/${user.uid}/entries'), _denied);
    await expectLater(boss.get('users'), _denied);
    await expectLater(write(boss, user.uid), _denied);
  });

  test('ďalší správca, sám sebe práva neodoberie', () async {
    await found();
    final user = await newUser('druhy');
    await company.addMember('druhy@example.com', existingUid: user.uid!);
    Future<Member> member() async =>
        (await company.members()).singleWhere((m) => m.uid == user.uid);
    await company.setAdmin(await member(), true);
    expect((await member()).admin, isTrue);
    expect(await Company(user).isAdmin(), isTrue);
    await expectLater(boss.patch('admins', {boss.uid!: null}), _denied);
    await company.setActive(await member(), false);
    expect(await Company(user).isAdmin(), isFalse);
    await expectLater(write(user), _denied);
  });

  test('nový používateľ dostane účet a e-mail na heslo', () async {
    await found();
    final email = mail('novy');
    await company.addMember(' ${email.toUpperCase()} ');
    final m = (await company.members()).singleWhere((m) => m.email == email);
    expect(m.active, isTrue);
    expect(m.admin, isFalse);
    if (firebase case final FakeFirebase fake) expect(fake.resets, [email]);
    await expectLater(
      company.addMember(email),
      throwsA(
        isA<FirebaseException>().having((e) => e.code, 'code', 'EMAIL_EXISTS'),
      ),
    );
    for (final bad in ['', 'bez-zavinaca']) {
      await expectLater(company.addMember(bad), throwsA(isA<UserError>()));
    }
    await expectLater(
      company.addMember(email, existingUid: 'a/b'),
      throwsA(isA<UserError>()),
    );
  });

  test('odkaz pre používateľov', () {
    const url = 'https://a-default-rtdb.europe-west1.firebasedatabase.app';
    const i = Invitation(url, 'kľúč-1');
    final link = i.link(Uri.parse('https://web.example.com/tracker/'));
    expect(link, startsWith('https://web.example.com/tracker/#firma='));
    for (final text in [link, i.code, ' $link\n', '#firma=${i.code}']) {
      expect(Invitation.parse(text)?.databaseUrl, url, reason: text);
      expect(Invitation.parse(text)?.apiKey, 'kľúč-1');
    }
    for (final bad in [
      '',
      'abc',
      'https://web.example.com/',
      const Invitation('https://example.com', 'k').code,
      const Invitation(url, '').code,
    ]) {
      expect(Invitation.parse(bad), isNull, reason: bad);
    }
  });

  group('appka', () {
    late FakeFirebase fake;
    late String link;
    setUp(() async {
      if (firebase is! FakeFirebase) return;
      fake = firebase as FakeFirebase;
      await found();
      await fake.addUser('kolega@example.com', 'heslo');
      link = Invitation(
        fake.url,
        'web-kluc',
      ).link(Uri.parse('https://web.example.com/'));
    });

    Future<AppController> open(FakeDesktop desktop) async {
      final db = memoryDb();
      final app = AppController(
        db: db,
        desktop: desktop,
        httpClient: FakeRedmine().client,
        firebaseHttp: fake.client,
      );
      addTearDown(() async {
        app.dispose();
        await db.close();
      });
      await app.init(timers: false);
      return app;
    }

    test('z odkazu sa stačí prihlásiť, ale až po pridaní', () async {
      final app = await open(FakeDesktop(isBrowser: true, invitation: link));
      expect(app.companyMode, isTrue);
      expect(app.devicesUrl, fake.url);
      Future<void> connect() => app.connectDevices(
        url: app.devicesUrl,
        key: app.devicesKey,
        email: 'kolega@example.com',
        password: 'heslo',
      );
      await expectLater(
        connect(),
        throwsA(
          isA<FirebaseException>().having(
            (e) => e.message,
            'message',
            contains('Správca vás musí pridať'),
          ),
        ),
      );
      expect(app.devices, isNull);
      await company.addMember('kolega@example.com', existingUid: 'kolega');
      await connect();
      expect(app.company?.name, 'Firma');
      expect(app.company?.redmineUrl, 'https://redmine.example.com');
      expect(app.isAdmin, isFalse);

      await fake.console('members/kolega', null);
      await app.syncDevices();
      expect(app.devicesError, contains('Správca vás musí pridať'));
    });

    test('Windows appka prijme vložený odkaz, zlý odmietne', () async {
      final app = await open(FakeDesktop());
      expect(await app.useInvitation('nieco'), isFalse);
      expect(app.companyMode, isFalse);
      expect(await app.useInvitation(link), isTrue);
      expect(app.companyMode, isTrue);
    });
  }, skip: TestFirebase() is! FakeFirebase);

  test('Redmine bez CORS sa vysvetlí', () async {
    final c = RedmineClient(
      baseUrl: 'https://redmine.example.com',
      apiKey: 'k',
      httpClient: (FakeRedmine()..intercept = (_) => throw Exception())
          .client(),
      explain: (base) async => 'CORS ${base.host}',
    );
    await expectLater(
      c.currentUser(),
      throwsA(
        isA<RedmineException>().having(
          (e) => e.message,
          'message',
          'CORS redmine.example.com',
        ),
      ),
    );
  });
}
