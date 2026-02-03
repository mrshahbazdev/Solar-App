import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:solar_billing/app.dart';
import 'package:solar_billing/providers/bill_provider.dart';
import 'package:solar_billing/providers/item_provider.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ItemProvider()),
        ChangeNotifierProvider(create: (_) => BillProvider()),
      ],
      child: const SolarApp(),
    ),
  );
}
