import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../data/database.dart';
import '../platform/desktop.dart';
import '../services/app_controller.dart';
import '../services/entry_service.dart' show UserError;
import '../services/quiet_after_dispose.dart';
import '../services/sync_store.dart';
import 'server_client.dart';
import 'workplace.dart';

/// Kde appka práve pracuje: súkromne, alebo v niektorej firme z firemného
/// servera. Každá firma má v zariadení vlastnú databázu, takže sa záznamy ani
/// časovače dvoch firiem nemôžu pomiešať.
class Workspaces extends ChangeNotifier with QuietAfterDispose {
  Workspaces({
    required this.home,
    required this.desktop,
    required this.openDatabase,
    this.serverHttp,
    this.httpClient,
    this.firebaseHttp,
    this.poll = const Duration(seconds: 3),
  });

  /// Databáza súkromného použitia. Sú v nej aj nastavenia zariadenia.
  final AppDatabase home;
  final Desktop desktop;
  final Future<AppDatabase> Function(String name) openDatabase;
  final http.Client Function()? serverHttp, httpClient, firebaseHttp;

  /// Ako často sa appka pýta, či ju človek v prehliadači už potvrdil.
  final Duration poll;

  static const _urlKey = 'server.url';
  static const _accountKey = 'server.account';
  static const _companyKey = 'server.company';

  late AppController app;
  ServerClient? server;
  ServerAccount? account;

  /// Token na serveri už neplatí. Údaje v zariadení ostávajú.
  bool signedOut = false;

  /// Prihlásenie, ktoré čaká na potvrdenie v prehliadači.
  ServerConnect? connecting;

  final _databases = <String, AppDatabase>{};
  Timer? _checks;
  bool _timers = true;

  /// Tracker otvorený na stránke servera. Súkromné použitie tam nie je.
  bool get onServer => desktop.server != null;

  int? get companyId => app.workplace?.company.id;
  List<ServerCompany> get companies => account?.companies ?? const [];
  Iterable<ServerCompany> get active => companies.where((c) => c.active);

  Future<void> init({bool timers = true}) async {
    _timers = timers;
    if (desktop.server case final page?) {
      server = ServerClient(
        page,
        httpClient: serverHttp?.call(),
        sessionHeaders: () => desktop.sessionHeaders,
      );
      account = await server!.me();
      if (active.isEmpty) {
        throw const ServerException('Zatiaľ nemáte prístup do žiadnej firmy.');
      }
    } else {
      await _restore();
    }
    final last = int.tryParse(await home.pref(_companyKey) ?? '');
    app = await _create(
      active.where((c) => c.id == last).firstOrNull ??
          (onServer ? active.first : null),
    );
    if (!onServer) unawaited(refresh());
    if (timers) {
      _checks = Timer.periodic(
        const Duration(minutes: 15),
        (_) => unawaited(refresh()),
      );
    }
  }

  @override
  void dispose() {
    _checks?.cancel();
    connecting = null;
    app.dispose();
    server?.close();
    super.dispose();
  }

  Future<void> _restore() async {
    final url = await home.pref(_urlKey);
    final saved = await home.pref(_accountKey);
    if (url == null || saved == null) return;
    account = ServerAccount.fromJson(jsonDecode(saved) as Map);
    String? token;
    try {
      token = await desktop.readSecret(Secret.serverToken);
    } catch (_) {
      // Úložisko sa nedá prečítať, treba sa prihlásiť znova.
    }
    server = ServerClient(
      Uri.parse(url),
      token: token ?? '',
      httpClient: serverHttp?.call(),
    );
    signedOut = token == null;
  }

  // ---- prepínanie

  Future<AppController> _create(ServerCompany? company) async {
    final account = this.account, server = this.server;
    final next = company == null || account == null || server == null
        ? AppController(
            db: home,
            desktop: desktop,
            httpClient: httpClient,
            firebaseHttp: firebaseHttp,
          )
        : AppController(
            db: await _database(company.id),
            home: home,
            desktop: desktop,
            httpClient: serverHttp,
            firebaseHttp: firebaseHttp,
            workplace: Workplace(
              server: server,
              userId: account.id,
              company: company,
              onAccessLost: () => unawaited(refresh()),
            ),
          );
    await next.init(timers: _timers);
    return next;
  }

  /// Databázy sa až do konca nezatvárajú, môže do nich ešte dobiehať zápis.
  Future<AppDatabase> _database(int companyId) async {
    final host = server!.base.authority.replaceAll(RegExp('[^a-z0-9.]'), '_');
    final name = 'firma-$host-${account!.id}-$companyId';
    return _databases[name] ??= await openDatabase(name);
  }

  /// Prepne do firmy, alebo s null do súkromného použitia. Bežiaci časovač
  /// treba predtým zastaviť, v inej firme by ho nebolo vidno.
  Future<void> open(int? id) => _inTurn(() async {
    if (id == companyId) return;
    final company = active.where((c) => c.id == id).firstOrNull;
    if (company == null && (id != null || onServer)) {
      throw const UserError('Do tejto firmy nemáte prístup.');
    }
    await app.syncDevices().timeout(
      const Duration(seconds: 5),
      onTimeout: () {},
    );
    await _use(company);
  });

