import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/services.dart' show rootBundle;
import 'package:gal/gal.dart';
import 'package:material_ui/material_ui.dart';

class CustomImageZoom extends StatefulWidget {
  final File? file;
  final ImageProvider? imageProvider;
  final String? imageUrl;
  final bool isLoadFile;
  final String? heroTag;

  const CustomImageZoom({
    super.key,
    this.file,
    this.imageProvider,
    this.imageUrl,
    this.isLoadFile = false,
    this.heroTag,
  }) : assert(
         file != null || imageProvider != null || imageUrl != null,
         'Provide at least one of file, imageProvider, or imageUrl',
       );

  @override
  State<CustomImageZoom> createState() => _CustomImageZoomState();
}

class _CustomImageZoomState extends State<CustomImageZoom> {
  Offset _offset = Offset.zero;
  double _scale = 1.0;
  double _rotation = 0.0;

  Offset _startOffset = Offset.zero;
  double _startScale = 1.0;
  double _startRotation = 0.0;
  Offset _startFocalPoint = Offset.zero;

  double? _snapTarget;
  bool _isDownloading = false;

  static const double _minScale = 1.0;
  static const double _maxScale = 4.0;
  static const double _rotationDeadZone = 0.035;
  static const double _snapThreshold = 0.20;

  void _onScaleStart(ScaleStartDetails details) {
    _snapTarget = null;
    _startOffset = _offset;
    _startScale = _scale;
    _startRotation = _rotation;
    _startFocalPoint = details.focalPoint;
  }

  void _onScaleUpdate(ScaleUpdateDetails details) {
    setState(() {
      _scale = (_startScale * details.scale).clamp(_minScale, _maxScale);
      if (details.rotation.abs() > _rotationDeadZone) {
        _rotation = _startRotation + details.rotation;
      }
      final Offset rawOffset =
          _startOffset + (details.focalPoint - _startFocalPoint);
      _offset = _clampOffset(rawOffset);
    });
  }

  void _onScaleEnd(ScaleEndDetails details) {
    final double nearest90 =
        (_rotation / (math.pi / 2)).round() * (math.pi / 2);
    final double diff = (_rotation - nearest90).abs();

    setState(() {
      if (diff < _snapThreshold) {
        _snapTarget = nearest90;
      }
      _offset = _scale <= _minScale ? Offset.zero : _clampOffset(_offset);
    });
  }

  Offset _clampOffset(Offset offset) {
    final Size screen = MediaQuery.of(context).size;
    final bool isSideways =
        ((_rotation / (math.pi / 2)).round() % 2).abs() == 1;
    final double effectiveWidth = isSideways ? screen.height : screen.width;
    final double effectiveHeight = isSideways ? screen.width : screen.height;
    final double maxDx = (effectiveWidth * (_scale - 1)) / 2;
    final double maxDy = (effectiveHeight * (_scale - 1)) / 2;
    return Offset(
      offset.dx.clamp(-maxDx, maxDx),
      offset.dy.clamp(-maxDy, maxDy),
    );
  }

  void _onDoubleTap() {
    setState(() {
      _scale = 1.0;
      _offset = Offset.zero;
      _rotation = 0.0;
      _snapTarget = null;
    });
  }

  void _rotateButton() {
    setState(() => _snapTarget = _rotation + (math.pi / 2));
  }

  void _reset() {
    setState(() {
      _scale = 1.0;
      _offset = Offset.zero;
      _rotation = 0.0;
      _snapTarget = null;
    });
  }

  // ---------------- DOWNLOAD TO GALLERY ----------------

  Future<Uint8List> _getImageBytes() async {
    if (widget.file != null) {
      return widget.file!.readAsBytes();
    }

    final provider = widget.imageProvider;
    if (provider != null) {
      // if (provider is NetworkImage) {
      //   final response = await http.get(Uri.parse(provider.url));
      //   if (response.statusCode == 200) return response.bodyBytes;
      //   throw Exception('Download failed (${response.statusCode})');
      // } else
      if (provider is FileImage) {
        return provider.file.readAsBytes();
      } else if (provider is MemoryImage) {
        return provider.bytes;
      }
      throw Exception('This image type cannot be downloaded directly');
    }

    final String url = widget.imageUrl ?? "";

    if (widget.isLoadFile || url.startsWith('/') || url.contains(':\\')) {
      return File(url).readAsBytes();
    }
    // if (url.startsWith('http://') || url.startsWith('https://')) {
    //   final response = await http.get(Uri.parse(url));
    //   if (response.statusCode == 200) return response.bodyBytes;
    //   throw Exception('Download failed (${response.statusCode})');
    // }
    if (url.startsWith('assets')) {
      final byteData = await rootBundle.load(url);
      return byteData.buffer.asUint8List();
    }
    // fallback: base64
    return base64Decode(url);
  }

