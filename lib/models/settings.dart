import 'dart:io';
import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../controllers/database.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  Future<void> _exportData(BuildContext context) async {
    // 1️⃣ Build JSON
    final json = await HabitDatabase().exportData();

    // 2️⃣ Write it to a temporary file
    final tmpDir = await getTemporaryDirectory();
    final fileName = 'habit_export_${DateTime.now().toIso8601String()}.json';
    final file = File('${tmpDir.path}/$fileName');
    await file.writeAsString(json);

    // 3️⃣ Launch share-sheet so the user can save or send it
    await Share.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      text: 'Here is my habit-tracker export.',
      subject: 'Habit Export',
    );
  }

  Future<void> _confirmEraseAll(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Erase All Data?'),
        content: Text('This will permanently delete all habits and logs.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text('Erase'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await HabitDatabase().eraseAllData();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('All data erased.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Settings')),
      body: ListView(
        children: [
          ListTile(
            leading: Icon(Icons.download),
            title: Text('Export My Data'),
            onTap: () => _exportData(context),
          ),
          ListTile(
            leading: Icon(Icons.delete_forever),
            title: Text('Erase All My Data'),
            onTap: () => _confirmEraseAll(context),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.code),
            title: Text('Open-Source Licenses'),
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Lessifier',
              applicationVersion: '1.0.0',
            ),
          ),
          Divider(),
          ListTile(
            leading: Icon(Icons.warning),
            title: Text('Disclaimer'),
            subtitle: Text(
              'Not a substitute for professional advice. '
              'Lessifier does not collect or transmit any personal data. '
              'All habit logs are stored locally on your device.',
            ),
          ),
        ],
      ),
    );
  }
}
