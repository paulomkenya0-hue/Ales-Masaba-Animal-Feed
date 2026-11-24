/// Njia za malipo zinazotumika kwenye mauzo.
/// 'Fedha Taslimu' na 'Mkopo' zilikuwepo tangu mwanzo (data ya zamani inabaki sahihi).
class PayMethod {
  static const cash = 'Fedha Taslimu';
  static const mobileMoney = 'Pesa ya Simu';
  static const credit = 'Mkopo';

  /// Njia zinazoweza kutumika kupokea pesa (Mkopo si njia ya kupokea pesa)
  static const receivable = [cash, mobileMoney];
}

class SaleItemModel {
  final String? id;
  final String? saleId;
  final String productId;
  final String? productName; // kwa ajili ya kuonyesha tu
  final String? unit; // Kg, Mfuko, Lita...
  final double quantity;
  final double unitPrice;
  final double subtotal;

  SaleItemModel({
    this.id,
    this.saleId,
    required this.productId,
    this.productName,
    this.unit,
    required this.quantity,
    required this.unitPrice,
    required this.subtotal,
  });

  SaleItemModel copyWith({double? quantity, double? unitPrice}) {
    final q = quantity ?? this.quantity;
    final p = unitPrice ?? this.unitPrice;
    return SaleItemModel(
      id: id,
      saleId: saleId,
      productId: productId,
      productName: productName,
      unit: unit,
      quantity: q,
      unitPrice: p,
      subtotal: q * p,
    );
  }

  factory SaleItemModel.fromMap(Map<String, dynamic> map) => SaleItemModel(
        saleId: map['sale_id'] as String?,
        productId: map['product_id'] as String,
        productName: map['product_name'] as String?,
        unit: map['unit'] as String?,
        quantity: (map['quantity'] as num).toDouble(),
        unitPrice: (map['unit_price'] as num).toDouble(),
        subtotal: (map['subtotal'] as num).toDouble(),
      );

  /// Muundo wa kuhifadhiwa ndani ya 'items' array kwenye sale doc ya Firestore
  Map<String, dynamic> toMap() => {
        'product_id': productId,
        'product_name': productName,
        'unit': unit,
        'quantity': quantity,
        'unit_price': unitPrice,
        'subtotal': subtotal,
      };
}

class SaleModel {
  final String? id;
  final String receiptNumber;
  final String? customerId;
  final String? customerName; // kwa ajili ya kuonyesha tu (imehifadhiwa moja kwa moja kwenye doc)
  final double totalAmount;

  /// Njia iliyotumika kulipa kiasi cha awali: Fedha Taslimu | Pesa ya Simu.
  /// 'Mkopo' ikiwa hakuna kiasi kilicholipwa wakati wa mauzo.
  final String paymentMethod;
  final String saleDate;
  final String? userId; // Firebase Auth uid wa aliyeuza
  final String? cashierName;
  final String? branchName;
  final List<SaleItemModel> items;

  /// Kiasi kilicholipwa wakati wa kufanya mauzo (checkout / malipo ya awali).
  final double initialAmountPaid;

  /// Jumla ya kiasi kilicholipwa hadi sasa (pamoja na malipo yote ya baadaye ya deni).
  final double amountPaid;

  final String? paymentReference; // namba ya muamala wa Pesa ya Simu
  final double changeGiven; // chenji (ikiwa mteja alitoa zaidi ya jumla - Taslimu)

  /// Ufunguo wa kuzuia mauzo kurudiwa (retry / bonyeza mara mbili)
  final String? clientRequestId;

  SaleModel({
    this.id,
    required this.receiptNumber,
    this.customerId,
    this.customerName,
    required this.totalAmount,
    required this.paymentMethod,
    required this.saleDate,
    this.userId,
    this.cashierName,
    this.branchName,
    this.items = const [],
    double? initialAmountPaid,
    double? amountPaid,
    this.paymentReference,
    this.changeGiven = 0,
    this.clientRequestId,
  })  : amountPaid = amountPaid ?? (paymentMethod == PayMethod.credit ? 0 : totalAmount),
        initialAmountPaid = initialAmountPaid ??
            (amountPaid ?? (paymentMethod == PayMethod.credit ? 0 : totalAmount));

  /// Kiasi kilicholipwa wakati wa mauzo
  double get amountPaidAtCheckout => initialAmountPaid;

  /// Jumla ya malipo hadi sasa
  double get totalPaidToDate => amountPaid;

