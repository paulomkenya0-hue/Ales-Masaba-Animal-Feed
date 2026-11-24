import 'package:flutter_test/flutter_test.dart';
import 'package:ales_masaba_feed/data/models/sale_model.dart';
import 'package:ales_masaba_feed/data/models/credit_model.dart';

SaleItemModel _item(String id, String name, double qty, double price, [String unit = 'Kg']) => SaleItemModel(
      productId: id,
      productName: name,
      unit: unit,
      quantity: qty,
      unitPrice: price,
      subtotal: qty * price,
    );

void main() {
  group('Mtihani wa Mahitaji ya Mauzo na Madeni (Verification Requirements)', () {
    test(
        'Muamala wenye bidhaa 3 (10,000, 8,000, 12,000 = 30,000): Awali 20,000 -> Baki 10,000; Baadaye 4,000 -> Baki 6,000',
        () {
      // 1. Bidhaa 3 zenye jumla ya mistari TZS 10,000, TZS 8,000, na TZS 12,000
      final items = [
        _item('p1', 'Chakula cha Kuku', 10, 1000, 'Kg'), // 10,000
        _item('p2', 'Chakula cha Ng\'ombe', 4, 2000, 'Kg'), // 8,000
        _item('p3', 'Pumba Safi', 6, 2000, 'Mfuko'), // 12,000
      ];

      expect(items[0].subtotal, 10000.0);
      expect(items[1].subtotal, 8000.0);
      expect(items[2].subtotal, 12000.0);

      final total = items.fold<double>(0, (acc, it) => acc + it.subtotal);
      expect(total, 30000.0, reason: 'Jumla ya mauzo lazima iwe TZS 30,000');

      // 2. Malipo ya awali ya TZS 20,000 wakati wa mauzo
      final initialSale = SaleModel(
        receiptNumber: 'AMAF-20261124-0001',
        customerId: 'cust-001',
        customerName: 'Juma Selemani',
        totalAmount: total,
        paymentMethod: PayMethod.cash,
        saleDate: '2026-11-24T10:00:00.000',
        items: items,
        initialAmountPaid: 20000,
        amountPaid: 20000,
      );

      expect(initialSale.totalAmount, 30000.0);
      expect(initialSale.amountPaidAtCheckout, 20000.0);
      expect(initialSale.totalPaidToDate, 20000.0);
      expect(initialSale.balance, 10000.0, reason: 'Salio lililobaki baada ya malipo ya awali lazima liwe TZS 10,000');
      expect(initialSale.hasDebt, isTrue);
      expect(initialSale.isFullyPaid, isFalse);
      expect(initialSale.paymentStatus, 'Sehemu');

      // 3. Kumbukumbu ya deni inayohusika (credit_sales)
      final creditRecord = CreditSaleModel(
        id: 'credit-001',
        saleId: 'AMAF-20261124-0001',
        receiptNumber: initialSale.receiptNumber,
        customerId: 'cust-001',
        customerName: 'Juma Selemani',
        amountOwed: total, // 30,000
        amountPaid: 20000, // 20,000
        status: 'Inadaiwa',
        createdAt: '2026-11-24T10:00:00.000',
      );

      expect(creditRecord.amountOwed, 30000.0);
      expect(creditRecord.amountPaid, 20000.0);
      expect(creditRecord.balance, 10000.0);
      expect(creditRecord.isFullyPaid, isFalse);

      // 4. Malipo ya baadaye ya TZS 4,000 yanapunguzwa kwenye deni
      final payment1 = PaymentModel(
        creditSaleId: creditRecord.id!,
        amount: 4000,
        paymentDate: '2026-11-25T14:30:00.000',
        method: PayMethod.mobileMoney,
        reference: 'MPESA123',
      );

      final updatedPaidAfterP1 = creditRecord.amountPaid + payment1.amount; // 24,000
      final updatedCreditAfterP1 = creditRecord.copyWith(
        amountPaid: updatedPaidAfterP1,
        status: updatedPaidAfterP1 >= creditRecord.amountOwed ? 'Imelipwa' : 'Inadaiwa',
      );

      final updatedSaleAfterP1 = initialSale.copyWith(
        amountPaid: updatedPaidAfterP1,
      );

      // Jumla ya asili (30,000) imehifadhiwa bila kubadilika
      expect(updatedSaleAfterP1.totalAmount, 30000.0, reason: 'Jumla ya mauzo ya asili lazima ibaki TZS 30,000');
      expect(updatedSaleAfterP1.amountPaidAtCheckout, 20000.0, reason: 'Kiasi cha checkout kinabaki 20,000');
      expect(updatedSaleAfterP1.totalPaidToDate, 24000.0, reason: 'Jumla ya malipo hadi sasa inakuwa 24,000');
      expect(updatedSaleAfterP1.balance, 6000.0, reason: 'Salio lazima lipungue hadi TZS 6,000');
      expect(updatedCreditAfterP1.balance, 6000.0);
      expect(updatedCreditAfterP1.status, 'Inadaiwa');

      // 5. Malipo ya mwisho ya TZS 6,000 (kulipa lote)
      final payment2 = PaymentModel(
        creditSaleId: creditRecord.id!,
        amount: 6000,
        paymentDate: '2026-11-26T09:00:00.000',
        method: PayMethod.cash,
      );

      final finalPaid = updatedPaidAfterP1 + payment2.amount; // 30,000
      final finalCredit = updatedCreditAfterP1.copyWith(
        amountPaid: finalPaid,
        status: finalPaid >= updatedCreditAfterP1.amountOwed ? 'Imelipwa' : 'Inadaiwa',
      );
      final finalSale = updatedSaleAfterP1.copyWith(
        amountPaid: finalPaid,
      );

      expect(finalSale.totalAmount, 30000.0);
      expect(finalSale.amountPaidAtCheckout, 20000.0);
      expect(finalSale.totalPaidToDate, 30000.0);
      expect(finalSale.balance, 0.0);
      expect(finalSale.isFullyPaid, isTrue);
      expect(finalSale.paymentStatus, 'Imelipwa');
      expect(finalCredit.balance, 0.0);
      expect(finalCredit.isFullyPaid, isTrue);
      expect(finalCredit.status, 'Imelipwa');
    });

    test('Mauzo yaliyolipwa kamili (Fully Paid Sale)', () {
      final sale = SaleModel(
        receiptNumber: 'AMAF-20261124-0002',
        totalAmount: 15000,
        paymentMethod: PayMethod.cash,
        saleDate: '2026-11-24T11:00:00.000',
        items: [_item('p1', 'Chakula cha Kuku', 15, 1000)],
      );

      expect(sale.amountPaidAtCheckout, 15000);
      expect(sale.totalPaidToDate, 15000);
      expect(sale.balance, 0);
      expect(sale.isFullyPaid, isTrue);
      expect(sale.hasDebt, isFalse);
      expect(sale.paymentStatus, 'Imelipwa');
    });

    test('Mauzo ya mkopo bila malipo ya awali (Credit sale with no initial payment)', () {
      final sale = SaleModel(
        receiptNumber: 'AMAF-20261124-0003',
        customerId: 'c-99',
        customerName: 'Amina Hamisi',
        totalAmount: 25000,
        paymentMethod: PayMethod.credit,
        saleDate: '2026-11-24T12:00:00.000',
        amountPaid: 0,
        initialAmountPaid: 0,
        items: [_item('p1', 'Pumba', 25, 1000)],
      );

      expect(sale.amountPaidAtCheckout, 0);
      expect(sale.totalPaidToDate, 0);
      expect(sale.balance, 25000);
      expect(sale.isFullyPaid, isFalse);
      expect(sale.hasDebt, isTrue);
      expect(sale.paymentStatus, 'Deni');
    });

    test('Mauzo ya zamani ya bidhaa moja (Legacy single-product sale)', () {
      // Legacy document ambapo bidhaa iliwekwa moja kwa moja bila array ya items
      final legacyDoc = {
        'receipt_number': 'AMAF-LEGACY-001',
        'customer_name': 'Mteja wa Zamani',
        'total_amount': 8500,
        'payment_method': 'Fedha Taslimu',
        'sale_date': '2025-10-10T08:00:00.000',
        'product_id': 'prod_legacy',
        'product_name': 'Chakula cha Samaki',
        'unit': 'Mfuko',
        'quantity': 1,
        'price': 8500,
      };

      final sale = SaleModel.fromMap(legacyDoc);
      expect(sale.items.length, 1);
      expect(sale.items.first.productName, 'Chakula cha Samaki');
      expect(sale.items.first.quantity, 1.0);
      expect(sale.items.first.unitPrice, 8500.0);
      expect(sale.items.first.subtotal, 8500.0);
      expect(sale.totalAmount, 8500.0);
      expect(sale.isFullyPaid, isTrue);
    });

    test('Mauzo ya zamani yasiyo na maelezo ya bidhaa kabisa', () {
      final minimalLegacy = {
        'receipt_number': 'AMAF-LEGACY-002',
        'total_amount': 12000,
        'payment_method': 'Mkopo',
        'sale_date': '2025-01-01T10:00:00.000',
      };

      final sale = SaleModel.fromMap(minimalLegacy);
      expect(sale.items.isEmpty, isTrue);
      expect(sale.totalAmount, 12000.0);
      expect(sale.amountPaidAtCheckout, 0.0);
      expect(sale.balance, 12000.0);
      expect(sale.paymentStatus, 'Deni');
    });
  });
}
