import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_database_service.dart';

class SensorDashboardWidget extends StatelessWidget {
  final FirebaseDatabaseService dbService = FirebaseDatabaseService();

  SensorDashboardWidget({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DatabaseEvent>(
      stream: dbService.getSensorDataStream(),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final data = snapshot.data!.snapshot.value as Map<dynamic, dynamic>;
          final temp = data['temperature'];
          final motion = data['motion'];

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('🌡 Temperature: $temp °C',
                  style: Theme.of(context).textTheme.headlineSmall),
              Text('🚨 Motion: ${motion ? 'Detected' : 'None'}',
                  style: Theme.of(context).textTheme.headlineSmall),
            ],
          );
        } else {
          return const Center(child: CircularProgressIndicator());
        }
      },
    );
  }
}
