import 'package:material_ui/material_ui.dart';

enum ListAnimationType { slideUp, slideRight, scale, fade, slideAndScale }

class AppAnimatedListView extends StatefulWidget {
  const AppAnimatedListView({
    super.key,
    required this.itemCount,
    required this.itemBuilder,
    this.separatorBuilder,
    this.padding,
    this.physics,
    this.shrinkWrap = false,
    this.controller,
    this.animationType = ListAnimationType.slideAndScale,
    this.itemDuration = const Duration(milliseconds: 450),
    this.delayStep = const Duration(milliseconds: 50),
    this.curve = Curves.easeOutCubic,
    this.onRefresh,
    this.emptyWidget,
    this.enableAnimation = true,
    this.enableScrollAnimation = true,
    this.animateOnItemCountChange = true,
  });

  final int itemCount;

  final Widget Function(BuildContext context, int index) itemBuilder;

  final Widget Function(BuildContext context, int index)? separatorBuilder;

  final EdgeInsetsGeometry? padding;
  final ScrollPhysics? physics;
  final bool shrinkWrap;
  final ScrollController? controller;

  final ListAnimationType animationType;

  final Duration itemDuration;
  final Duration delayStep;
  final Curve curve;

  final Future<void> Function()? onRefresh;

  final Widget? emptyWidget;

  /// Initial list animation.
  final bool enableAnimation;

  /// Animation when items enter viewport while scrolling.
  final bool enableScrollAnimation;

  /// Restart initial animation when item count changes.
  final bool animateOnItemCountChange;

  @override
  State<AppAnimatedListView> createState() => _AppAnimatedListViewState();
}

class _AppAnimatedListViewState extends State<AppAnimatedListView>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animationController;

  late ScrollController _scrollController;

  final Set<int> _animatedItems = <int>{};

  static const Duration _minAnimationDuration = Duration(milliseconds: 300);

  static const Duration _maxAnimationDuration = Duration(seconds: 2);

  @override
  void initState() {
    super.initState();

    _setupScrollController();

    _animationController = AnimationController(
      vsync: this,
      duration: _calculateAnimationDuration(),
    );

    if (widget.enableAnimation) {
      _animationController.forward();
    } else {
      _animationController.value = 1;
    }
  }

  void _setupScrollController() {
    if (widget.controller != null) {
      _scrollController = widget.controller!;
    } else {
      _scrollController = ScrollController();
    }
  }

  Duration _calculateAnimationDuration() {
    final totalMilliseconds =
        widget.itemDuration.inMilliseconds +
        (widget.itemCount * widget.delayStep.inMilliseconds);

    final duration = totalMilliseconds.clamp(
      _minAnimationDuration.inMilliseconds,
      _maxAnimationDuration.inMilliseconds,
    );

    return Duration(milliseconds: duration);
  }

  @override
  void didUpdateWidget(covariant AppAnimatedListView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller == null) {
        _scrollController.dispose();
      }

      _setupScrollController();
    }

    final itemCountChanged = oldWidget.itemCount != widget.itemCount;

    final animationSettingsChanged =
        oldWidget.itemDuration != widget.itemDuration ||
        oldWidget.delayStep != widget.delayStep ||
        oldWidget.animationType != widget.animationType ||
        oldWidget.curve != widget.curve;

    final animationEnabledChanged =
        oldWidget.enableAnimation != widget.enableAnimation;

    if (itemCountChanged || animationSettingsChanged) {
      _animationController.duration = _calculateAnimationDuration();
    }

    if (!widget.enableAnimation) {
      _animationController.value = 1;
      return;
    }

    if (animationEnabledChanged && widget.enableAnimation) {
      _animationController.forward(from: 0);
      return;
    }

    if (widget.animateOnItemCountChange && itemCountChanged) {
      _animatedItems.clear();
      _animationController.forward(from: 0);
      return;
    }

    if (animationSettingsChanged) {
      _animationController.forward(from: 0);
    }
  }

  Animation<double> _createItemAnimation(int index) {
    final totalMilliseconds =
        _animationController.duration?.inMilliseconds ?? 1;

    final itemStart = index * widget.delayStep.inMilliseconds;

    final start = (itemStart / totalMilliseconds).clamp(0.0, 0.85);

    final end =
        ((itemStart + widget.itemDuration.inMilliseconds) / totalMilliseconds)
            .clamp(start + 0.05, 1.0);

    return CurvedAnimation(
      parent: _animationController,
      curve: Interval(start, end, curve: widget.curve),
    );
  }

  Widget _buildAnimatedItem(BuildContext context, int index) {
    final child = widget.itemBuilder(context, index);

    if (!widget.enableAnimation) {
      return child;
    }

    final animation = _createItemAnimation(index);

    switch (widget.animationType) {
      case ListAnimationType.slideUp:
        return _slideUp(animation, child);

      case ListAnimationType.slideRight:
        return _slideRight(animation, child);

      case ListAnimationType.scale:
        return _scale(animation, child);

      case ListAnimationType.fade:
        return _fade(animation, child);

      case ListAnimationType.slideAndScale:
        return _slideAndScale(animation, child);
    }
  }

  Widget _fade(Animation<double> animation, Widget child) {
    return FadeTransition(opacity: animation, child: child);
  }

  Widget _slideUp(Animation<double> animation, Widget child) {
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(animation);

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(position: slide, child: child),
    );
  }

  Widget _slideRight(Animation<double> animation, Widget child) {
    final slide = Tween<Offset>(
      begin: const Offset(-0.06, 0),
      end: Offset.zero,
    ).animate(animation);

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(position: slide, child: child),
    );
  }

  Widget _scale(Animation<double> animation, Widget child) {
    final scale = Tween<double>(begin: 0.96, end: 1).animate(animation);

    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(scale: scale, child: child),
    );
  }

  Widget _slideAndScale(Animation<double> animation, Widget child) {
    final slide = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(animation);

    final scale = Tween<double>(begin: 0.97, end: 1).animate(animation);

    return FadeTransition(
      opacity: animation,
      child: SlideTransition(
        position: slide,
        child: ScaleTransition(scale: scale, child: child),
      ),
    );
  }

  Widget _buildScrollAnimatedItem(BuildContext context, int index) {
    final child = _buildAnimatedItem(context, index);

    if (!widget.enableScrollAnimation) {
      return child;
    }

    return _ScrollAnimatedItem(
      key: ValueKey(index),
      controller: _scrollController,
      index: index,
      child: child,
      onAnimated: () {
        _animatedItems.add(index);
      },
    );
  }

  Widget _buildList() {
    final separatorBuilder = widget.separatorBuilder;

    if (separatorBuilder != null) {
      return ListView.separated(
        itemCount: widget.itemCount,
        padding: widget.padding,
        physics: widget.physics,
        shrinkWrap: widget.shrinkWrap,
        controller: _scrollController,
        separatorBuilder: separatorBuilder,
        itemBuilder: _buildScrollAnimatedItem,
      );
    }

    return ListView.builder(
      itemCount: widget.itemCount,
      padding: widget.padding,
      physics: widget.physics,
      shrinkWrap: widget.shrinkWrap,
      controller: _scrollController,
      itemBuilder: _buildScrollAnimatedItem,
    );
  }

  Widget _buildRefreshableList(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return RefreshIndicator(
      color: colorScheme.primary,
      backgroundColor: colorScheme.surface,
      onRefresh: widget.onRefresh!,
      child: _buildList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (widget.itemCount == 0) {
      return widget.emptyWidget ?? const SizedBox.shrink();
    }

    if (widget.onRefresh != null) {
      return _buildRefreshableList(context);
    }

    return _buildList();
  }

  @override
  void dispose() {
    if (widget.controller == null) {
      _scrollController.dispose();
    }

    _animationController.dispose();

    super.dispose();
  }
}

