import 'package:di_cqur/core/utils/app_exports.dart';

class MarqueeTextView extends StatefulWidget {
  final String text;
  final TextStyle? style;

  const MarqueeTextView({super.key, required this.text, this.style});

  @override
  State<MarqueeTextView> createState() => _MarqueeTextViewState();
}

class _MarqueeTextViewState extends State<MarqueeTextView>
    with WidgetsBindingObserver {
  final ScrollController _scrollController = ScrollController();

  bool _shouldScroll = false;
  bool _isScrolling = false;

  int _runId = 0;

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addObserver(this);

    _scheduleStart();
  }

  @override
  void didUpdateWidget(covariant MarqueeTextView oldWidget) {
    super.didUpdateWidget(oldWidget);

    if (oldWidget.text != widget.text || oldWidget.style != widget.style) {
      _restart();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!mounted) return;

    if (state == AppLifecycleState.resumed) {
      _restart();
    } else if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive ||
        state == AppLifecycleState.hidden) {
      _stop();
    }
  }

  void _scheduleStart() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      // Wait one additional frame so the parent Row/Expanded
      // has its final width.
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        _checkOverflow();
      });
    });
  }

  void _checkOverflow() {
    if (!mounted || !_scrollController.hasClients) {
      return;
    }

    final maxScroll = _scrollController.position.maxScrollExtent;

    final shouldScroll = maxScroll > 0;

    if (mounted && _shouldScroll != shouldScroll) {
      setState(() {
        _shouldScroll = shouldScroll;
      });
    }

    if (shouldScroll) {
      _startScrolling();
    }
  }

  Future<void> _startScrolling() async {
    if (_isScrolling ||
        !_shouldScroll ||
        !mounted ||
        !_scrollController.hasClients) {
      return;
    }

    _isScrolling = true;

    final currentRunId = ++_runId;

    try {
      while (mounted &&
          currentRunId == _runId &&
          _shouldScroll &&
          _scrollController.hasClients) {
        final maxScroll = _scrollController.position.maxScrollExtent;

        if (maxScroll <= 0) break;

        // Wait before starting.
        await Future.delayed(const Duration(seconds: 2));

        if (!_canContinue(currentRunId)) break;

        // Scroll to end.
        final duration = Duration(
          milliseconds: (maxScroll * 35).clamp(500, 30000).round(),
        );

        await _scrollController.animateTo(
          maxScroll,
          duration: duration,
          curve: Curves.linear,
        );

        if (!_canContinue(currentRunId)) break;

        // Stay at end.
        await Future.delayed(const Duration(seconds: 1));

        if (!_canContinue(currentRunId)) break;

        // Return to beginning.
        await _scrollController.animateTo(
          0,
          duration: const Duration(milliseconds: 600),
          curve: Curves.easeOut,
        );
      }
    } catch (_) {
      // Navigation can detach the ScrollController.
      // Ignore safely.
    } finally {
      if (currentRunId == _runId) {
        _isScrolling = false;
      }
    }
  }

  bool _canContinue(int runId) {
    return mounted &&
        runId == _runId &&
        _shouldScroll &&
        _scrollController.hasClients;
  }

  void _stop() {
    _runId++;
    _isScrolling = false;

    if (_scrollController.hasClients) {
      try {
        _scrollController.jumpTo(0);
      } catch (_) {}
    }
  }

  void _restart() {
    _stop();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;

        _checkOverflow();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    // IMPORTANT:
    // No LayoutBuilder here.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      controller: _scrollController,
      physics: _shouldScroll
          ? const NeverScrollableScrollPhysics()
          : const BouncingScrollPhysics(),
      child: Text(
        widget.text,
        maxLines: 1,
        softWrap: false,
        overflow: TextOverflow.visible,
        style: widget.style,
      ),
    );
  }

  @override
  void dispose() {
    _runId++;

    WidgetsBinding.instance.removeObserver(this);

    _scrollController.dispose();

    super.dispose();
  }
}
