import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart';
import 'package:share_plus/share_plus.dart';
import 'package:sqflite/sqflite.dart';
import 'package:solar_billing/db/database_helper.dart';

class BackupService {
  static Future<void> exportDatabase(BuildContext context) async {
    try {
      final dbPath = await getDatabasesPath();
      final path = join(dbPath, 'solar_billing.db');
      final file = File(path);

      if (await file.exists()) {
        await Share.shareXFiles([XFile(path)], text: 'Bilal Electronics Database Backup');
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Database file not found')),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Export failed: $e')),
      );
    }
  }

  static Future<void> restoreDatabase(BuildContext context) async {
    try {
      final result = await FilePicker.platform.pickFiles();

      if (result != null && result.files.single.path != null) {
        final newDbFile = File(result.files.single.path!);
        
        // rudimentary validation
        if (!newDbFile.path.endsWith('.db') && !newDbFile.path.endsWith('.sqlite')) {
           ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Invalid file type. Please select a .db file')),
          );
          return;
        }

        final dbPath = await getDatabasesPath();
        final path = join(dbPath, 'solar_billing.db');

        // Close DB first
        await DatabaseHelper.instance.close();

        // Copy overwrite
        await newDbFile.copy(path);

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Restore successful. Restarting app recommended.')),
        );
        
        // Force re-init (tricky without app restart, but we can try)
        // DatabaseHelper will re-open on next access.
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Restore failed: $e')),
      );
    }
  }
}
