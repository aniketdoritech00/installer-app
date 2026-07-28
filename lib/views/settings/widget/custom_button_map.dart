import 'package:di_cqur/utils/app_exports.dart';
import 'package:url_launcher/url_launcher.dart';

class CustomButtonMap extends StatefulWidget {
  final double destinationLat;
  final double destinationLng;

  const CustomButtonMap({
    super.key,
    required this.destinationLat,
    required this.destinationLng,
  });

  @override
  State<CustomButtonMap> createState() => _CustomButtonMapState();
}

class _CustomButtonMapState extends State<CustomButtonMap>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _scaleAnimation = Tween<double>(
      begin: 1.0,
      end: 0.95,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeInOut));
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _openGoogleMaps() async {
    // This URL format directly opens the direction/navigation intent in Google Maps
    final Uri googleMapsUrl = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${widget.destinationLat},${widget.destinationLng}',
    );

    if (await canLaunchUrl(googleMapsUrl)) {
      // LaunchMode.externalApplication ensures it opens in the actual Maps app, not a webview
      await launchUrl(googleMapsUrl, mode: LaunchMode.externalApplication);
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Google Maps.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GestureDetector(
      onTapDown: (_) => _controller.forward(),
      onTapUp: (_) {
        _controller.reverse();
        _openGoogleMaps();
      },
      onTapCancel: () => _controller.reverse(),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            gradient:  LinearGradient(
              colors: [theme.primaryColor, theme.canvasColor],
              // Google Maps colors
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(30),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF4285F4).commonOpacity(0.3),
                blurRadius: 15,
                spreadRadius: 2,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: const Icon(
            Icons.navigation_rounded,
            color: Colors.white,
            size: 22,
          ),
        ),
      ),
    );
  }
}
