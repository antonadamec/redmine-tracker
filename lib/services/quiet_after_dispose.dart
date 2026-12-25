import 'package:flutter/foundation.dart';

/// Rozbehnutá synchronizácia alebo načítanie môže skončiť až po prepnutí
/// firmy. Vtedy už nemá komu čo oznámiť.
mixin QuietAfterDispose on ChangeNotifier {
  bool _disposed = false;
  bool get disposed => _disposed;

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    super.dispose();
  }
}
