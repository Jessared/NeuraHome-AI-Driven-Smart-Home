import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'constants.dart';

class CommandSelectionPage extends StatefulWidget {
  const CommandSelectionPage({super.key});

  @override
  State<CommandSelectionPage> createState() => _CommandSelectionPageState();
}

class _CommandSelectionPageState extends State<CommandSelectionPage> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref();

  String selectedCategory = 'Lights';
  String? selectedCommand;
  String? commandStatus;
  bool isSending = false;

  final Map<String, List<String>> commandCategories = {
    'Lights': kLightCommands,
    'Gate': kGateCommands,
    'Lock': kLockCommands,
    'AI Commands': kAiCommands,
    'Temperature': kTemperatureCommands,
    'Motion': kMotionCommands,
    'Security': kSecurityCommands,
    'Voice Logs': kVoiceCommandLogs,
    'Firebase': kFirebaseCommands,
    'Custom': kCustomCommands,
  };

  @override
  void initState() {
    super.initState();
    listenToCommandStatus();
  }

  void listenToCommandStatus() {
    _dbRef.child(FirebasePaths.commandStatus).onValue.listen((event) {
      final status = event.snapshot.value?.toString();
      if (status != null && mounted) {
        setState(() {
          commandStatus = status;
          isSending = false;
        });

        // Auto-clear status after 5 seconds
        Future.delayed(const Duration(seconds: 5), () {
          if (mounted && commandStatus == status) {
            setState(() => commandStatus = null);
          }
        });
      }
    });
  }

  Future<void> sendCommandToFirebase(String command) async {
    setState(() {
      isSending = true;
      commandStatus = null;
    });

    try {
      await _dbRef.child(FirebasePaths.commands).set(command);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('✅ Command sent: $command')),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => isSending = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Failed to send: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final availableCommands = commandCategories[selectedCategory] ?? [];

    return Scaffold(
      appBar: AppBar(title: const Text('Command Selection')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Select Command Category:',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: selectedCategory,
              isExpanded: true,
              items: commandCategories.keys.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() {
                    selectedCategory = value;
                    selectedCommand = null;
                  });
                }
              },
            ),
            const SizedBox(height: 16),
            Text('Select Command:',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            DropdownButton<String>(
              value: selectedCommand,
              isExpanded: true,
              hint: const Text('Choose Command'),
              items: availableCommands.map((command) {
                return DropdownMenuItem(
                  value: command,
                  child: Text(command),
                );
              }).toList(),
              onChanged: (value) {
                if (value != null) {
                  setState(() => selectedCommand = value);
                }
              },
            ),
            const SizedBox(height: 24),
            Center(
              child: ElevatedButton.icon(
                onPressed: (selectedCommand == null || isSending)
                    ? null
                    : () => sendCommandToFirebase(selectedCommand!),
                icon: isSending
                    ? const SizedBox(
                        height: 16,
                        width: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.send),
                label: const Text('Send Command'),
              ),
            ),
            const SizedBox(height: 24),
            const Divider(),
            const SizedBox(height: 8),
            Text('Command Status:',
                style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.blueGrey.shade50,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                commandStatus ?? 'Waiting for status...',
                style: Theme.of(context).textTheme.bodyLarge,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
