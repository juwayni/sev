import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:path_provider/path_provider.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sevgilim_app/utils/extensions/duration_extensions.dart';

class VoiceRecordProvider extends ChangeNotifier {
  final FlutterSoundRecorder _recorder = FlutterSoundRecorder();
  StreamSubscription? _recorderSubscription;

  bool _isRecording = false;
  bool _isRecorded = false;
  String _recorderTxt = '00:00';
  Codec _codec = Codec.aacADTS;

  final List<String?> _recordedPaths = List<String?>.filled(38, null);

  bool get isRecording => _isRecording;
  bool get isRecorded => _isRecorded;
  String get recorderTxt => _recorderTxt;
  List<String?> get recordedPaths => _recordedPaths;
  FlutterSoundRecorder get recorder => _recorder;

  VoiceRecordProvider() {
    _initRecorder();
  }

  Future<void> _initRecorder() async {
    try {
      await initializeDateFormatting();
    } catch (e) {
      debugPrint('intl init error: $e');
    }
  }

  Future<void> init() async {
    final status = await Permission.microphone.request();
    if (status != PermissionStatus.granted) {
      throw RecordingPermissionException('Microphone permission not granted');
    }
    await _recorder.openRecorder();
    await _recorder.setSubscriptionDuration(const Duration(milliseconds: 50));
  }

  Future<void> startRecorder() async {
    try {
      print('start Recorder');
      final status = await Permission.microphone.request();
      if (status != PermissionStatus.granted) {
        throw RecordingPermissionException('Microphone permission not granted');
      }

      final tempDir = await getTemporaryDirectory();
      final String path = '${tempDir.path}/flutter_sound.mp4';

      await _recorder.startRecorder(
        toFile: path,
        codec: _codec,
      );

      _recorderSubscription = _recorder.onProgress?.listen((e) {
        _recorderTxt = e.duration.durationToString();
        notifyListeners();
      });

      _isRecording = true;
      _isRecorded = false;
      _recordedPaths[11] = path; // Stores to specific index 11
      notifyListeners();
    } catch (e) {
      debugPrint('startRecorder error: $e');
      rethrow;
    }
  }

  Future<void> stopRecorder() async {
    try {
      await _recorder.stopRecorder();
      if (_recorderSubscription != null) {
        await _recorderSubscription!.cancel();
        _recorderSubscription = null;
      }
      _isRecording = false;
      _isRecorded = true;
      notifyListeners();
    } catch (e) {
      debugPrint('stopRecorder error: $e');
    }
  }

  void clear() {
    if (_recorderSubscription != null) {
      _recorderSubscription!.cancel();
      _recorderSubscription = null;
    }
    _isRecording = false;
    _isRecorded = false;
    _recorderTxt = '00:00';
    _recordedPaths.fillRange(0, _recordedPaths.length, null);
    notifyListeners();
  }

  Future<bool> fileExists(String path) async {
    try {
      final file = File(path);
      return await file.exists();
    } catch (e) {
      debugPrint('fileExists error: $e');
      return false;
    }
  }

  Future<void> dis() async {
    try {
      if (_recorderSubscription != null) {
        await _recorderSubscription!.cancel();
        _recorderSubscription = null;
      }
      await _recorder.closeRecorder();
      _isRecording = false;
      _isRecorded = false;
      _recorderTxt = '00:00';
      notifyListeners();
    } catch (e) {
      debugPrint('dispose voice record error: $e');
    }
  }

  @override
  void dispose() {
    dis();
    super.dispose();
  }
}
