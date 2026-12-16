import 'dart:async';
import 'package:flutter/foundation.dart';
import '../comment_date_comparison.dart';

class CommentReferenceController extends ChangeNotifier {
  CommentReferenceController({required this.load, required this.allowed}) {
    retry();
  }
  final Stream<List<Map<String, dynamic>>> Function() load;
  final bool Function() allowed;
  StreamSubscription<List<Map<String, dynamic>>>? _subscription;
  List<SentCommentReference> sent = [];
  bool loading = true, failed = false, _disposed = false;
  int _generation = 0;
  List<SentCommentReference> get notices =>
      allowed() ? sent.where((item) => item.isVacationNotice).toList() : [];
  SentCommentReference? get latest {
    if (!allowed()) return null;
    for (final item in sent) {
      if (!item.isVacationNotice) return item;
    }
    return null;
  }

  SentCommentReference? baseline(String? stage) {
    // Always compare with the same confirmed follow-up shown in the sidebar.
    // Template stage names can be generic or differ from the project's label.
    return latest;
  }

  void retry() {
    final generation = ++_generation;
    _subscription?.cancel();
    loading = true;
    failed = false;
    if (_disposed || !allowed()) return;
    void failure(Object error) {
      if (_disposed || generation != _generation || !allowed()) return;
      loading = false;
      failed = true;
      sent = [];
      notifyListeners();
    }

    try {
      _subscription = load().listen((rows) {
        if (_disposed || generation != _generation || !allowed()) return;
        sent = SentCommentReference.confirmed(rows);
        loading = false;
        failed = false;
        notifyListeners();
      }, onError: failure);
    } catch (error) {
      failure(error);
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _subscription?.cancel();
    super.dispose();
  }
}
