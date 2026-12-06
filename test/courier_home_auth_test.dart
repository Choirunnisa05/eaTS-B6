import 'package:eats_b6/features/courier/screens/courier_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Kurir dapat keluar dari tab Akun', (tester) async {
    var signOutCount = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: CourierHomeScreen(
          courierName: 'Dina',
          onSignOut: () => signOutCount++,
        ),
      ),
    );

    expect(find.text('Halo, Dina! 👋'), findsOneWidget);
    await tester.tap(find.text('Akun'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keluar'));
    await tester.pumpAndSettle();

    expect(signOutCount, 1);
    expect(find.text('Keluar'), findsNothing);
  });
}
