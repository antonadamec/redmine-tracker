/// Chyba synchronizácie s vetou pre človeka.
class SyncException implements Exception {
  const SyncException(
    this.message, {
    this.signedOut = false,
    this.denied = false,
  });
  final String message;

  /// Úložisko prístup nepovolilo.
  final bool denied;

  /// Prihlásenie už neplatí, treba sa prihlásiť znova.
  final bool signedOut;
  @override
  String toString() => message;
}

/// Záznam sa medzitým zmenil, podmienený zápis sa neurobil.
class SyncConflict implements Exception {}

/// Miesto, cez ktoré sa stretávajú zariadenia jedného človeka: vlastná
/// databáza Firebase alebo firemný server. Pravidlá zlučovania sú v
/// `DeviceSync`, tu je len čítanie a zápis.
///
/// Záznam je uzol s poľom `at`. To prideľuje úložisko a rastie s každým
/// zápisom, takže podľa neho vidno, čo sa zmenilo a čo je nové.
abstract interface class SyncStore {
  /// Čie údaje tu sú. Iná hodnota = začína sa odznova.
  String get account;

  /// Overí, že sa úložisko dá bezpečne použiť.
  Future<void> check();

  /// Všetky záznamy, alebo len tie s `at` aspoň [since].
  Future<Object?> entries([int? since]);

  /// Záznam a značka verzie na podmienený zápis.
  Future<(Object?, String)> entry(String uid);

  /// Zapíše záznam, len ak sa od [tag] nezmenil, inak [SyncConflict]. Vráti
  /// zapísanú hodnotu.
  Future<Object?> putEntry(String uid, String tag, Map<String, Object?> body);

  /// Zapíše nové záznamy a vráti ich zapísané hodnoty.
  Future<Object?> putEntries(Map<String, Map<String, Object?>> bodies);

  /// Oznámi ostatným zariadeniam nové záznamy, ak to úložisko nerobí samo.
  Future<void> announce(String deviceId);

  /// Zmení sa pri každom zápise nastavení.
  Future<String> settingsVersion();
  Future<Object?> settings();
  Future<void> putSettings(Map<String, Object?> nodes, String deviceId);

  /// ID zariadenia pri každej zmene, null = nevie sa ktoré. Prvá udalosť
  /// príde hneď po pripojení. Prúd skončí, keď sa spojenie preruší.
  Stream<String?> watch();

  void close();
}
