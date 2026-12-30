import 'package:flutter/services.dart';
import 'fullscreen_platform_stub.dart'
    if (dart.library.js_interop) 'fullscreen_platform_web.dart' as platform_fs;

class FullscreenUtil {
  static bool _isFullscreen = false;
  static bool get isFullscreen =>
      platform_fs.getWebFullscreenState() ?? _isFullscreen;

  static void toggle() {
    final next = !isFullscreen;
    _isFullscreen = next;
    if (next) {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    } else {
      SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    }
    platform_fs.setWebFullscreen(next);
  }
}
