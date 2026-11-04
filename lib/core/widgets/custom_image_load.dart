import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:di_cqur/core/utils/app_exports.dart';
import 'package:di_cqur/core/widgets/custom_image_zoom.dart';

class CustomImageLoadWidget extends StatelessWidget {
  final String? imageUrl;
  final String? placeholder;
  final IconData? placeholderIcon;
  final double? height;
  final double? width;
  final double? borderRadius;
  final double? borderRadiusTopLeft;
  final double? borderRadiusTopRight;
  final double? borderWidth;
  final Color? imageColor;
  final Color? borderColor;
  final BoxFit fit;
  final VoidCallback? onClick;
  final double? bottomRightBorderRadius;
  final double? bottomLeftBorderRadius;
  final bool isDecoration;
  final Color? backColor;
  final bool isLoadFile;
  final Color? placeHolderBackColor, placeHolderBorderColor;
  final bool enableZoomOnTap;
  final bool isFullView;
  final bool useHero;

  // Sensible plain-Flutter defaults, no custom app classes required.
  static const Color _defaultPlaceholderBackColor = Color(
    0xFFE0E0E0,
  ); // grey.shade300
  static const Color _defaultPlaceholderBorderColor = Color(
    0xFFBDBDBD,
  ); // grey.shade400
  static const IconData _defaultPlaceholderIcon = Icons.image_outlined;

  const CustomImageLoadWidget({
    super.key,
    required this.imageUrl,
    this.placeholder,
    this.placeholderIcon,
    this.height,
    this.width,
    this.borderRadiusTopLeft,
    this.borderRadiusTopRight,
    this.borderRadius,
    this.imageColor,
    this.borderWidth,
    this.borderColor,
    this.fit = BoxFit.cover,
    this.onClick,
    this.bottomRightBorderRadius,
    this.bottomLeftBorderRadius,
    this.isDecoration = false,
    this.isLoadFile = false,
    this.backColor,
    this.placeHolderBackColor,
    this.placeHolderBorderColor,
    this.enableZoomOnTap = true,
    this.isFullView = false,
    this.useHero = false,
  });

  BorderRadius _buildBorderRadius() => BorderRadius.only(
    topLeft: Radius.circular(borderRadiusTopLeft ?? borderRadius ?? 0),
    topRight: Radius.circular(borderRadiusTopRight ?? borderRadius ?? 0),
    bottomLeft: Radius.circular(bottomLeftBorderRadius ?? borderRadius ?? 0),
    bottomRight: Radius.circular(bottomRightBorderRadius ?? borderRadius ?? 0),
  );

  /// Placeholder widget: shows a custom asset image if [placeholder] is
  /// given, otherwise falls back to a plain icon — no external asset
  /// or color dependency required.
  Widget _buildPlaceholder() => CommonContainer(
    height: height,
    width: width,
    decoration: BoxDecoration(
      color: placeHolderBackColor ?? _defaultPlaceholderBackColor,
      borderRadius: _buildBorderRadius(),
      border: Border.all(
        color: placeHolderBorderColor ?? _defaultPlaceholderBorderColor,
        width: 1,
      ),
    ),
    padding: const EdgeInsets.all(10),
    child: Center(
      child: placeholder != null
          ? Image.asset(placeholder!, fit: BoxFit.cover)
          : Icon(
              placeholderIcon ?? _defaultPlaceholderIcon,
              color: placeHolderBorderColor ?? Colors.grey.shade600,
              size: (height ?? width ?? 48) * 0.4,
            ),
    ),
  );

  Widget _applyColorFilter(Widget image) {
    if (imageColor == null) return image;
    return ColorFiltered(
      colorFilter: ColorFilter.mode(imageColor!, BlendMode.srcIn),
      child: image,
    );
  }

