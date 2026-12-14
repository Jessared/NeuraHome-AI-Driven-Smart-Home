import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class FirebaseTestPage extends StatefulWidget {
  const FirebaseTestPage({super.key});

  @override
  State<FirebaseTestPage> createState() => _FirebaseTestPageState();
}

class _FirebaseTestPageState extends State<FirebaseTestPage> {
  late DatabaseReference _sensorsRef;
  Map<dynamic, dynamic>? _sensorData;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _sensorsRef = FirebaseDatabase.instance.ref('sensors');
    _listenToSensorData();
  }

  void _listenToSensorData() {
    _sensorsRef.onValue.listen((event) {
      final data = event.snapshot.value as Map?;
      setState(() {
        _sensorData = data;
        _isLoading = false;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Sensor Data')),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _sensorData == null
              ? const Center(child: Text('No sensor data found'))
              : ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    _buildSensorTile(
                        'Temperature', _sensorData!['temperature'], '°C'),
                    _buildSensorTile('Humidity', _sensorData!['humidity'], '%'),
                    _buildSensorTile('Motion Detected',
                        _sensorData!['motion'] == true ? 'Yes' : 'No', ''),
                  ],
                ),
    );
  }

  Widget _buildSensorTile(String title, dynamic value, String unit) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ListTile(
        leading: const Icon(Icons.sensors),
        title: Text(title),
        trailing: Text('$value$unit',
            style: const TextStyle(fontWeight: FontWeight.bold)),
      ),
    );
  }
}
