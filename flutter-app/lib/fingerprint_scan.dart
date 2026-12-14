import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class FingerprintScanButton extends StatelessWidget {
  final DatabaseReference commandRef =
      FirebaseDatabase.instance.ref('commands');

  void _triggerFingerprintScan(BuildContext context) async {
    try {
      await commandRef.set("fingerprint:scan");
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("🔍 Fingerprint scan command sent")),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("❌ Failed to send scan command")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ElevatedButton.icon(
      onPressed: () => _triggerFingerprintScan(context),
      icon: const Icon(Icons.fingerprint),
      label: const Text("Scan Fingerprint to Unlock"),
      style: ElevatedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 18),
        textStyle: const TextStyle(fontSize: 16),
      ),
    );
  }
}
