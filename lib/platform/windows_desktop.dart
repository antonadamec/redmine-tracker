import 'dart:ffi';
import 'dart:io';
import 'dart:typed_data';

import 'package:ffi/ffi.dart';
import 'package:file_selector/file_selector.dart';
import 'package:flutter/services.dart' show MethodChannel;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:nativeapi/nativeapi.dart' as na;
import 'package:nativeapi_flutter/nativeapi_flutter.dart';
import 'package:path/path.dart' as p;
import 'package:win32/win32.dart'
    show GetLastInputInfo, GetTickCount, LASTINPUTINFO;

import '../services/entry_service.dart' show UserError;
import '../services/timer_service.dart';
import 'desktop.dart';

/// Argument, s ktorým appku spúšťa Windows po prihlásení. Číta ho aj natívny
/// spúšťač (windows/runner/main.cpp), ktorý vtedy okno neukáže.
const hiddenArgument = '--hidden';

const _appId = 'redmine_tracker';

/// Bežiaca appka na Windows: okno, ikona v lište, skratka, nečinnosť, zámok.
class WindowsDesktop implements Desktop {
  WindowsDesktop._(this.window);

  /// Bežiaca inštancia, null pred [start].
  static WindowsDesktop? instance;

  final Window window;
  final _storage = const FlutterSecureStorage();
  final _session = const MethodChannel('redmine_tracker/session');

  TrayIcon? _tray;
  TrayActions? _actions;
  TrayState? _state;

  /// Natívna ponuka drží odkazy na položky, preto ostávajú nažive tu.
  List<MenuItem> _items = const [];
  Menu? _menu;

  ShortcutId? _shortcut;
  void Function()? _onHotkey;

  /// Pripraví okno. Vráti null, ak už appka beží; tá druhá sa vtedy ukáže.
  static WindowsDesktop? start(List<String> arguments) {
    final app = Application.instance;
    if (!app.requestSingleInstanceLock(_appId, arguments)) return null;
    final window = WindowManager.instance.getCurrent();
    if (window == null) throw StateError('Okno appky sa nenašlo.');
    app.setPrimaryWindow(window);
    window
      ..titleBarStyle = TitleBarStyle.hidden
      ..minimumSize = const na.Size(width: 1040, height: 640)
      ..center();
    final desktop = instance = WindowsDesktop._(window);
    app.addListener((event) {
      if (event is ApplicationSecondInstanceEvent) desktop.showWindow();
    });
    na.ShortcutManager.instance.addListener((event) {
      if (event is ShortcutActivatedEvent &&
          event.shortcutId == desktop._shortcut) {
        desktop._onHotkey?.call();
      }
    });
    return desktop;
  }

  /// Zapne ikonu v lište a zatváranie okna do nej.
  void attach(TrayActions actions, {required bool Function() closeToTray}) {
    _actions = actions;
    window.addListener((event) {
      if (event is WindowCloseRequestedEvent) {
        event.request.cancel();
        // Bez ikony by sa skrytá appka nedala vrátiť.
        closeToTray() && _tray != null ? window.hide() : actions.quit();
      }
    });
    _tray = TrayIcon.create()
      ?..setContextMenuTrigger(ContextMenuTrigger.rightClicked)
      ..addListener((event) {
        if (event is TrayIconClickedEvent) actions.open();
      });
    final state = _state;
    _state = null;
    if (state != null) updateTray(state);
    _tray?.setVisible(true);
  }

  @override
  bool get isBrowser => false;
  @override
  Uri? get webAddress => null;
  @override
  Uri? get server => null;
  @override
  Map<String, String> get sessionHeaders => const {};
  @override
  void leave(String path) {}
  @override
  String? get invitation => null;
  @override
  Future<String?> explainUnreachable(Uri redmine) async => null;

  // ---- nečinnosť

  @override
  DateTime lastInput(DateTime now) => using((arena) {
    final info = arena<LASTINPUTINFO>()..ref.cbSize = sizeOf<LASTINPUTINFO>();
    if (!GetLastInputInfo(info)) return now;
    return now.subtract(inputAge(GetTickCount(), info.ref.dwTime));
  });

  @override
  void onSession(void Function(SessionEvent) listener) =>
      _session.setMethodCallHandler((call) async {
        final event = SessionEvent.values.asNameMap()[call.method];
        if (event != null) listener(event);
      });

  // ---- tajomstvá

  @override
  Future<String?> readSecret(Secret secret) =>
      _storage.read(key: secret.storageKey);

  @override
  Future<void> writeSecret(Secret secret, String? value) => value == null
      ? _storage.delete(key: secret.storageKey)
      : _storage.write(key: secret.storageKey, value: value);

