import 'package:flutter/widgets.dart';

class DeferredBuild extends StatefulWidget {
  const DeferredBuild({super.key, required this.skeleton, required this.builder});

  final Widget skeleton;
  final WidgetBuilder builder;

  @override
  State<DeferredBuild> createState() => _DeferredBuildState();
}

class _DeferredBuildState extends State<DeferredBuild> {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((Duration _) {
      if (mounted) setState(() => _ready = true);
    });
  }

  @override
  Widget build(BuildContext context) => _ready ? widget.builder(context) : widget.skeleton;
}