  Future<void> _downloadImage() async {
    if (_isDownloading) return;
    setState(() => _isDownloading = true);

    try {
      final bytes = await _getImageBytes();
      final fileName = 'IMG_${DateTime.now().millisecondsSinceEpoch}.jpg';

      await Gal.putImageBytes(bytes, name: fileName);

      if (!mounted) return;
      _showNotification(
        message: 'Image Download Successfully',
        actionLabel: 'Open Gallery',
        onAction: () async {
          try {
            await Gal.open();
          } catch (_) {
            // ignore if gallery app can't be opened
          }
        },
      );
    } on GalException catch (e) {
      if (!mounted) return;
      final bool isPermissionIssue =
          e.type == GalExceptionType.permissionDenied;
      _showNotification(
        message: isPermissionIssue
            ? 'Gallery access permission is required. Please enable it in Settings.'
            : 'Failed to save image.',
        isError: true,
      );
    } catch (e) {
      if (!mounted) return;
      _showNotification(message: 'Something went wrong: $e', isError: true);
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  void _showNotification({
    required String message,
    String? actionLabel,
    VoidCallback? onAction,
    bool isError = false,
  }) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isError ? Colors.red.shade700 : Colors.grey.shade900,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        content: Text(message, style: const TextStyle(color: Colors.white)),
        action: (actionLabel != null && onAction != null)
            ? SnackBarAction(
                label: actionLabel,
                textColor: Colors.lightBlueAccent,
                onPressed: onAction,
              )
            : null,
      ),
    );
  }

  // ---------------- IMAGE RESOLUTION ----------------

  Widget _buildImage() {
    if (widget.file != null) {
      return Image.file(
        widget.file!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }
    if (widget.imageProvider != null) {
      return Image(
        image: widget.imageProvider!,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }

    final String url = widget.imageUrl ?? "";

    if (widget.isLoadFile) {
      return Image.file(
        File(url),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }
    if (url.startsWith('http://') || url.startsWith('https://')) {
      return Image.network(
        url,
        fit: BoxFit.contain,
        loadingBuilder: (context, child, progress) {
          if (progress == null) return child;
          return Center(
            child: SizedBox(
              height: 32,
              width: 32,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
                value: progress.expectedTotalBytes != null
                    ? progress.cumulativeBytesLoaded /
                          progress.expectedTotalBytes!
                    : null,
              ),
            ),
          );
        },
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }
    if (url.startsWith('assets')) {
      return Image.asset(
        url,
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }
    if (url.startsWith('/') || url.contains(':\\')) {
      return Image.file(
        File(url),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    }
    try {
      return Image.memory(
        const Base64Decoder().convert(url),
        fit: BoxFit.contain,
        errorBuilder: (_, _, _) => _errorPlaceholder(),
      );
    } catch (e) {
      debugPrint("ImageZoomView: could not decode base64 image: $e");
      return _errorPlaceholder();
    }
  }

  Widget _errorPlaceholder() => const Center(
    child: Icon(Icons.broken_image_outlined, color: Colors.white54, size: 64),
  );

  String _resolveHeroTag() {
    if (widget.heroTag != null) return widget.heroTag!;
    if (widget.file != null) return widget.file!.path;
    if (widget.imageUrl != null) return widget.imageUrl!;
    return UniqueKey().toString();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: const CloseButton(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.rotate_right, color: Colors.white),
            tooltip: 'Rotate',
            onPressed: _rotateButton,
          ),
          IconButton(
            icon: const Icon(Icons.restart_alt, color: Colors.white),
            tooltip: 'Reset',
            onPressed: _reset,
          ),
          IconButton(
            icon: _isDownloading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                : const Icon(Icons.download_rounded, color: Colors.white),
            tooltip: 'Download',
            onPressed: _isDownloading ? null : _downloadImage,
          ),
        ],
      ),
      body: ClipRect(
        child: GestureDetector(
          onScaleStart: _onScaleStart,
          onScaleUpdate: _onScaleUpdate,
          onScaleEnd: _onScaleEnd,
          onDoubleTap: _onDoubleTap,
          child: Center(
            child: TweenAnimationBuilder<double>(
              key: ValueKey(_snapTarget),
              tween: Tween<double>(
                begin: _rotation,
                end: _snapTarget ?? _rotation,
              ),
              duration: _snapTarget == null
                  ? Duration.zero
                  : const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              onEnd: () {
                if (_snapTarget != null) {
                  setState(() {
                    _rotation = _snapTarget!;
                    _snapTarget = null;
                  });
                }
              },
              builder: (context, animatedRotation, child) {
                return Transform(
                  alignment: Alignment.center,
                  transform: Matrix4.identity()
                    ..translateByDouble(_offset.dx, _offset.dy, 0.0, 1.0)
                    ..scaleByDouble(_scale, _scale, 1.0, 1.0)
                    ..rotateZ(animatedRotation),
                  child: child,
                );
              },
              child: Hero(tag: _resolveHeroTag(), child: _buildImage()),
            ),
          ),
        ),
      ),
    );
  }
}
