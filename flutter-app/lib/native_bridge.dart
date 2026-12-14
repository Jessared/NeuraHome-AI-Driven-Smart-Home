import 'dart:async';
import 'package:flutter/services.dart';

class NativeBridge {
  static const _platform = MethodChannel('com.example.neurahome/channel');
  static const _eventChannel = EventChannel('com.example.neurahome/events');

  static Future<String?> sendCommandToAndroid(String command) async {
    try {
      final String? result =
          await _platform.invokeMethod('sendCommand', {'command': command});
      return result;
    } on PlatformException catch (e) {
      return "Failed to send command: '${e.message}'.";
    }
  }

  static Stream<String> get nativeEvents {
    return _eventChannel
        .receiveBroadcastStream()
        .map((event) => event.toString());
  }
}
