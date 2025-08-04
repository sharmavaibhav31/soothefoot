import 'package:flutter_test/flutter_test.dart';
import 'package:smart_insole_app/main.dart';
import 'package:smart_insole_app/services/bluetooth_service.dart';
import 'package:smart_insole_app/utils/pressure_utils.dart';

void main() {
  test('BleSensorPacket.parse parses ESP32 zone JSON payload', () {
    final packet = BleSensorPacket.parse('{"z":[40,65,20,80],"t":39.5,"bat":92}');
    expect(packet, isNotNull);
    expect(packet!.temperature, 39.5);
    expect(packet.batteryPercent, 92);
    expect(packet.pressureGrid.length, 5);
    expect(packet.pressureGrid[0][1], 40);
    expect(packet.pressureGrid[4][2], 80);
  });

  test('BleSensorPacket.parse parses CSV zone payload', () {
    final packet = BleSensorPacket.parse('30,50,15,75');
    expect(packet, isNotNull);
    expect(packet!.pressureGrid.length, 5);
    expect(packet.pressureGrid[4][2], 75);
  });

  test('PressureUtils.movingAverageGrid smooths noisy frames', () {
    final f1 = List.generate(5, (_) => List.filled(5, 20.0));
    final f2 = List.generate(5, (_) => List.filled(5, 40.0));
    final smoothed = PressureUtils.movingAverageGrid([f1, f2]);
    expect(smoothed[0][0], 30.0);
  });

  testWidgets('SmartInsoleApp renders dashboard and bottom navigation',
      (WidgetTester tester) async {
    await tester.pumpWidget(const SmartInsoleApp());
    await tester.pump();

    expect(find.text('SootheSole'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
    expect(find.text('Simulation'), findsOneWidget);
    expect(find.text('Profiles'), findsOneWidget);
    expect(find.text('Settings'), findsOneWidget);
  });
}
