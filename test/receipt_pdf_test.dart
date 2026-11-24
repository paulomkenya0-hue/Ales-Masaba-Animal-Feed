import 'package:flutter_test/flutter_test.dart';
import 'package:ales_masaba_feed/data/models/sale_model.dart';
import 'package:ales_masaba_feed/core/utils/receipt_generator.dart';

void main() {
  test('ReceiptGenerator - buildReceipt hutengeneza PDF yenye bidhaa zote na maelezo ya malipo', () async {
    final sale = SaleModel(
      receiptNumber: 'AMAF-20261124-0001',
      customerId: 'cust-1',
      customerName: 'Juma Selemani',
      cashierName: 'Paulo Mkenya',
      branchName: 'Tawi Kuu Masaba',
      totalAmount: 30000,
      paymentMethod: PayMethod.cash,
      saleDate: '2026-11-24T07:00:00.000Z',
      initialAmountPaid: 20000,
      amountPaid: 24000,
      items: [
        SaleItemModel(productId: '1', productName: 'Chakula cha Kuku', quantity: 10, unit: 'Kg', unitPrice: 1000, subtotal: 10000),
        SaleItemModel(productId: '2', productName: 'Chakula cha Ng\'ombe', quantity: 4, unit: 'Kg', unitPrice: 2000, subtotal: 8000),
        SaleItemModel(productId: '3', productName: 'Pumba Safi', quantity: 6, unit: 'Mfuko', unitPrice: 2000, subtotal: 12000),
      ],
    );

    final doc = await ReceiptGenerator.buildReceipt(sale);
    final bytes = await doc.save();
    expect(bytes, isNotEmpty);
    expect(bytes.length, greaterThan(1000));
  });

  test('ReceiptGenerator - buildReceipt inakubali mauzo ya zamani bila items', () async {
    final legacySale = SaleModel.fromMap({
      'receipt_number': 'AMAF-LEGACY-001',
      'total_amount': 5000,
      'payment_method': 'Fedha Taslimu',
      'sale_date': '2025-01-01T10:00:00.000',
    });

    final doc = await ReceiptGenerator.buildReceipt(legacySale);
    final bytes = await doc.save();
    expect(bytes, isNotEmpty);
  });
}
