import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_web_plugins/flutter_web_plugins.dart';

///
/// Web implementation for the plugin.
///
/// Note: Browsers do not reliably expose an IANA timezone identifier across all
/// environments. We fall back to `DateTime.now().timeZoneName`.
///
class FlutterTimezonePlugin {
  static void registerWith(Registrar registrar) {
    final MethodChannel channel = MethodChannel(
      'flutter_timezone',
      const StandardMethodCodec(),
      registrar,
    );
    final FlutterTimezonePlugin instance = FlutterTimezonePlugin();
    channel.setMethodCallHandler(instance.handleMethodCall);
  }

  Future<dynamic> handleMethodCall(MethodCall call) async {
    switch (call.method) {
      case 'getLocalTimezone':
        return _getLocalTimeZone();
      case 'getAvailableTimezones':
        return [_getLocalTimeZone()];
      default:
        throw PlatformException(
          code: 'Unimplemented',
          details: "The flutter_timezone plugin for web doesn't implement the method '${call.method}'",
        );
    }
  }

  String _getLocalTimeZone() {
    final name = DateTime.now().timeZoneName;
    return name.isEmpty ? 'UTC' : name;
  }
}