  ImageProvider? _resolveImageProvider() {
    final String url = imageUrl ?? "";
    if (isLoadFile) {
      final file = File(url);
      if (!file.existsSync()) return null;
      return FileImage(file);
    } else if (url.startsWith('http')) {
      return CachedNetworkImageProvider(url);
    } else if (url.startsWith('assets')) {
      return AssetImage(url);
    } else if (url.isNotEmpty) {
      try {
        return MemoryImage(const Base64Decoder().convert(url));
      } catch (e) {
        debugPrint("Error decoding base64 image: $e");
        return null;
      }
    }
    return null;
  }

  String _getHeroTag() {
    if (imageUrl != null && imageUrl!.isNotEmpty) {
      return imageUrl!;
    }
    return 'img_hero_$hashCode';
  }

  void _handleTap(BuildContext context) {
    if (onClick != null) {
      onClick!();
      return;
    }
    if (!enableZoomOnTap) return;

    final provider = _resolveImageProvider();
    if (provider == null) return;

    final heroTag = _getHeroTag();

    Navigator.push(
      context,
      PageRouteBuilder(
        opaque: false,
        barrierColor: Colors.black.commonOpacity(0.9),
        pageBuilder: (context, _, _) =>
            CustomImageZoom(imageProvider: provider, heroTag: heroTag),
        transitionsBuilder: (context, animation, secondaryAnimation, child) {
          return FadeTransition(opacity: animation, child: child);
        },
      ),
    );
  }

  Widget _buildImageWidget(BuildContext context, Widget image) {
    final coloredImage = _applyColorFilter(image);

    if (isDecoration) {
      return ClipRRect(
        borderRadius: _buildBorderRadius(),
        child: SizedBox(height: height, width: width, child: coloredImage),
      );
    }

    return InkWell(
      onTap: () => isFullView ? _handleTap(context) : null,
      borderRadius: BorderRadius.circular(borderRadius ?? 0),
      child: CommonContainer(
        height: height,
        width: width,
        decoration: BoxDecoration(
          color: backColor ?? Colors.transparent,
          borderRadius: _buildBorderRadius(),
          border: Border.all(
            color: borderColor ?? Colors.transparent,
            width: borderWidth ?? 0,
          ),
        ),
        child: ClipRRect(
          borderRadius: _buildBorderRadius(),
          child: useHero
              ? Hero(tag: _getHeroTag(), child: coloredImage)
              : coloredImage,
        ),
      ),
    );
  }

  Widget _loadFileImage() {
    try {
      return Image.file(
        File(imageUrl ?? ""),
        fit: fit,
        height: height,
        width: width,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    } catch (e) {
      debugPrint("Error loading file image: $e");
      return _buildPlaceholder();
    }
  }

  Widget _loadBase64Image() {
    try {
      return Image.memory(
        const Base64Decoder().convert(imageUrl ?? ""),
        fit: fit,
        height: height,
        width: width,
        errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
      );
    } catch (e) {
      debugPrint("Error decoding base64 image: $e");
      return _buildPlaceholder();
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoadFile) {
      return _buildImageWidget(context, _loadFileImage());
    } else if ((imageUrl ?? "").startsWith('http')) {
      return _buildImageWidget(
        context,
        CachedNetworkImage(
          imageUrl: imageUrl ?? "",
          fit: fit,
          height: height,
          width: width,
          placeholder: (context, url) => Center(
            child: SizedBox(
              height: 24,
              width: 24,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
          ),
          errorWidget: (context, url, error) => _buildPlaceholder(),
        ),
      );
    } else if ((imageUrl ?? "").startsWith('assets')) {
      return _buildImageWidget(
        context,
        Image.asset(
          imageUrl ?? "",
          fit: fit,
          height: height,
          width: width,
          errorBuilder: (context, error, stackTrace) => _buildPlaceholder(),
        ),
      );
    } else if (imageUrl == null || imageUrl!.isEmpty) {
      return _buildImageWidget(context, _buildPlaceholder());
    } else {
      return _buildImageWidget(context, _loadBase64Image());
    }
  }
}
