import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:solar_billing/app.dart';
import 'package:solar_billing/providers/bill_provider.dart';
import 'package:solar_billing/providers/item_provider.dart';
import 'package:solar_billing/providers/category_provider.dart';
import 'package:solar_billing/providers/revenue_provider.dart';

void main() {
  if (Platform.isWindows || Platform.isLinux) {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  }

  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ItemProvider()),
        ChangeNotifierProvider(create: (_) => BillProvider()),
        ChangeNotifierProvider(create: (_) => CategoryProvider()),
        ChangeNotifierProvider(create: (_) => RevenueProvider()),
      ],
      child: const SolarApp(),
    ),
  );
}
