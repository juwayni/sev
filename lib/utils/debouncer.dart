import 'dart:async';

class Debouncer {
  Timer? _timer;
  VoidCallback? _callback;

  void run(VoidCallback action) {
    _timer?.cancel();
    _callback = action;
    _timer = Timer(const Duration(milliseconds: 60), () {
      _callback?.call();
      _callback = null;
      _timer = null;
    });
  }

  void cancel() {
    _timer?.cancel();
    _timer = null;
    _callback = null;
  }

  void flush() {
    if (_timer != null && _timer!.isActive) {
      _timer!.cancel();
      _timer = null;
      _callback?.call();
      _callback = null;
    }
  }
}

typedef VoidCallback = void Function();
