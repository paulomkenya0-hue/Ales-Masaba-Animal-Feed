import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:ales_masaba_feed/data/models/sale_model.dart';
import 'package:ales_masaba_feed/presentation/screens/sales/receipt_screen.dart';
import 'package:ales_masaba_feed/presentation/providers/settings_provider.dart';

void main() {
  testWidgets('ReceiptScreen - Huonyesha risiti ya bidhaa nyingi, bei, saa za TZ, na muhtasari wa malipo',
      (WidgetTester tester) async {
    // Mauzo yenye bidhaa 3: 10,000 + 8,000 + 12,000 = 30,000
    // Awali: 20,000. Baadaye: 4,000 (total paid 24,000). Salio: 6,000
    final sale = SaleModel(
      receiptNumber: 'AMAF-20261124-0001',
      customerId: 'cust-1',
      customerName: 'Juma Selemani',
      totalAmount: 30000,
      paymentMethod: PayMethod.cash,
      saleDate: '2026-11-24T07:00:00.000Z', // 07:00 UTC = 10:00 Tanzania time
      initialAmountPaid: 20000,
      amountPaid: 24000, // Total paid to date
      items: [
        SaleItemModel(productId: '1', productName: 'Chakula cha Kuku', quantity: 10, unit: 'Kg', unitPrice: 1000, subtotal: 10000),
        SaleItemModel(productId: '2', productName: 'Chakula cha Ng\'ombe', quantity: 4, unit: 'Kg', unitPrice: 2000, subtotal: 8000),
        SaleItemModel(productId: '3', productName: 'Pumba Safi', quantity: 6, unit: 'Mfuko', unitPrice: 2000, subtotal: 12000),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ],
        child: MaterialApp(
          home: ReceiptScreen(sale: sale),
        ),
      ),
    );

    await tester.pump();

    // 1. Thibitisha namba ya risiti na mteja
    expect(find.textContaining('AMAF-20261124-0001'), findsAtLeastNWidgets(1));
    expect(find.text('Juma Selemani'), findsAtLeastNWidgets(1));

    // 2. Thibitisha tarehe na saa ya Tanzania (10:00 EAT)
    expect(find.textContaining('24/11/2026 10:00'), findsAtLeastNWidgets(1));

    // 3. Thibitisha bidhaa 3 kwenye mistari yake
    expect(find.text('Chakula cha Kuku'), findsOneWidget);
    expect(find.text('10 Kg'), findsOneWidget);

    expect(find.text('Chakula cha Ng\'ombe'), findsOneWidget);
    expect(find.text('4 Kg'), findsOneWidget);

    expect(find.text('Pumba Safi'), findsOneWidget);
    expect(find.text('6 Mfuko'), findsOneWidget);

    // 4. Thibitisha muhtasari wa fedha:
    // Jumla Kuu: 30,000
    // Kilicholipwa checkout: 20,000
    // Jumla iliyolipwa hadi sasa: 24,000
    // Salio lililobaki: 6,000
    expect(find.textContaining('30,000'), findsAtLeastNWidgets(1));
    expect(find.textContaining('20,000'), findsAtLeastNWidgets(1));
    expect(find.textContaining('24,000'), findsAtLeastNWidgets(1));
    expect(find.textContaining('6,000'), findsAtLeastNWidgets(1));
    expect(find.text('DENI LILILOBAKI:'), findsOneWidget);

    // 5. Thibitisha vitufe vya Print na Share
    expect(find.byIcon(Icons.print), findsOneWidget);
    expect(find.byIcon(Icons.share), findsOneWidget);
  });

  testWidgets('ReceiptScreen - Huonyesha IMELIPWA KAMILI mauzo yakilipwa yote',
      (WidgetTester tester) async {
    final paidSale = SaleModel(
      receiptNumber: 'AMAF-20261124-0002',
      customerName: 'Amina Hamisi',
      totalAmount: 15000,
      paymentMethod: PayMethod.cash,
      saleDate: '2026-11-24T08:30:00.000Z',
      initialAmountPaid: 15000,
      amountPaid: 15000,
      items: [
        SaleItemModel(productId: '1', productName: 'Chakula cha Kuku', quantity: 15, unit: 'Kg', unitPrice: 1000, subtotal: 15000),
      ],
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ],
        child: MaterialApp(
          home: ReceiptScreen(sale: paidSale),
        ),
      ),
    );

    await tester.pump();

    expect(find.text('IMELIPWA KAMILI'), findsAtLeastNWidgets(1));
    expect(find.text('DENI LILILOBAKI:'), findsNothing);
  });

  testWidgets('ReceiptScreen - Huonyesha taarifa za mauzo ya zamani bila items',
      (WidgetTester tester) async {
    final legacySale = SaleModel.fromMap({
      'receipt_number': 'AMAF-LEGACY-999',
      'total_amount': 7000,
      'payment_method': 'Fedha Taslimu',
      'sale_date': '2025-05-01T12:00:00.000',
    });

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ],
        child: MaterialApp(
          home: ReceiptScreen(sale: legacySale),
        ),
      ),
    );

    await tester.pump();

    expect(find.textContaining('AMAF-LEGACY-999'), findsAtLeastNWidgets(1));
    expect(find.textContaining('Maelezo ya bidhaa hayapatikani'), findsOneWidget);
  });
}
