import 'dart:async';

import 'package:flutter/widgets.dart';

import '../../core/strings.dart';
import 'state_views.dart';

enum _Phase { loading, ready, failed }

class AsyncContent<T> extends StatefulWidget {
  const AsyncContent({
    super.key,
    required this.load,
    required this.builder,
    required this.skeleton,
    this.errorTitle = 'Konten tidak dapat dimuat',
    this.errorMessage = AppStrings.genericError,
    this.timeout = const Duration(seconds: 5),
  });

  final Future<T> Function() load;
  final Widget Function(BuildContext context, T data) builder;
  final Widget skeleton;
  final String errorTitle;
  final String errorMessage;
  final Duration timeout;

  @override
  State<AsyncContent<T>> createState() => _AsyncContentState<T>();
}

class _AsyncContentState<T> extends State<AsyncContent<T>> {
  _Phase _phase = _Phase.loading;
  T? _data;
  Object? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _start();
  }

  void _start() {
    final int generation = ++_generation;
    setState(() {
      _phase = _Phase.loading;
      _error = null;
    });
    widget
        .load()
        .timeout(widget.timeout)
        .then<void>(
          (T value) {
            if (!mounted || generation != _generation) return;
            setState(() {
              _data = value;
              _phase = _Phase.ready;
            });
          },
          onError: (Object error, StackTrace stackTrace) {
            if (!mounted || generation != _generation) return;
            setState(() {
              _error = error;
              _phase = _Phase.failed;
            });
          },
        );
  }

  String _detail(Object error) {
    if (error is TimeoutException) {
      return 'Waktu tunggu habis setelah ${widget.timeout.inSeconds} detik.';
    }
    return '${error.runtimeType}: $error';
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case _Phase.loading:
        return widget.skeleton;
      case _Phase.ready:
        return widget.builder(context, _data as T);
      case _Phase.failed:
        return ErrorState(
          title: widget.errorTitle,
          message: widget.errorMessage,
          detail: _detail(_error!),
          onRetry: _start,
        );
    }
  }
}
