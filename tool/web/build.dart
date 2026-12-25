import 'dart:io';
import 'dart:isolate';

/// Zostaví webovú verziu do build/web. Výsledok beží v ľubovoľnom priečinku
/// servera, lebo všetky cesty sú relatívne.
///
/// SQLite pre prehliadač nie je v repozitári: vezme sa presne tá verzia, ku
/// ktorej patrí balík sqlite3, a overí sa odtlačkom, ktorý je v ňom.
Future<void> main() async {
  final drift = await _package('drift');
  final sqlite = await _package('sqlite3');
  File.fromUri(drift.resolve('../drift_worker.js'))
      .copySync('web/drift_worker.js');

  final hashes = File.fromUri(sqlite.resolve('src/hook/asset_hashes.dart'))
      .readAsStringSync();
  final tag = RegExp("releaseTag = '([^']+)'").firstMatch(hashes)![1]!;
  final hash = RegExp("'sqlite3.wasm':\\s*'([0-9a-f]{64})'")
      .firstMatch(hashes)![1]!;
  final wasm = File('web/sqlite3.wasm');
  if (!wasm.existsSync() || await _sha256(wasm) != hash) {
    await _run('curl', [
      '-fsSL',
      '--retry',
      '3',
      '-o',
      wasm.path,
      'https://github.com/simolus3/sqlite3.dart/releases/download/$tag/'
          'sqlite3.wasm',
    ]);
    if (await _sha256(wasm) != hash) {
      wasm.deleteSync();
      stderr.writeln('sqlite3.wasm nemá očakávaný odtlačok.');
      exit(1);
    }
  }

  await _run('flutter', [
    'build',
    'web',
    '--release',
    '--no-web-resources-cdn',
  ]);
  final index = File('build/web/index.html');
  index.writeAsStringSync(
    index.readAsStringSync().replaceFirst('href="/"', 'href="./"'),
  );
}

Future<Uri> _package(String name) async =>
    (await Isolate.resolvePackageUri(Uri.parse('package:$name/')))!;

Future<String> _sha256(File file) async {
  final r = Platform.isWindows
      ? await Process.run('certutil', ['-hashfile', file.path, 'SHA256'])
      : await Process.run('shasum', ['-a', '256', file.path]);
  return RegExp('[0-9a-f]{64}').firstMatch('${r.stdout}')?[0] ?? '';
}

Future<void> _run(String command, List<String> arguments) async {
  final p = await Process.start(
    command,
    arguments,
    mode: ProcessStartMode.inheritStdio,
    runInShell: Platform.isWindows,
  );
  final code = await p.exitCode;
  if (code != 0) exit(code);
}
