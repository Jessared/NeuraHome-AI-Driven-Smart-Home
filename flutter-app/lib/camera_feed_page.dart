import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class CameraFeedPage extends StatefulWidget {
  const CameraFeedPage({super.key});

  @override
  State<CameraFeedPage> createState() => _CameraFeedPageState();
}

class _CameraFeedPageState extends State<CameraFeedPage> {
  String? imageUrl;
  double? confidence;
  String? latestKey;
  bool loadingImage = true;

  @override
  void initState() {
    super.initState();
    loadLatestDetectionInfo();
  }

  Future<void> loadLatestDetectionInfo() async {
    try {
      final dbRef = FirebaseDatabase.instance.ref("logs");
      final snapshot = await dbRef.orderByKey().limitToLast(1).get();

      if (snapshot.exists) {
        final child = snapshot.children.first;
        final data = (child.value as Map);
        final baseUrl = data['image_url'];
        final separator = baseUrl.contains('?') ? '&' : '?';

        setState(() {
          imageUrl =
              '$baseUrl${separator}cacheBust=${DateTime.now().millisecondsSinceEpoch}';
          confidence = double.tryParse(data['confidence'].toString());
          latestKey = child.key;
          loadingImage = false;
        });
      } else {
        setState(() {
          imageUrl = null;
          confidence = null;
          latestKey = null;
          loadingImage = false;
        });
      }
    } catch (e) {
      debugPrint('❌ Error loading data: $e');
      setState(() {
        imageUrl = null;
        confidence = null;
        latestKey = null;
        loadingImage = false;
      });
    }
  }

  Color getConfidenceColor(double value) {
    if (value >= 0.8) return Colors.green;
    if (value >= 0.5) return Colors.amber;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final dbRef = FirebaseDatabase.instance.ref("logs");

    return Scaffold(
      appBar: AppBar(title: const Text('Camera Feed')),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 12),
            const Text(
              '📷 Webcam Feed via Python',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.0, vertical: 8),
              child: Text(
                'Live YOLOv8 car detection running on your PC via webcam and Python.',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              '🧠 Latest Detection Snapshot',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            loadingImage
                ? const CircularProgressIndicator()
                : imageUrl != null
                    ? Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12.0),
                        child: Column(
                          children: [
                            ClipRRect(
                              borderRadius: BorderRadius.circular(12),
                              child: Image.network(
                                imageUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) =>
                                    const Icon(Icons.broken_image, size: 80),
                              ),
                            ),
                            const SizedBox(height: 12),
                            if (confidence != null)
                              Column(
                                children: [
                                  Text(
                                    "Confidence: ${(confidence! * 100).toStringAsFixed(1)}%",
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  LinearProgressIndicator(
                                    value: confidence!,
                                    minHeight: 10,
                                    backgroundColor: Colors.grey.shade300,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      getConfidenceColor(confidence!),
                                    ),
                                  ),
                                ],
                              ),
                          ],
                        ),
                      )
                    : const Text('No image uploaded yet.'),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                setState(() => loadingImage = true);
                loadLatestDetectionInfo();
              },
              icon: const Icon(Icons.refresh),
              label: const Text('Refresh Image'),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const Text(
              '📜 Previous Snapshots',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: StreamBuilder<DatabaseEvent>(
                stream: dbRef.orderByKey().limitToLast(10).onValue,
                builder: (context, snapshot) {
                  if (!snapshot.hasData ||
                      snapshot.data?.snapshot.value == null) {
                    return const Center(child: Text("No past snapshots yet."));
                  }

                  final Map data = snapshot.data!.snapshot.value as Map;
                  final entries = data.entries
                      .where((e) => e.key != latestKey)
                      .toList()
                      .reversed
                      .toList();

                  return ListView.builder(
                    itemCount: entries.length,
                    itemBuilder: (context, index) {
                      final item = entries[index].value as Map;
                      final baseUrl = item['image_url'] ?? '';
                      final separator = baseUrl.contains('?') ? '&' : '?';
                      final imageUrl =
                          '$baseUrl${separator}cacheBust=${DateTime.now().millisecondsSinceEpoch}';

                      final confidence =
                          double.tryParse(item['confidence'].toString()) ?? 0;
                      final time = item['time'] ?? '';
                      final source = item['source'] ?? '';

                      return Card(
                        margin: const EdgeInsets.symmetric(
                            horizontal: 16, vertical: 8),
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12)),
                        child: Padding(
                          padding: const EdgeInsets.all(12.0),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.network(
                                  imageUrl,
                                  fit: BoxFit.cover,
                                  errorBuilder: (context, error, stackTrace) =>
                                      const Icon(Icons.broken_image, size: 100),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                "Confidence: ${(confidence * 100).toStringAsFixed(1)}%",
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 4),
                              LinearProgressIndicator(
                                value: confidence,
                                minHeight: 8,
                                backgroundColor: Colors.grey[300],
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  getConfidenceColor(confidence),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text("Time: $time"),
                              Text("Source: $source"),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
