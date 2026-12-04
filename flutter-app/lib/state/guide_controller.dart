import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:record/record.dart';
import 'package:path_provider/path_provider.dart';
import '../models/models.dart';
import '../services/api.dart';
import '../services/native_accessibility.dart';

enum GuideStatus {
  idle,
  listening,
  transcribing,
  intentDetected,
  analyzing,
  guiding,
  paused,
  stopped,
  error,
}

class GuideController extends ChangeNotifier {
  GuideController(this.api, this.native) {
    _subscription = native.snapshots.listen(_onSnapshot);
  }
  final NammaApi api;
  final NativeAccessibility native;
  final _tts = FlutterTts();
  final _recorder = AudioRecorder();
  StreamSubscription<ScreenSnapshot>? _subscription;
  String? _session;
  bool _backgroundGuidance = false;
  GuideStatus status = GuideStatus.idle;
  String task = '';
  String transcript = '';
  String instruction = 'வணக்கம்! நான் எப்படி உதவலாம்?';
  String english = 'How can I help?';
  int step = 0;
  String? error;
  bool recording = false;
  Future<void> beginRecording() async {
    if (!await _recorder.hasPermission()) {
      _fail('Microphone permission is required');
      return;
    }
    recording = true;
    status = GuideStatus.listening;
    notifyListeners();
    final dir = await getTemporaryDirectory();
    await _recorder.start(
      const RecordConfig(encoder: AudioEncoder.aacLc),
      path:
          '${dir.path}/namma-guide-${DateTime.now().millisecondsSinceEpoch}.m4a',
    );
  }

  Future<void> endRecording() async {
    final path = await _recorder.stop();
    recording = false;
    if (path == null) return;
    status = GuideStatus.transcribing;
    notifyListeners();
    try {
      await startFromText(await api.transcribe(File(path)));
    } catch (e) {
      _fail('Unable to transcribe audio: $e');
    }
  }

  Future<void> startFromText(String text) async {
    transcript = text;
    status = GuideStatus.transcribing;
    notifyListeners();
    try {
      final intent = await api.intent(text);
      if (intent['workflow'] == 'UNKNOWN') {
        _set(
          GuideStatus.error,
          intent['instruction_tamil'] as String,
          intent['instruction_english'] as String,
        );
        return;
      }
      _session = await api.startSession(intent['workflow'] as String, text);
      task = intent['display_name'] as String;
      step = 1;
      _backgroundGuidance = await native.startBackgroundGuidance(
        sessionId: _session!,
        workflow: intent['workflow'] as String,
        baseUrl: api.url,
        token: api.token,
      );
      if (!_backgroundGuidance) {
        _fail('Enable Accessibility permission and install the requested app.');
        return;
      }
      _set(
        GuideStatus.intentDetected,
        intent['instruction_tamil'] as String,
        intent['instruction_english'] as String,
      );
    } catch (e) {
      _fail('Cannot reach local server: $e');
    }
  }

  Future<void> _onSnapshot(ScreenSnapshot screen) async {
    final session = _session;
    if (_backgroundGuidance ||
        session == null ||
        status == GuideStatus.paused ||
        status == GuideStatus.stopped) {
      return;
    }
    status = GuideStatus.analyzing;
    notifyListeners();
    try {
      final result = await api.guidance(session, screen);
      final id = result['target_element_id'] as String?;
      if (id != null && !screen.elements.any((e) => e.id == id && e.visible)) {
        throw StateError('Stale target rejected');
      }
      await native.highlight(id);
      step++;
      _set(
        GuideStatus.guiding,
        result['instruction_tamil'] as String,
        result['instruction_english'] as String,
      );
    } catch (e) {
      _fail('Guidance unavailable: $e');
    }
  }

  Future<void> repeat() => _speak();
  void pause() {
    status = GuideStatus.paused;
    notifyListeners();
  }

  Future<void> stop() async {
    _session = null;
    _backgroundGuidance = false;
    await native.stopBackgroundGuidance();
    await native.highlight(null);
    _set(
      GuideStatus.stopped,
      'வழிகாட்டுதல் நிறுத்தப்பட்டது.',
      'Guidance stopped.',
    );
  }

  void _set(GuideStatus next, String ta, String en) {
    status = next;
    instruction = ta;
    english = en;
    error = null;
    notifyListeners();
    _speak();
  }

  Future<void> _speak() async {
    await _tts.setLanguage('ta-IN');
    await _tts.speak(instruction);
  }

  void _fail(String message) {
    error = message;
    status = GuideStatus.error;
    notifyListeners();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    _recorder.dispose();
    _tts.stop();
    super.dispose();
  }
}
