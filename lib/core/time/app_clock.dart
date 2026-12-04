import 'dart:async';

abstract interface class PeriodicHandle {
  void cancel();
}

abstract interface class AppClock {
  Duration now();

  PeriodicHandle every(Duration interval, void Function() onTick);
}

class SystemClock implements AppClock {
  SystemClock() {
    _watch.start();
  }

  final Stopwatch _watch = Stopwatch();

  @override
  Duration now() => _watch.elapsed;

  @override
  PeriodicHandle every(Duration interval, void Function() onTick) {
    return _TimerHandle(Timer.periodic(interval, (Timer _) => onTick()));
  }
}

class _TimerHandle implements PeriodicHandle {
  _TimerHandle(this._timer);

  final Timer _timer;

  @override
  void cancel() => _timer.cancel();
}
