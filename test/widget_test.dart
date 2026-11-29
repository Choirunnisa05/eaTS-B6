import 'package:eats_auth/core/theme/app_theme.dart';
import 'package:eats_auth/features/buyer/home/models/buyer_tenant.dart';
import 'package:eats_auth/features/buyer/home/screens/buyer_home_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Home Pembeli searches menus and filters open warung', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.lightTheme,
        home: BuyerHomeScreen(
          name: 'Budi Pembeli',
          onSignOut: () async {},
          loadTenants: () async => const [
            BuyerTenant(
              id: '1',
              name: 'Warung Bu Kris',
              isOpen: true,
              menus: [(name: 'Nasi Ayam', category: 'Nasi')],
            ),
            BuyerTenant(
              id: '2',
              name: 'Warung Pak Kumis',
              isOpen: false,
              menus: [(name: 'Mie Ayam', category: 'Mie')],
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Halo, Budi! 👋'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'Mie Ayam');
    await tester.pumpAndSettle();
    expect(find.text('Warung Pak Kumis'), findsOneWidget);
    expect(find.text('Warung Bu Kris'), findsNothing);

    await tester.tap(find.text('Filter'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Hanya warung yang buka'));
    await tester.pumpAndSettle();
    expect(find.text('Tidak ada warung yang cocok.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
