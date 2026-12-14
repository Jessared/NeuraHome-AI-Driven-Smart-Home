import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'constants.dart';

class SecurityLogsPage extends StatefulWidget {
  const SecurityLogsPage({super.key});

  @override
  State<SecurityLogsPage> createState() => _SecurityLogsPageState();
}

class _SecurityLogsPageState extends State<SecurityLogsPage> {
  static const Map<String, String> logTypePathMap = {
    'Voice': FirebasePaths.voiceCommandLogs,
    'Gate': FirebasePaths.gateLogs,
    'Garage': FirebasePaths.garageLogs,
    'Fingerprint': FirebasePaths.fingerprintLogs,
    'Security': FirebasePaths.securityLogs,
  };

  String selectedType = 'Voice';
  String? selectedDate;
  final List<String> availableDates = [];
  final List<String> logs = [];

  bool isLoading = false;
  bool hasMore = true;
  String? lastLogKey;
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _fetchAvailableDates();
    _scrollController.addListener(_scrollListener);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  DatabaseReference get currentRef =>
      FirebaseDatabase.instance.ref(logTypePathMap[selectedType]!);

  Future<void> _fetchAvailableDates() async {
    final snapshot = await currentRef.get();
    if (snapshot.exists) {
      final dateKeys = snapshot.children.map((e) => e.key!).toList();
      dateKeys.sort((a, b) => b.compareTo(a)); // latest first

      setState(() {
        availableDates
          ..clear()
          ..addAll(dateKeys);
        selectedDate = dateKeys.isNotEmpty ? dateKeys.first : null;
      });

      if (selectedDate != null) await _fetchLogsForDate();
    }
  }

  Future<void> _fetchLogsForDate() async {
    setState(() {
      logs.clear();
      lastLogKey = null;
      hasMore = true;
    });
    await _loadMoreLogs();
  }

  Future<void> _loadMoreLogs() async {
    if (!hasMore || isLoading || selectedDate == null) return;

    setState(() => isLoading = true);

    Query query = currentRef.child(selectedDate!).orderByKey().limitToLast(10);
    if (lastLogKey != null) {
      query = currentRef
          .child(selectedDate!)
          .orderByKey()
          .endBefore(lastLogKey)
          .limitToLast(10);
    }

    final snapshot = await query.get();

    if (snapshot.exists) {
      final items = snapshot.children.map((e) {
        final value = e.value.toString();
        return {'key': e.key!, 'value': value};
      }).toList();

      items.sort((a, b) => b['key']!.compareTo(a['key']!));

      setState(() {
        logs.addAll(items.map((e) => e['value']!));
        lastLogKey = items.isNotEmpty ? items.last['key'] : null;
        hasMore = items.length >= 10;
        isLoading = false;
      });
    } else {
      setState(() {
        hasMore = false;
        isLoading = false;
      });
    }
  }

  void _scrollListener() {
    if (_scrollController.position.pixels >=
            _scrollController.position.maxScrollExtent - 100 &&
        !isLoading &&
        hasMore) {
      _loadMoreLogs();
    }
  }

  Future<void> _refresh() async {
    await _fetchLogsForDate();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final icon = {
      'Voice': Icons.mic,
      'Gate': Icons.door_front_door,
      'Garage': Icons.garage,
      'Fingerprint': Icons.fingerprint,
      'Security': Icons.sensors,
    }[selectedType]!;

    return Scaffold(
      appBar: AppBar(title: const Text('Security Logs')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 72, color: theme.colorScheme.primary),
            const SizedBox(height: 8),
            Text('$selectedType Logs', style: theme.textTheme.headlineSmall),
            const SizedBox(height: 16),

            // Type Selector
            Row(
              children: [
                const Text('Type:'),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: selectedType,
                  items: logTypePathMap.keys
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedType = value;
                        selectedDate = null;
                        availableDates.clear();
                      });
                      _fetchAvailableDates();
                    }
                  },
                ),
                const SizedBox(width: 24),
                const Text('Date:'),
                const SizedBox(width: 8),
                DropdownButton<String>(
                  value: selectedDate,
                  items: availableDates
                      .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() {
                        selectedDate = value;
                      });
                      _fetchLogsForDate();
                    }
                  },
                ),
              ],
            ),

            const SizedBox(height: 16),

            // Logs List
            Expanded(
              child: RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.builder(
                  controller: _scrollController,
                  itemCount: logs.length + (hasMore ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (index < logs.length) {
                      return Card(
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        child: ListTile(
                          leading: Icon(icon, color: theme.primaryColor),
                          title: Text(logs[index]),
                        ),
                      );
                    } else {
                      return const Padding(
                        padding: EdgeInsets.all(16),
                        child: Center(child: CircularProgressIndicator()),
                      );
                    }
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
