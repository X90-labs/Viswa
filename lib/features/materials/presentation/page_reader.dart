import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/design/app_text.dart';
import '../../../core/strings.dart';
import '../../../shared/widgets/skeleton.dart';
import '../../../shared/widgets/state_views.dart';
import '../../../shared/widgets/semantic_id.dart';
import '../../role/domain/user_role.dart';
import '../domain/material_models.dart';

class PageReaderScreen extends StatefulWidget {
  const PageReaderScreen({super.key, required this.item, required this.kind, this.audience});

  final MaterialItem item;
  final MaterialKind kind;
  final UserRole? audience;

  @override
  State<PageReaderScreen> createState() => _PageReaderScreenState();
}

class _PageReaderScreenState extends State<PageReaderScreen> {
  static const Duration _overlayHideDelay = Duration(seconds: 3);

  late final PageController _pageController = PageController();
  final TransformationController _zoom = TransformationController();
  int _page = 0;
  bool _zoomed = false;
  bool _controlsVisible = true;
  Timer? _hideTimer;

  MaterialKind get kind => widget.kind;
  int get _count => widget.item.pageCount;

  @override
  void initState() {
    super.initState();
    _zoom.addListener(_onZoomChanged);
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    _zoom.removeListener(_onZoomChanged);
    _zoom.dispose();
    _pageController.dispose();
    super.dispose();
  }

  void _onZoomChanged() {
    final bool zoomed = _zoom.value.getMaxScaleOnAxis() > 1.01;
    if (zoomed != _zoomed) setState(() => _zoomed = zoomed);
  }

  void _resetZoom() => _zoom.value = Matrix4.identity();

  void _goTo(int index) {
    if (index < 0 || index >= _count) return;
    _resetZoom();
    final bool reduce = MediaQuery.disableAnimationsOf(context);
    if (reduce) {
      _pageController.jumpToPage(index);
    } else {
      _pageController.animateToPage(
        index,
        duration: AppMotion.normal,
        curve: AppMotion.normalCurve,
      );
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    if (MediaQuery.orientationOf(context) != Orientation.landscape) return;
    _hideTimer = Timer(_overlayHideDelay, () {
      if (mounted) setState(() => _controlsVisible = false);
    });
  }

  void _toggleControls() {
    setState(() => _controlsVisible = !_controlsVisible);
    if (_controlsVisible) _scheduleHide();
  }

  Future<void> _openOverview() async {
    final int? selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      showDragHandle: true,
      builder: (BuildContext context) =>
          _OverviewSheet(item: widget.item, kind: kind, current: _page),
    );
    if (selected != null && mounted) _goTo(selected);
  }

  String get _indicator => '${kind.pageNounCapitalized} ${_page + 1} dari $_count';

