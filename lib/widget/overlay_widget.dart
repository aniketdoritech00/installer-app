
// This is shown by FlutterOverlayWindow as a separate entry point
import 'package:flutter/material.dart';
import 'package:flutter_overlay_window/flutter_overlay_window.dart';

@pragma('vm:entry-point')
void overlayMain() {
  runApp(
    MaterialApp(
      debugShowCheckedModeBanner: false,
      home: Scaffold(
        backgroundColor: Colors.red,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.warning, color: Colors.white, size: 80),
              const Text('🚨 EMERGENCY ALERT',
                  style: TextStyle(color: Colors.white, fontSize: 24)),
              ElevatedButton(
                onPressed: () => FlutterOverlayWindow.closeOverlay(),
                child: const Text('DISMISS'),
              )
            ],
          ),
        ),
      ),
    ),
  );
}