  // ---- okno

  @override
  void showWindow() {
    if (window.isMinimized) window.restore();
    window
      ..show()
      ..focus();
  }

  @override
  void quit() {
    _tray?.setVisible(false);
    Application.instance.quit(0);
  }

  @override
  void openUrl(String url) => UrlOpener.instance.open(url);

  @override
  Future<String?> saveFile(
    String name,
    String mimeType,
    Uint8List bytes,
  ) async {
    final extension = p.extension(name);
    final location = await getSaveLocation(
      suggestedName: name,
      acceptedTypeGroups: [
        XTypeGroup(
          label: extension.substring(1).toUpperCase(),
          extensions: [extension.substring(1)],
        ),
      ],
    );
    if (location == null) return null;
    var path = location.path;
    if (p.extension(path).toLowerCase() != extension) {
      // Windows príponu sám nedoplní a na prepísanie sa pýtal len pri názve
      // bez nej.
      path += extension;
      if (File(path).existsSync()) {
        throw UserError('Súbor ${p.basename(path)} už existuje.');
      }
    }
    try {
      await File(path).writeAsBytes(bytes, flush: true);
    } on FileSystemException {
      throw UserError(
        'Súbor ${p.basename(path)} sa nepodarilo uložiť. Nie je otvorený '
        'v inom programe?',
      );
    }
    return p.basename(path);
  }

  @override
  String get deviceName => Platform.localHostname;

  @override
  bool setHotkey(String? accelerator, void Function() onPressed) {
    final manager = na.ShortcutManager.instance;
    if (_shortcut case final id?) manager.unregisterWithId(id);
    _shortcut = null;
    _onHotkey = onPressed;
    if (accelerator == null) return true;
    final shortcut = manager.registerWithOptions(
      ShortcutOptions(
        accelerator: accelerator,
        description: 'Štart a stop časovača',
        scope: ShortcutScope.global,
        enabled: true,
      ),
    );
    _shortcut = shortcut?.id;
    return shortcut != null;
  }

  @override
  bool setAutostart(bool enabled) {
    final launch = LaunchAtLogin.createWithIdAndDisplayName(
      _appId,
      'Redmine Tracker',
    );
    if (launch == null) return false;
    if (!enabled) return !launch.isEnabled || launch.disable();
    return launch.setProgram(Platform.resolvedExecutable, [hiddenArgument]) &&
        launch.enable();
  }

  // ---- ikona v lište

  bool get trayVisible => _tray?.isVisible() ?? false;

  @override
  void updateTray(TrayState state) {
    final old = _state;
    _state = state;
    final tray = _tray, actions = _actions;
    if (tray == null || actions == null) return;
    if (old?.running != state.running) {
      tray.icon = ImageAsset.fromAsset(
        state.running
            ? 'assets/icons/tray_running.png'
            : 'assets/icons/tray.png',
      );
    }
    if (old?.tooltip != state.tooltip) {
      // Windows zobrazí najviac 127 znakov.
      final t = state.tooltip;
      tray.setTooltip(t.length > 127 ? '${t.substring(0, 126)}…' : t);
    }
    if (old?.menuKey != state.menuKey) _buildMenu(tray, state, actions);
  }

  void _buildMenu(TrayIcon tray, TrayState state, TrayActions actions) {
    final menu = Menu.create();
    if (menu == null) return;
    final items = <MenuItem>[];
    void add(String label, void Function()? onClick) {
      // Znak & by Windows bral ako podčiarknutie písmena.
      final item = MenuItem.createWithLabelAndType(
        label.replaceAll('&', '&&'),
        MenuItemType.normal,
      );
      if (item == null) return;
      item.isEnabled = onClick != null;
      item.addListener((event) {
        if (event is MenuItemClickedEvent) onClick?.call();
      });
      items.add(item);
      menu.addItem(item);
    }

    add(state.title, null);
    add(state.toggleLabel, state.canToggle ? actions.toggle : null);
    if (state.recent.isNotEmpty) {
      menu.addSeparator();
      add('Prepnúť na', null);
      for (final (id, label) in state.recent) {
        add(label, () => actions.startIssue(id));
      }
    }
    menu.addSeparator();
    add('Otvoriť', actions.open);
    add('Ukončiť', actions.quit);
    tray.setContextMenu(menu);
    _menu?.dispose();
    for (final item in _items) {
      item.dispose();
    }
    _menu = menu;
    _items = items;
  }
}

/// Čas od poslednej aktivity. Počítadlo Windows má 32 bitov a po 49 dňoch
/// začne od nuly.
Duration inputAge(int tickNow, int tickInput) =>
    Duration(milliseconds: (tickNow - tickInput) & 0xFFFFFFFF);
