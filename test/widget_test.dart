// import 'package:flutter/material.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:provider/provider.dart';
// import 'package:soothefoot/main.dart';
// import 'package:soothefoot/providers/app_provider.dart';
//
// void main() {
//   testWidgets('SmartInsoleApp renders successfully', (WidgetTester tester) async {
//     // Wrap with Provider since SmartInsoleApp expects AppProvider
//     await tester.pumpWidget(
//       ChangeNotifierProvider(
//         create: (_) => AppProvider(),
//         child: const MaterialApp(
//           home: SmartInsoleApp(),
//         ),
//       ),
//     );
//
//     // Check for the app rendering correctly
//     expect(find.byType(SmartInsoleApp), findsOneWidget);
//     expect(find.byType(MaterialApp), findsWidgets); // nested MaterialApp(s)
//     expect(find.byType(Scaffold), findsWidgets);    // likely in your MainScreen
//
//     // Optional: if "Pressure Simulation" or similar is a known text in MainScreen
//     // expect(find.text('Pressure Simulation'), findsOneWidget);
//   });
// }