///
/// Handles subtle animation when an item
/// enters the visible viewport while scrolling.
///
class _ScrollAnimatedItem extends StatefulWidget {
  const _ScrollAnimatedItem({
    super.key,
    required this.controller,
    required this.index,
    required this.child,
    required this.onAnimated,
  });

  final ScrollController controller;
  final int index;
  final Widget child;
  final VoidCallback onAnimated;

  @override
  State<_ScrollAnimatedItem> createState() => _ScrollAnimatedItemState();
}

class _ScrollAnimatedItemState extends State<_ScrollAnimatedItem>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  late final Animation<double> _opacity;

  late final Animation<Offset> _slide;

  late final Animation<double> _scale;

  bool _hasAnimated = false;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );

    _opacity = CurvedAnimation(parent: _controller, curve: Curves.easeOut);

    _slide = Tween<Offset>(
      begin: const Offset(0, 0.04),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    _scale = Tween<double>(
      begin: 0.98,
      end: 1,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOutCubic));

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkVisibility();
    });

    widget.controller.addListener(_checkVisibility);
  }

  void _checkVisibility() {
    if (!mounted || _hasAnimated) {
      return;
    }

    if (!widget.controller.hasClients) {
      return;
    }

    final renderObject = context.findRenderObject();

    if (renderObject is! RenderBox) {
      return;
    }

    final position = renderObject.localToGlobal(Offset.zero);

    final screenHeight = MediaQuery.sizeOf(context).height;

    final itemTop = position.dy;
    final itemBottom = itemTop + renderObject.size.height;

    final isVisible = itemBottom > 0 && itemTop < screenHeight;

    if (isVisible) {
      _hasAnimated = true;

      widget.onAnimated();

      _controller.forward();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _opacity,
      child: SlideTransition(
        position: _slide,
        child: ScaleTransition(scale: _scale, child: widget.child),
      ),
    );
  }

  @override
  void dispose() {
    widget.controller.removeListener(_checkVisibility);

    _controller.dispose();

    super.dispose();
  }
}
