import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';
import 'dart:async';

class RoomControlTile extends StatefulWidget {
  final String roomName;
  final String roomId;

  const RoomControlTile({
    super.key,
    required this.roomName,
    required this.roomId,
  });

  @override
  State<RoomControlTile> createState() => _RoomControlTileState();
}

class _RoomControlTileState extends State<RoomControlTile> {
  bool _isOn = false;
  String _lastUpdated = '--';
  late DatabaseReference _ref;
  late final StreamSubscription<DatabaseEvent> _subscription;

  @override
  void initState() {
    super.initState();
    _ref = FirebaseDatabase.instance.ref('devices/lights/${widget.roomId}');
    _subscription = _ref.onValue.listen((event) {
      final val = event.snapshot.value;
      if (val is Map) {
        if (val.containsKey('state') && val['state'] is bool) {
          setState(() => _isOn = val['state']);
        }
        if (val.containsKey('timestamp')) {
          final timestamp = val['timestamp'];
          if (timestamp is int) {
            final dt = DateTime.fromMillisecondsSinceEpoch(timestamp);
            setState(() =>
                _lastUpdated = DateFormat('HH:mm:ss - dd MMM').format(dt));
          }
        }
      } else if (val is bool) {
        setState(() {
          _isOn = val;
          _lastUpdated = '--';
        });
      }
    });
  }

  Future<void> sendLightCommand(bool state) async {
    final cmd =
        state ? 'light:on ${widget.roomId}' : 'light:off ${widget.roomId}';
    await FirebaseDatabase.instance.ref('/commands').set(cmd);
    debugPrint('Sent Light Command to Firebase: $cmd');
  }

  void _toggleLight(bool value) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    await _ref.set({
      'state': value,
      'timestamp': now,
    });

    await sendLightCommand(value);

    setState(() {
      _isOn = value;
      _lastUpdated = DateFormat('HH:mm:ss - dd MMM').format(DateTime.now());
    });
  }

  @override
  void dispose() {
    _subscription.cancel(); // ✅ Cancel the listener
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        leading: AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Icon(
            _isOn ? Icons.lightbulb : Icons.lightbulb_outline,
            key: ValueKey(_isOn),
            color: _isOn ? Colors.yellow : Colors.grey,
            size: 36,
          ),
        ),
        title: Text(widget.roomName),
        subtitle: Text('Last updated: $_lastUpdated'),
        trailing: Switch(
          value: _isOn,
          onChanged: _toggleLight,
        ),
      ),
    );
  }
}
