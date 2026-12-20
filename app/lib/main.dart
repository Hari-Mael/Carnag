import 'package:carnag/ui/features/journey/view_models/journey_view_model.dart';
import 'package:carnag/ui/features/journey/views/journey_page.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const CarnagApp());
}

class CarnagApp extends StatefulWidget {
  const CarnagApp({super.key});

  @override
  State<CarnagApp> createState() => _CarnagAppState();
}

class _CarnagAppState extends State<CarnagApp> {
  final JourneyViewModel _viewModel = JourneyViewModel();

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Carnag',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(colorSchemeSeed: Colors.green, useMaterial3: true),
      home: JourneyPage(viewModel: _viewModel),
    );
  }
}
