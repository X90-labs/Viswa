import 'package:app/core/time/app_clock.dart';

class _FakeHandle implements PeriodicHandle {
  _FakeHandle(this.clock, this.interval, this.callback, this.nextAt);

  final FakeClock clock;
  final Duration interval;
  final void Function() callback;
  Duration nextAt;
  bool active = true;

  @override
  void cancel() {
    active = false;
    clock._handles.remove(this);
  }
}

class FakeClock implements AppClock {
  Duration _now = Duration.zero;
  final List<_FakeHandle> _handles = <_FakeHandle>[];

  int get activeTimers => _handles.length;

  @override
  Duration now() => _now;

  @override
  PeriodicHandle every(Duration interval, void Function() onTick) {
    final _FakeHandle handle = _FakeHandle(this, interval, onTick, _now + interval);
    _handles.add(handle);
    return handle;
  }

  void advance(Duration amount) {
    final Duration target = _now + amount;
    while (true) {
      _FakeHandle? next;
      for (final _FakeHandle handle in _handles) {
        if (handle.active &&
            handle.nextAt <= target &&
            (next == null || handle.nextAt < next.nextAt)) {
          next = handle;
        }
      }
      if (next == null) break;
      _now = next.nextAt;
      next.nextAt += next.interval;
      next.callback();
    }
    _now = target;
  }

  void advanceSeconds(num seconds) => advance(Duration(milliseconds: (seconds * 1000).round()));
}
