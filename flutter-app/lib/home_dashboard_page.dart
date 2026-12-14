// This file is part of NeuraHome, a smart home dashboard app.
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'dart:async';
import 'constants.dart';
import 'room_control_tile.dart';
import 'security_logs_page.dart';

class HomeDashboardPage extends StatefulWidget {
  const HomeDashboardPage({super.key});

  @override
  State<HomeDashboardPage> createState() => _HomeDashboardPageState();
}

class _HomeDashboardPageState extends State<HomeDashboardPage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _animation;
  bool isListening = false;
  Timer? _voiceTimer;
  StreamSubscription<DatabaseEvent>? _fingerprintSub;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    )..repeat(reverse: true);

    _animation = Tween<double>(begin: 1.0, end: 1.2).animate(CurvedAnimation(
      parent: _controller,
      curve: Curves.easeInOut,
    ));

    _listenToFingerprintResults();
  }

  @override
  void dispose() {
    _controller.dispose();
    _voiceTimer?.cancel();
    _fingerprintSub?.cancel();
    super.dispose();
  }

  void _sendVoiceTrigger() async {
    await FirebaseDatabase.instance.ref('/VoiceTrigger').set('start');

    if (!mounted) return;
    setState(() {
      isListening = true;
    });

    _voiceTimer?.cancel();
    _voiceTimer = Timer(const Duration(seconds: 2), () {
      if (!mounted) return;
      setState(() {
        isListening = false;
      });
    });
  }

  void _sendFingerprintCommand() async {
    await FirebaseDatabase.instance.ref('/commands').set('fingerprint:scan');
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text("🔍 Fingerprint scan command sent")),
    );
  }

  void _listenToFingerprintResults() {
    final resultRef = FirebaseDatabase.instance.ref('/fingerprint/result');
    _fingerprintSub = resultRef.onValue.listen((event) {
      if (!mounted || event.snapshot.value == null) return;

      final result = event.snapshot.value.toString();

      if (result.contains('Approved') || result.contains('ID')) {
        _showFingerprintResult('✅ Access Approved\n$result', Colors.green);
        FirebaseDatabase.instance.ref('/commands').set('gate:open');
      } else if (result.contains('Denied')) {
        _showFingerprintResult(
            '❌ Access Denied\nPlease try again.', Colors.red);
      }

      Future.delayed(const Duration(seconds: 3), () {
        resultRef.set(null);
      });
    });
  }

  void _showFingerprintResult(String message, Color color) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: const TextStyle(fontSize: 16)),
        backgroundColor: color,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('NeuraHome Dashboard')),
      body: Stack(
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('💡 Light Controls',
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 10),
                _buildAllLightsControl(),
                const SizedBox(height: 10),
                ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: kRoomNames.length,
                  itemBuilder: (context, index) {
                    final name = kRoomNames[index];
                    final id = kRoomIdMap[name]!;
                    return RoomControlTile(roomName: name, roomId: id);
                  },
                ),
                const SizedBox(height: 20),
                _buildTemperatureTile(),
                const SizedBox(height: 16),
                _buildSecurityTile(),
                const SizedBox(height: 16),
                _buildGarageTile(),
                const SizedBox(height: 16),
                _buildGateTile(),
                const SizedBox(height: 16),
                _buildSecurityLogsTile(context),
                const SizedBox(height: 16),
                _buildFingerprintTile(),
                const SizedBox(height: 80),
              ],
            ),
          ),
          Positioned(
            bottom: 30,
            right: 30,
            child: ScaleTransition(
              scale: isListening ? _animation : AlwaysStoppedAnimation(1.0),
              child: FloatingActionButton(
                backgroundColor: Colors.deepPurple,
                onPressed: _sendVoiceTrigger,
                child: const Icon(Icons.mic, size: 32, color: Colors.white),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAllLightsControl() {
    final lightsRef = FirebaseDatabase.instance.ref(FirebasePaths.lightsBase);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        ElevatedButton.icon(
          onPressed: () {
            final now = DateTime.now().millisecondsSinceEpoch;
            for (var id in kRoomIdMap.values) {
              lightsRef.child(id).set({
                'state': true,
                'timestamp': now,
              });
            }
            FirebaseDatabase.instance.ref('/commands').set('light:on all');
          },
          icon: const Icon(Icons.lightbulb_outline),
          label: const Text('All ON'),
        ),
        ElevatedButton.icon(
          onPressed: () {
            final now = DateTime.now().millisecondsSinceEpoch;
            for (var id in kRoomIdMap.values) {
              lightsRef.child(id).set({
                'state': false,
                'timestamp': now,
              });
            }
            FirebaseDatabase.instance.ref('/commands').set('light:off all');
          },
          icon: const Icon(Icons.lightbulb),
          label: const Text('All OFF'),
        ),
      ],
    );
  }

  Widget _buildTemperatureTile() {
    final tempRef = FirebaseDatabase.instance.ref(FirebasePaths.temperature);

    return StreamBuilder<DatabaseEvent>(
      stream: tempRef.onValue,
      builder: (context, snapshot) {
        String temp = '--';
        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final value = snapshot.data!.snapshot.value;
          if (value is Map) {
            temp = '${value['value']} °${value['unit']}';
          } else {
            temp = value.toString();
          }
        }

        return Card(
          elevation: 3,
          child: Padding(
            padding: const EdgeInsets.all(20.0),
            child: Row(
              children: [
                const Icon(Icons.thermostat, size: 48, color: Colors.redAccent),
                const SizedBox(width: 16),
                Expanded(
                  child: Text(
                    'Temperature\n$temp',
                    style: const TextStyle(fontSize: 18),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildSecurityTile() {
    final lockRef = FirebaseDatabase.instance.ref(FirebasePaths.lock);

    return StreamBuilder<DatabaseEvent>(
      stream: lockRef.onValue,
      builder: (context, snapshot) {
        bool isLocked = true;
        String lastUpdated = '--';

        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final value = snapshot.data!.snapshot.value;
          if (value is Map) {
            isLocked = value['state'] == true;
            if (value.containsKey('timestamp')) {
              final timestamp = value['timestamp'];
              if (timestamp is int) {
                final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
                lastUpdated = DateFormat('HH:mm:ss - dd MMM').format(dt);
              }
            }
          } else if (value is bool) {
            isLocked = value;
          }
        }

        return Card(
          elevation: 3,
          child: InkWell(
            onTap: () async {
              final now = DateTime.now().millisecondsSinceEpoch;
              await lockRef.set({
                'state': !isLocked,
                'timestamp': now,
              });
              await FirebaseDatabase.instance
                  .ref('/commands')
                  .set(isLocked ? 'lock:off' : 'lock:on');
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Icon(Icons.lock,
                      size: 40, color: isLocked ? Colors.green : Colors.red),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Security: ${isLocked ? "Locked" : "Unlocked"}\nLast updated: $lastUpdated',
                      style: const TextStyle(fontSize: 16),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGarageTile() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Garage Control",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () => FirebaseDatabase.instance
                      .ref('/commands')
                      .set('garage:open'),
                  child: const Text('Open'),
                ),
                ElevatedButton(
                  onPressed: () => FirebaseDatabase.instance
                      .ref('/commands')
                      .set('garage:close'),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildGateTile() {
    return Card(
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Gate Control",
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () => FirebaseDatabase.instance
                      .ref('/commands')
                      .set('gate:open'),
                  child: const Text('Open'),
                ),
                ElevatedButton(
                  onPressed: () => FirebaseDatabase.instance
                      .ref('/commands')
                      .set('gate:close'),
                  child: const Text('Close'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildSecurityLogsTile(BuildContext context) {
    final logsRef = FirebaseDatabase.instance
        .ref(FirebasePaths.securityLogs)
        .limitToLast(5);

    return StreamBuilder<DatabaseEvent>(
      stream: logsRef.onValue,
      builder: (context, snapshot) {
        List<String> logs = [];

        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final data = snapshot.data!.snapshot.value;

          if (data is Map) {
            final values = data.values.toList();
            values.sort((a, b) {
              final at = a['time'] ?? '';
              final bt = b['time'] ?? '';
              return bt.compareTo(at);
            });

            logs = values.map<String>((entry) {
              if (entry is Map) {
                final time = entry['time'] ?? 'Unknown Time';
                final message = entry['message'] ?? 'Unknown Event';
                return '$message at $time';
              } else {
                return entry.toString();
              }
            }).toList();
          }
        }

        return Card(
          elevation: 3,
          child: InkWell(
            onTap: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SecurityLogsPage()),
              );
            },
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: const [
                      Icon(Icons.history, size: 40, color: Colors.deepPurple),
                      SizedBox(width: 16),
                      Expanded(
                        child: Text(
                          'Security Logs',
                          style: TextStyle(fontSize: 16),
                        ),
                      ),
                      Icon(Icons.arrow_forward_ios, size: 16),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ...logs.map((log) => Text(log)),
                  if (logs.isEmpty) const Text('No recent activity'),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildFingerprintTile() {
    final lockRef = FirebaseDatabase.instance.ref(FirebasePaths.lock);

    return StreamBuilder<DatabaseEvent>(
      stream: lockRef.onValue,
      builder: (context, snapshot) {
        bool isLocked = true;
        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final value = snapshot.data!.snapshot.value;
          if (value is Map && value.containsKey('state')) {
            isLocked = value['state'] == true;
          }
        }

        return Card(
          elevation: 3,
          child: ListTile(
            leading: const Icon(Icons.fingerprint, size: 36),
            title: const Text("Fingerprint Unlock"),
            subtitle: Text(
                "Tap to scan and unlock. Status: ${isLocked ? "Locked" : "Unlocked"}"),
            onTap: _sendFingerprintCommand,
          ),
        );
      },
    );
  }
}