  Widget _title() {
    final UserRole? audience = widget.audience;
    final Text title = Text(widget.item.title, maxLines: 1, overflow: TextOverflow.ellipsis);
    if (audience == null) return title;
    final String variant = audience.isTeacher
        ? AppStrings.lkmTeacherOnly
        : AppStrings.lkmStudentOnly;
    return SemanticId(
      audience.isTeacher ? Sid.materialsLkmTeacher : Sid.materialsLkmStudent,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          title,
          Text(variant, style: AppText.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool landscape = MediaQuery.orientationOf(context) == Orientation.landscape;
    final bool overlay = landscape;

    final Widget viewer = Container(
      color: AppColors.readerBackdrop,
      child: PageView.builder(
        controller: _pageController,
        itemCount: _count,
        physics: _zoomed ? const NeverScrollableScrollPhysics() : const PageScrollPhysics(),
        onPageChanged: (int index) {
          setState(() => _page = index);
          _resetZoom();
        },
        itemBuilder: (BuildContext context, int index) => _ZoomablePage(
          key: ValueKey<String>(widget.item.pages[index]),
          asset: widget.item.pages[index],
          label: '${kind.pageNounCapitalized} ${index + 1} dari $_count',
          aspectRatio: widget.item.aspectRatio,
          controller: index == _page ? _zoom : null,
          onTap: overlay ? _toggleControls : null,
        ),
      ),
    );

    final Widget controls = _ReaderControls(
      kind: kind,
      indicator: _indicator,
      canPrevious: _page > 0,
      canNext: _page < _count - 1,
      zoomed: _zoomed,
      onPrevious: () => _goTo(_page - 1),
      onNext: () => _goTo(_page + 1),
      onResetZoom: _resetZoom,
    );

    return Scaffold(
      appBar: AppBar(
        title: _title(),
        leading: const BackButton(),
        actions: <Widget>[
          IconButton(
            onPressed: _openOverview,
            tooltip: kind == MaterialKind.ppt ? 'Ikhtisar slide' : 'Lompat ke halaman',
            icon: const Icon(Icons.grid_view_rounded),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
      body: overlay
          ? Stack(
              children: <Widget>[
                Positioned.fill(child: viewer),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    ignoring: !_controlsVisible,
                    child: AnimatedOpacity(
                      opacity: _controlsVisible ? 1 : 0,
                      duration: AppMotion.resolve(
                        AppMotion.normal,
                        reducedMotion: MediaQuery.disableAnimationsOf(context),
                      ),
                      child: Material(
                        color: AppColors.white.withValues(alpha: 0.92),
                        child: controls,
                      ),
                    ),
                  ),
                ),
              ],
            )
          : Column(
              children: <Widget>[
                Expanded(child: viewer),
                Material(
                  color: AppColors.white,
                  child: SafeArea(top: false, child: controls),
                ),
              ],
            ),
    );
  }
}

class _ReaderControls extends StatelessWidget {
  const _ReaderControls({
    required this.kind,
    required this.indicator,
    required this.canPrevious,
    required this.canNext,
    required this.zoomed,
    required this.onPrevious,
    required this.onNext,
    required this.onResetZoom,
  });

  final MaterialKind kind;
  final String indicator;
  final bool canPrevious;
  final bool canNext;
  final bool zoomed;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onResetZoom;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          IconButton.filledTonal(
            onPressed: canPrevious ? onPrevious : null,
            tooltip: '${kind.pageNounCapitalized} sebelumnya',
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Semantics(
              liveRegion: true,
              label: indicator,
              excludeSemantics: true,
              child: Text(
                indicator,
                textAlign: TextAlign.center,
                style: AppText.cardTitle.copyWith(fontFeatures: AppText.tabular),
              ),
            ),
          ),
          if (zoomed)
            IconButton(
              onPressed: onResetZoom,
              tooltip: 'Setel ulang zoom',
              icon: const Icon(Icons.zoom_out_map_rounded),
            ),
          IconButton.filledTonal(
            onPressed: canNext ? onNext : null,
            tooltip: '${kind.pageNounCapitalized} berikutnya',
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class _ZoomablePage extends StatefulWidget {
  const _ZoomablePage({
    super.key,
    required this.asset,
    required this.label,
    required this.aspectRatio,
    required this.controller,
    required this.onTap,
  });

  final String asset;
  final String label;
  final double aspectRatio;
  final TransformationController? controller;
  final VoidCallback? onTap;

  @override
  State<_ZoomablePage> createState() => _ZoomablePageState();
}

class _ZoomablePageState extends State<_ZoomablePage> {
  static const double _doubleTapScale = 2.5;
  Offset _lastDoubleTap = Offset.zero;

  void _toggleZoom() {
    final TransformationController? c = widget.controller;
    if (c == null) return;
    if (c.value.getMaxScaleOnAxis() > 1.01) {
      c.value = Matrix4.identity();
    } else {
      final Offset p = _lastDoubleTap;
      c.value = Matrix4.identity()
        ..translateByDouble(-p.dx * (_doubleTapScale - 1), -p.dy * (_doubleTapScale - 1), 0, 1)
        ..scaleByDouble(_doubleTapScale, _doubleTapScale, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.label,
      image: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: widget.onTap,
        onDoubleTapDown: (TapDownDetails d) => _lastDoubleTap = d.localPosition,
        onDoubleTap: _toggleZoom,
        child: InteractiveViewer(
          transformationController: widget.controller,
          minScale: 1,
          maxScale: 4,
          child: Center(
            child: AspectRatio(
              aspectRatio: widget.aspectRatio,
              child: PageImage(asset: widget.asset, fit: BoxFit.contain, label: widget.label),
            ),
          ),
        ),
      ),
    );
  }
}

class PageImage extends StatefulWidget {
  const PageImage({
    super.key,
    required this.asset,
    required this.label,
    this.fit = BoxFit.contain,
    this.cacheWidth,
    this.timeout = const Duration(seconds: 5),
  });

  final String asset;
  final String label;
  final BoxFit fit;
  final int? cacheWidth;
  final Duration timeout;

  @override
  State<PageImage> createState() => _PageImageState();
}

class _PageImageState extends State<PageImage> {
  int _attempt = 0;
  bool _loaded = false;
  bool _timedOut = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    _timedOut = false;
    _timer = Timer(widget.timeout, () {
      if (mounted && !_loaded) setState(() => _timedOut = true);
    });
  }

  void _retry() {
    imageCache.evict(AssetImage(widget.asset));
    setState(() {
      _attempt++;
      _loaded = false;
      _startTimer();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Widget _failure(Object? error) => ErrorState(
    title: '${widget.label} tidak dapat dimuat',
    message: AppStrings.assetError,
    detail: '${widget.asset}\n${error ?? 'waktu tunggu habis'}',
    onRetry: _retry,
    compact: true,
  );

  @override
  Widget build(BuildContext context) {
    if (_timedOut && !_loaded) return _failure(null);
    return Image.asset(
      widget.asset,
      key: ValueKey<int>(_attempt),
      fit: widget.fit,
      cacheWidth: widget.cacheWidth,
      filterQuality: FilterQuality.medium,
      gaplessPlayback: true,
      excludeFromSemantics: true,
      frameBuilder: (BuildContext context, Widget child, int? frame, bool syncLoaded) {
        if (frame != null || syncLoaded) {
          if (!_loaded) {
            WidgetsBinding.instance.addPostFrameCallback((Duration _) {
              if (mounted) setState(() => _loaded = true);
            });
          }
          return child;
        }
        return const SkeletonFrame(child: SkeletonBox(radius: AppRadius.xs));
      },
      errorBuilder: (BuildContext context, Object error, StackTrace? stack) {
        _timer?.cancel();
        return _failure(error);
      },
    );
  }
}

class _OverviewSheet extends StatelessWidget {
  const _OverviewSheet({required this.item, required this.kind, required this.current});

  final MaterialItem item;
  final MaterialKind kind;
  final int current;

  @override
  Widget build(BuildContext context) {
    final double width = MediaQuery.sizeOf(context).width;
    final int columns = width >= 840 ? 5 : (width >= 600 ? 4 : 3);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.md),
          child: Align(
            alignment: Alignment.centerLeft,
            child: Semantics(
              header: true,
              child: Text(
                kind == MaterialKind.ppt ? 'Ikhtisar slide' : 'Lompat ke halaman',
                style: AppText.sectionTitle,
              ),
            ),
          ),
        ),
        Flexible(
          child: GridView.builder(
            padding: const EdgeInsets.fromLTRB(AppSpacing.lg, 0, AppSpacing.lg, AppSpacing.xxl),
            shrinkWrap: true,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: columns,
              crossAxisSpacing: AppSpacing.md,
              mainAxisSpacing: AppSpacing.md,
              childAspectRatio: item.aspectRatio * 0.82,
            ),
            itemCount: item.pageCount,
            itemBuilder: (BuildContext context, int index) {
              final bool selected = index == current;
              return Semantics(
                button: true,
                selected: selected,
                label:
                    '${kind.pageNounCapitalized} ${index + 1}${selected ? ', sedang dibuka' : ''}',
                excludeSemantics: true,
                onTap: () => Navigator.of(context).pop(index),
                child: InkWell(
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                  onTap: () => Navigator.of(context).pop(index),
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: selected ? AppColors.primary : AppColors.border,
                        width: selected ? 2.5 : 1,
                      ),
                    ),
                    child: Column(
                      children: <Widget>[
                        Expanded(
                          child: ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(AppRadius.sm),
                            ),
                            child: PageImage(
                              asset: item.pages[index],
                              label: '${kind.pageNounCapitalized} ${index + 1}',
                              cacheWidth: 240,
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                          child: Text(
                            '${index + 1}',
                            style: AppText.caption.copyWith(
                              fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                              color: selected ? AppColors.deep : AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}
