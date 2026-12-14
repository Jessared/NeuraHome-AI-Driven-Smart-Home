import 'package:flutter/material.dart';

/// =======================
/// Firebase Paths Manager
/// =======================
class FirebasePaths {
  static const String databaseUrl =
      String.fromEnvironment('NEURAHOME_FIREBASE_DATABASE_URL');

  // Firebase Database Nodes
  static const String lightsBase = 'devices/lights';
  static const String temperature = 'sensors/temperature';
  static const String lock = 'devices/lock';
  static const String gate = 'devices/gate';
  static const String garage = 'devices/garage';
  static const String fingerprint = 'devices/fingerprint';

  static const String voiceTrigger = 'VoiceTrigger';
  static const String commandStatus = 'commandStatus';
  static const String commands = 'commands';

  // Logs
  static const String voiceCommandLogs = 'VoiceCommandLogs';
  static const String securityLogs = 'security_logs';
  static const String garageLogs = 'GarageLogs';
  static const String gateLogs = 'GateLogs';
  static const String fingerprintLogs = 'FingerprintLogs';

  // REST API Builders
  static String getLightUrl(int roomId) =>
      '$databaseUrl/$lightsBase/$roomId.json';
  static String getGateUrl() => '$databaseUrl/$gate.json';
  static String getGarageUrl() => '$databaseUrl/$garage.json';
  static String getLockUrl() => '$databaseUrl/$lock.json';
  static String getFingerprintUrl() => '$databaseUrl/$fingerprint.json';

  static String getCommandsUrl() => '$databaseUrl/$commands.json';
  static String getAiCommandUrl() => '$databaseUrl/ai_trigger.json';
  static String getVoiceTriggerUrl() => '$databaseUrl/$voiceTrigger.json';

  static String getVoiceCommandLogsUrl() =>
      '$databaseUrl/$voiceCommandLogs.json';
  static String getGarageLogsUrl() => '$databaseUrl/$garageLogs.json';
  static String getGateLogsUrl() => '$databaseUrl/$gateLogs.json';
  static String getFingerprintLogsUrl() => '$databaseUrl/$fingerprintLogs.json';
}

/// =======================
/// Room Names & Mappings
/// =======================
const List<String> kRoomNames = [
  'Living Room',
  'Bedroom 1',
  'Bedroom 2',
  'Kitchen',
  'Bathroom',
  'Hallway',
  'Office',
  'Garage',
];

const Map<String, String> kRoomIdMap = {
  'Living Room': '1',
  'Bedroom 1': '2',
  'Bedroom 2': '3',
  'Kitchen': '4',
  'Bathroom': '5',
  'Hallway': '6',
  'Office': '7',
  'Garage': '8',
};

/// =======================
/// Command Constants
/// =======================
class Commands {
  static const String gateOpen = "GATE_OPEN";
  static const String gateClose = "GATE_CLOSE";
  static const String garageOpen = "GARAGE_OPEN";
  static const String garageClose = "GARAGE_CLOSE";
  static const String lockOn = "LOCK_ON";
  static const String lockOff = "LOCK_OFF";
  static const String fingerprintScan = "FINGERPRINT_SCAN";
  static const String aiGateTrigger = "AI_GATE_TRIGGER";
}

/// =======================
/// Voice Command Categories
/// =======================
const List<String> kLightCommands = [
  'Turn on Living Room Light',
  'Turn off Living Room Light',
];

const List<String> kGateCommands = [
  'Open Gate',
  'Close Gate',
];

const List<String> kGarageCommands = [
  'Open Garage',
  'Close Garage',
];

const List<String> kLockCommands = [
  'Lock Door',
  'Unlock Door',
];

const List<String> kFingerprintCommands = [
  'Scan Fingerprint',
  'Fingerprint Match Success',
  'Fingerprint Match Fail',
];

const List<String> kAiCommands = [
  'AI Triggered Gate Open',
  'AI Triggered Gate Close',
  'AI Triggered Lock On',
  'AI Triggered Lock Off',
  'AI Triggered Living Room Light On',
  'AI Triggered Living Room Light Off',
];

const List<String> kTemperatureCommands = [
  'Report Temperature',
];

const List<String> kMotionCommands = [
  'Report Motion Detected',
];

const List<String> kSecurityCommands = [
  'Security Alert Triggered',
];

const List<String> kVoiceCommandLogs = [
  'Voice Command Executed Successfully',
];

const List<String> kFirebaseCommands = [
  'Firebase Data Synced Successfully',
];

const List<String> kCustomCommands = [
  'Custom Command Executed Successfully',
  'AI Command Executed Successfully',
];

/// =======================
/// Combined Command Sets
/// =======================
final List<String> kBasicVoiceCommands = [
  ...kLightCommands,
  ...kGateCommands,
  ...kGarageCommands,
  ...kLockCommands,
  ...kFingerprintCommands,
];

final List<String> kVoiceCommandsWithAI = [
  ...kBasicVoiceCommands,
  ...kAiCommands,
];

final List<String> kVoiceCommandsWithAITemperatureMotion = [
  ...kVoiceCommandsWithAI,
  ...kTemperatureCommands,
  ...kMotionCommands,
];

final List<String> kVoiceCommandsFull = [
  ...kVoiceCommandsWithAITemperatureMotion,
  ...kSecurityCommands,
  ...kVoiceCommandLogs,
  ...kFirebaseCommands,
  ...kCustomCommands,
];

/// =======================
/// Log Types
/// =======================
const List<String> kSecurityLogTypes = [
  'Motion Detected',
  'Door Opened',
  'Door Closed',
  'Intrusion Alert',
  'System Armed',
  'System Disarmed',
];

const List<String> kVoiceCommandLogTypes = [
  'Voice Command Executed',
  'Voice Command Failed',
  'Voice Command Ignored',
];

const List<String> kFingerprintLogTypes = [
  'Fingerprint Scan Requested',
  'Access Approved',
  'Access Denied',
];

const List<String> kGarageLogTypes = [
  'Garage Opened',
  'Garage Closed',
];

const List<String> kGateLogTypes = [
  'Gate Opened',
  'Gate Closed',
];

/// =======================
/// Icon Mapping (Optional)
/// =======================
final Map<String, IconData> kLogIcons = {
  'Voice Command Executed': Icons.mic,
  'Access Approved': Icons.fingerprint,
  'Access Denied': Icons.block,
  'Garage Opened': Icons.garage,
  'Garage Closed': Icons.garage,
  'Gate Opened': Icons.door_front_door,
  'Gate Closed': Icons.door_back_door,
  'Motion Detected': Icons.sensors,
  'Door Opened': Icons.lock_open,
  'Door Closed': Icons.lock,
  'Intrusion Alert': Icons.warning,
};