  double get balance => (totalAmount - amountPaid).clamp(0, double.infinity).toDouble();
  bool get isFullyPaid => balance <= 0.0001;
  bool get hasDebt => !isFullyPaid;

  /// Hali ya malipo kwa kuonyesha: Imelipwa | Sehemu | Deni
  String get paymentStatus => isFullyPaid ? 'Imelipwa' : (amountPaid > 0 ? 'Sehemu' : 'Deni');

  SaleModel copyWith({
    String? id,
    String? receiptNumber,
    String? customerId,
    String? customerName,
    double? totalAmount,
    String? paymentMethod,
    String? saleDate,
    String? userId,
    String? cashierName,
    String? branchName,
    List<SaleItemModel>? items,
    double? initialAmountPaid,
    double? amountPaid,
    String? paymentReference,
    double? changeGiven,
    String? clientRequestId,
  }) {
    return SaleModel(
      id: id ?? this.id,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      totalAmount: totalAmount ?? this.totalAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      saleDate: saleDate ?? this.saleDate,
      userId: userId ?? this.userId,
      cashierName: cashierName ?? this.cashierName,
      branchName: branchName ?? this.branchName,
      items: items ?? this.items,
      initialAmountPaid: initialAmountPaid ?? this.initialAmountPaid,
      amountPaid: amountPaid ?? this.amountPaid,
      paymentReference: paymentReference ?? this.paymentReference,
      changeGiven: changeGiven ?? this.changeGiven,
      clientRequestId: clientRequestId ?? this.clientRequestId,
    );
  }

  factory SaleModel.fromMap(Map<String, dynamic> map, {String? id}) {
    final method = map['payment_method'] as String? ?? PayMethod.cash;
    final total = (map['total_amount'] as num).toDouble();

    // 1. Soma bidhaa (items)
    var itemsList = (map['items'] as List<dynamic>? ?? [])
        .map((i) => SaleItemModel.fromMap(Map<String, dynamic>.from(i as Map)))
        .toList();

    // Utangamano wa data za zamani (legacy single-product sale bila array ya items)
    if (itemsList.isEmpty && (map['product_name'] != null || map['product_id'] != null)) {
      itemsList = [
        SaleItemModel(
          productId: map['product_id'] as String? ?? 'legacy',
          productName: map['product_name'] as String?,
          unit: map['unit'] as String?,
          quantity: (map['quantity'] as num?)?.toDouble() ?? 1.0,
          unitPrice: (map['unit_price'] as num? ?? map['price'] as num?)?.toDouble() ?? total,
          subtotal: (map['subtotal'] as num?)?.toDouble() ?? total,
        ),
      ];
    }

    // 2. Kiasi kilicholipwa hadi sasa (amount_paid)
    final paidToDate = (map['amount_paid'] as num?)?.toDouble() ??
        (method == PayMethod.credit ? 0.0 : total);

    // 3. Kiasi kilicholipwa wakati wa mauzo (initial_amount_paid / amount_paid_at_checkout)
    final initialPaid = (map['initial_amount_paid'] as num?)?.toDouble() ??
        (map['amount_paid_at_checkout'] as num?)?.toDouble() ??
        paidToDate;

    return SaleModel(
      id: id ?? map['id'] as String?,
      receiptNumber: map['receipt_number'] as String,
      customerId: map['customer_id'] as String?,
      customerName: map['customer_name'] as String?,
      totalAmount: total,
      paymentMethod: method,
      saleDate: map['sale_date'] as String,
      userId: map['user_id'] as String?,
      cashierName: map['cashier_name'] as String?,
      branchName: map['branch_name'] as String?,
      items: itemsList,
      initialAmountPaid: initialPaid,
      amountPaid: paidToDate,
      paymentReference: map['payment_reference'] as String?,
      changeGiven: (map['change_given'] as num?)?.toDouble() ?? 0,
      clientRequestId: map['client_request_id'] as String?,
    );
  }

  Map<String, dynamic> toMap() => {
        'receipt_number': receiptNumber,
        'customer_id': customerId,
        'customer_name': customerName,
        'total_amount': totalAmount,
        'payment_method': paymentMethod,
        'sale_date': saleDate,
        'user_id': userId,
        'cashier_name': cashierName,
        'branch_name': branchName,
        'items': items.map((i) => i.toMap()).toList(),
        'initial_amount_paid': initialAmountPaid,
        'amount_paid': amountPaid,
        'balance': balance,
        'payment_status': paymentStatus,
        'payment_reference': paymentReference,
        'change_given': changeGiven,
        'client_request_id': clientRequestId,
      };
}
