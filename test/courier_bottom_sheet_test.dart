import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../lib/features/courier/models/courier_order.dart';
import '../lib/features/courier/widgets/new_order_bottom_sheet.dart';

void main() {
  const sampleOrder = CourierOrder(
    id: 'test-order-001',
    status: 'confirmed',
    tenantName: 'Warung Bu Sari',
    pickupAddress: 'Kantin Pusat ITS',
    deliveryAddress: 'Gedung Informatika ITS',
    deliveryFee: 5000,
    totalAmount: 35000,
    items: [
      CourierOrderItem(
        menuName: 'Nasi Goreng Ayam',
        quantity: 1,
        unitPrice: 25000,
        lineTotal: 25000,
      ),
      CourierOrderItem(
        menuName: 'Es Teh Manis',
        quantity: 1,
        unitPrice: 5000,
        lineTotal: 5000,
      ),
    ],
  );

  Future<void> prepareApp(WidgetTester tester) async {
    // Gunakan ukuran layar cukup besar untuk pengujian widget.
    tester.view.physicalSize = const Size(800, 1200);
    tester.view.devicePixelRatio = 1.0;

    addTearDown(() {
      tester.view.resetPhysicalSize();
      tester.view.resetDevicePixelRatio();
    });

    await tester.pumpWidget(const _TestApp(order: sampleOrder));
  }

  Future<void> openSheet(WidgetTester tester) async {
    await tester.tap(find.text('Buka Pesanan'));
    await tester.pumpAndSettle();

    expect(find.text('Terima Pesanan'), findsOneWidget);
  }

  testWidgets('Bottom Sheet menampilkan detail pesanan dinamis', (
    tester,
  ) async {
    await prepareApp(tester);
    await openSheet(tester);

    expect(find.text('Warung Bu Sari — Kantin Pusat ITS'), findsOneWidget);

    expect(find.text('Gedung Informatika ITS'), findsOneWidget);

    expect(find.text('1x Nasi Goreng Ayam'), findsOneWidget);

    expect(find.text('1x Es Teh Manis'), findsOneWidget);

    expect(find.text('Rp25.000'), findsOneWidget);

    expect(find.text('Rp5.000'), findsNWidgets(2));

    expect(find.text('22s'), findsOneWidget);

    // Tutup Bottom Sheet agar timer dibersihkan.
    await tester.tap(find.text('Terima Pesanan'));
    await tester.pumpAndSettle();
  });

  testWidgets('Tombol Terima mengembalikan accepted', (tester) async {
    await prepareApp(tester);
    await openSheet(tester);

    await tester.tap(find.text('Terima Pesanan'));
    await tester.pumpAndSettle();

    expect(find.text('Keputusan: accepted'), findsOneWidget);

    expect(find.text('Terima Pesanan'), findsNothing);
  });

  testWidgets('Tombol Tolak membuka dialog dan mengembalikan rejected', (
    tester,
  ) async {
    await prepareApp(tester);
    await openSheet(tester);

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();

    expect(find.text('Tolak Pesanan Ini?'), findsOneWidget);

    await tester.tap(find.text('Sedang ada keperluan mendadak'));

    await tester.pump();

    await tester.tap(find.text('Ya, Tolak'));
    await tester.pumpAndSettle();

    expect(find.text('Keputusan: rejected'), findsOneWidget);
  });

  testWidgets('Membatalkan penolakan mengembalikan Bottom Sheet', (
    tester,
  ) async {
    await prepareApp(tester);
    await openSheet(tester);

    await tester.tap(find.text('Tolak'));
    await tester.pumpAndSettle();

    expect(find.text('Tolak Pesanan Ini?'), findsOneWidget);

    await tester.tap(find.text('Batal'));
    await tester.pumpAndSettle();

    expect(find.text('Terima Pesanan'), findsOneWidget);

    expect(find.text('Keputusan: belum ada'), findsOneWidget);

    await tester.tap(find.text('Terima Pesanan'));
    await tester.pumpAndSettle();
  });

  testWidgets('Penawaran otomatis expired setelah countdown habis', (
    tester,
  ) async {
    await prepareApp(tester);
    await openSheet(tester);

    expect(find.text('22s'), findsOneWidget);

    // Memajukan waktu virtual tanpa menunggu 22 detik nyata.
    await tester.pump(const Duration(seconds: 22));
    await tester.pumpAndSettle();

    expect(find.text('Keputusan: expired'), findsOneWidget);
  });
}

class _TestApp extends StatelessWidget {
  final CourierOrder order;

  const _TestApp({required this.order});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: _TestHome(order: order),
    );
  }
}

class _TestHome extends StatefulWidget {
  final CourierOrder order;

  const _TestHome({required this.order});

  @override
  State<_TestHome> createState() => _TestHomeState();
}

class _TestHomeState extends State<_TestHome> {
  CourierOfferDecision? decision;

  Future<void> _showOrder() async {
    final result = await NewOrderBottomSheet.show(context, order: widget.order);

    if (!mounted) return;

    setState(() {
      decision = result;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            ElevatedButton(
              onPressed: _showOrder,
              child: const Text('Buka Pesanan'),
            ),
            const SizedBox(height: 16),
            Text('Keputusan: ${decision?.name ?? "belum ada"}'),
          ],
        ),
      ),
    );
  }
}
