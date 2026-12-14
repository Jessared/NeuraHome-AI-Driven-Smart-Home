import 'package:firebase_database/firebase_database.dart';

class FirebaseDatabaseService {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  // Write sensor data
  Future<void> updateSensorData({
    required double temperature,
    required bool motionDetected,
  }) async {
    await _dbRef.child('sensors').set({
      'temperature': temperature,
      'motion': motionDetected,
      'timestamp': ServerValue.timestamp,
    });
  }

  // Read sensor data stream
  Stream<DatabaseEvent> getSensorDataStream() {
    return _dbRef.child('sensors').onValue;
  }

  // Toggle a device (e.g., relay)
  Future<void> toggleDevice(String deviceId, bool state) async {
    await _dbRef.child('devices/$deviceId').set({'state': state});
  }

  // Listen to device state
  Stream<DatabaseEvent> getDeviceStateStream(String deviceId) {
    return _dbRef.child('devices/$deviceId').onValue;
  }

  // Send AI-triggered gate command (used by Flutter or Python AI system)
  Future<void> sendAiGateTrigger() async {
    await _dbRef.child('ai_trigger').set({
      'trigger': true,
      'timestamp': ServerValue.timestamp,
    });
  }

  // Listen to AI trigger (if needed inside Flutter)
  Stream<DatabaseEvent> getAiTriggerStream() {
    return _dbRef.child('ai_trigger').onValue;
  }
}
