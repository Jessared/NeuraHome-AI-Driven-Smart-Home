import 'package:firebase_database/firebase_database.dart';

class FirebaseVoiceCommandService {
  final DatabaseReference _voiceRef =
      FirebaseDatabase.instance.ref('/voice_trigger');

  Stream<DatabaseEvent> get voiceCommandStream => _voiceRef.onValue;

  Future<void> activateVoiceCommand() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    await _voiceRef.set({
      'activate': true,
      'timestamp': now,
    });
  }

  Future<void> deactivateVoiceCommand() async {
    await _voiceRef.update({'activate': false});
  }
}