  Future<void> _use(ServerCompany? company) async {
    final old = app;
    app = await _create(company);
    await home.setPref(_companyKey, company?.id.toString());
    notifyListeners();
    old.dispose();
  }

  Future<void> _turn = Future.value();

  /// Prepnutie, obnovenie konta a odhlásenie sa nesmú prekrývať, každé
  /// vymieňa [app].
  Future<void> _inTurn(Future<void> Function() action) {
    final result = _turn.then((_) => action());
    _turn = result.catchError((_) {});
    return result;
  }

  // ---- konto

  /// Zistí, či sa zmenili firmy, prístup alebo adresa Redmine.
  Future<void> refresh() async {
    final server = this.server;
    if (server == null || signedOut) return;
    try {
      await _accept(await server.me());
    } on SyncException catch (e) {
      if (!e.signedOut || disposed || server != this.server) return;
      if (onServer) return desktop.leave('/');
      signedOut = true;
      notifyListeners();
    }
  }

  Future<void> _accept(ServerAccount next) => _inTurn(() async {
    if (disposed || server == null) return;
    account = next;
    if (!onServer) await home.setPref(_accountKey, jsonEncode(next));
    if (app.workplace != null) {
      final company = companies.where((c) => c.id == companyId).firstOrNull;
      if (company == null || !company.active) {
        final name = app.workplace!.company.name;
        if (onServer) return desktop.leave('/');
        await _use(null);
        app.notice.value = 'Do firmy $name už nemáte prístup.';
      } else {
        await app.updateCompany(company);
      }
    }
    notifyListeners();
  });

  /// Otvorí v prehliadači prihlásenie na server a počká na potvrdenie. Heslo
  /// ani kód z autentifikátora sa do appky nezadáva.
  Future<void> signIn(String url) async {
    final client = ServerClient(
      ServerClient.parseUrl(url),
      httpClient: serverHttp?.call(),
    );
    final ServerConnect waiting;
    try {
      waiting = connecting = await client.connect(desktop.deviceName);
      notifyListeners();
      desktop.openUrl(waiting.url);
      while (connecting == waiting) {
        await Future<void>.delayed(poll);
        if (connecting != waiting) break;
        try {
          if (await client.finishConnect(waiting)) break;
        } on ServerException catch (e) {
          // Výpadok siete prihlásenie nezruší, skončí až vypršaním.
          if (e.status != 0) rethrow;
        }
      }
      if (client.token == null) return client.close();
      final next = await client.me();
      await _inTurn(() => _signedIn(client, next));
      desktop.showWindow();
    } catch (_) {
      if (server != client) client.close();
      rethrow;
    } finally {
      connecting = null;
      notifyListeners();
    }
  }

  Future<void> _signedIn(ServerClient client, ServerAccount next) async {
    final same = account?.id == next.id && server?.base == client.base;
    await desktop.writeSecret(Secret.serverToken, client.token);
    await home.setPref(_urlKey, '${client.base}');
    server?.close();
    server = client;
    signedOut = false;
    account = next;
    await home.setPref(_accountKey, jsonEncode(next));
    final stay = same
        ? active.where((c) => c.id == companyId).firstOrNull
        : null;
    // Súkromný časovač by po prepnutí bežal bez dozoru.
    if (app.workplace != null || app.timer.running == null) {
      await _use(stay ?? active.firstOrNull);
    }
  }

  void cancelSignIn() {
    connecting = null;
    notifyListeners();
  }

  Future<void> join(String key) async {
    if (key.trim().isEmpty) throw const UserError('Zadajte kľúč firmy.');
    await _accept(await server!.join(key.trim()));
  }

  /// Odhlási toto zariadenie a zmaže z neho údaje firiem. Na serveri ostanú,
  /// preto tam najprv musí byť všetko.
  Future<void> signOut() => _inTurn(() async {
    await app.syncDevices();
    final databases = [for (final c in active) (c, await _database(c.id))];
    for (final (company, db) in databases) {
      if ((await db.select(db.entryChanges).get()).isNotEmpty) {
        throw UserError(
          'Vo firme ${company.name} je čas, ktorý ešte nie je na serveri. '
          'Prepnite sa do nej, počkajte na synchronizáciu a skúste to znova.',
        );
      }
    }
    final server = this.server!;
    if (onServer) {
      await server.signOut();
      app.dispose();
      for (final (_, db) in databases) {
        await db.erase();
      }
      return desktop.leave('/');
    }
    try {
      await server.signOut();
    } on SyncException {
      // Zariadenie sa dá odhlásiť aj v konte na webe.
    }
    this.server = null;
    account = null;
    signedOut = false;
    await _use(null);
    server.close();
    for (final (_, db) in databases) {
      await db.erase();
    }
    await desktop.writeSecret(Secret.serverToken, null);
    await home.setPref(_urlKey, null);
    await home.setPref(_accountKey, null);
    notifyListeners();
  });
}
