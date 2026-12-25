import 'package:flutter/foundation.dart';

import '../redmine/redmine_client.dart';
import 'app_controller.dart';

/// Stav obrazovky Úlohy: text, filtre, výsledky a číselníky na filtre.
class IssueSearch extends ChangeNotifier {
  IssueSearch(this.app);
  final AppController app;

  String text = '';
  List<RedmineIssue> issues = const [];
  int? nextOffset;
  bool loading = false;
  String? error;

  List<Named> projects = const [];
  List<Named> trackers = const [];
  List<Named> statuses = const [];
  List<Named> priorities = const [];

  /// Členovia vybraného projektu do filtra Priradené.
  List<Named> members = const [];

  RedmineClient? _loadedFor;
  int _run = 0;
  bool _disposed = false;

  IssueFilter get filter => app.settings.filter;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> open() async {
    if (_loadedFor != app.client) {
      issues = const [];
      nextOffset = null;
    }
    await search();
    await _loadLookups();
  }

  Future<void> _loadLookups() async {
    final c = app.client;
    if (c == null || _loadedFor == c) return;
    try {
      projects = await c.projects()
        ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
      trackers = await c.trackers();
      statuses = await c.statuses();
      priorities = await c.priorities();
      _loadedFor = c;
      if (filter.projectId != null) await _loadMembers(filter.projectId!);
    } on RedmineException catch (e) {
      error ??= e.message;
    }
    _notify();
  }

  Future<void> _loadMembers(int project) async {
    try {
      members = (await app.client!.projectDetail(project)).members;
    } on RedmineException {
      members = const [];
    }
    _notify();
  }

  Future<void> setFilter(IssueFilter f) async {
    final projectChanged = f.projectId != filter.projectId;
    await app.saveSettings((s) => s.filter = f);
    if (projectChanged) {
      members = const [];
      if (f.projectId != null) _loadMembers(f.projectId!);
    }
    await search();
  }

  Future<void> search({bool more = false}) async {
    final c = app.client;
    if (c == null) return;
    final run = ++_run;
    loading = true;
    error = null;
    _notify();
    try {
      final page = await c.searchIssues(
        text,
        filter,
        offset: more ? nextOffset ?? 0 : 0,
      );
      if (run != _run) return; // medzitým sa zmenil text alebo filter
      issues = more ? [...issues, ...page.issues] : page.issues;
      nextOffset = page.nextOffset;
    } on RedmineException catch (e) {
      if (run != _run) return;
      error = e.message;
    }
    loading = false;
    _notify();
  }
}
