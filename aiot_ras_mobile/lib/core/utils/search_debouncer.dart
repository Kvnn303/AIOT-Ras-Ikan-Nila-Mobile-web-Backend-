import 'dart:async';

/// Delays applying search input until typing pauses.
class SearchDebouncer {
  SearchDebouncer({
    required this.onValue,
    this.duration = const Duration(milliseconds: 300),
  });

  final void Function(String value) onValue;
  final Duration duration;
  Timer? _timer;

  void schedule(String value) {
    _timer?.cancel();
    final normalized = value.trim().toLowerCase();
    _timer = Timer(duration, () => onValue(normalized));
  }

  void dispose() {
    _timer?.cancel();
    _timer = null;
  }
}
