import 'dart:async';
import 'package:flutter/services.dart';
import '../models/models.dart';

class NativeAccessibility {
  static const _methods = MethodChannel('com.nammaguideai/accessibility');
  static const _events = EventChannel('com.nammaguideai/accessibility_events');
  Stream<ScreenSnapshot> get snapshots => _events.receiveBroadcastStream().map(
    (event) =>
        ScreenSnapshot.fromJson(Map<dynamic, dynamic>.from(event as Map)),
  );
  Future<void> highlight(String? id) =>
      _methods.invokeMethod('setHighlight', {'elementId': id});
  Future<bool> startBackgroundGuidance({
    required String sessionId,
    required String workflow,
    required String baseUrl,
    required String token,
  }) async =>
      (await _methods.invokeMethod<bool>('startBackgroundGuidance', {
        'sessionId': sessionId,
        'workflow': workflow,
        'baseUrl': baseUrl,
        'token': token,
      })) ??
      false;
  Future<void> stopBackgroundGuidance() =>
      _methods.invokeMethod('stopBackgroundGuidance');
  Future<void> openSettings() =>
      _methods.invokeMethod('openAccessibilitySettings');
  Future<bool> get enabled async =>
      (await _methods.invokeMethod<bool>('isAccessibilityEnabled')) ?? false;
}
