class CreditSaleModel {
  final String? id;
  final String saleId;
  final String? receiptNumber;
  final String customerId;
  final String? customerName;
  final String? customerPhone;
  final double amountOwed;
  final double amountPaid;
  final String status; // Inadaiwa | Imelipwa
  final String createdAt;
  final String? createdBy; // Firebase uid wa aliyefanya mauzo haya

  CreditSaleModel({
    this.id,
    required this.saleId,
    this.receiptNumber,
    required this.customerId,
    this.customerName,
    this.customerPhone,
    required this.amountOwed,
    this.amountPaid = 0,
    this.status = 'Inadaiwa',
    required this.createdAt,
    this.createdBy,
  });

  double get balance => (amountOwed - amountPaid).clamp(0, double.infinity).toDouble();
  bool get isFullyPaid => balance <= 0.0001;

  CreditSaleModel copyWith({
    String? id,
    String? saleId,
    String? receiptNumber,
    String? customerId,
    String? customerName,
    String? customerPhone,
    double? amountOwed,
    double? amountPaid,
    String? status,
    String? createdAt,
    String? createdBy,
  }) {
    return CreditSaleModel(
      id: id ?? this.id,
      saleId: saleId ?? this.saleId,
      receiptNumber: receiptNumber ?? this.receiptNumber,
      customerId: customerId ?? this.customerId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      amountOwed: amountOwed ?? this.amountOwed,
      amountPaid: amountPaid ?? this.amountPaid,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      createdBy: createdBy ?? this.createdBy,
    );
  }

  factory CreditSaleModel.fromMap(Map<String, dynamic> map, {String? id}) => CreditSaleModel(
        id: id ?? map['id'] as String?,
        saleId: map['sale_id'] as String,
        receiptNumber: map['receipt_number'] as String?,
        customerId: map['customer_id'] as String,
        customerName: map['customer_name'] as String?,
        customerPhone: map['customer_phone'] as String?,
        amountOwed: (map['amount_owed'] as num).toDouble(),
        amountPaid: (map['amount_paid'] as num?)?.toDouble() ?? 0,
        status: map['status'] as String? ?? 'Inadaiwa',
        createdAt: map['created_at'] as String,
        createdBy: map['created_by'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'sale_id': saleId,
        'receipt_number': receiptNumber,
        'customer_id': customerId,
        'customer_name': customerName,
        'customer_phone': customerPhone,
        'amount_owed': amountOwed,
        'amount_paid': amountPaid,
        'status': status,
        'created_at': createdAt,
        'created_by': createdBy,
      };
}

class PaymentModel {
  final String? id;
  final String creditSaleId;
  final double amount;
  final String paymentDate;
  final String? notes;
  final String method; // Fedha Taslimu | Pesa ya Simu
  final String? reference; // namba ya muamala (Pesa ya Simu)
  final String? cashierId;
  final String? cashierName;

  PaymentModel({
    this.id,
    required this.creditSaleId,
    required this.amount,
    required this.paymentDate,
    this.notes,
    this.method = 'Fedha Taslimu',
    this.reference,
    this.cashierId,
    this.cashierName,
  });

  factory PaymentModel.fromMap(Map<String, dynamic> map, {String? id}) => PaymentModel(
        id: id ?? map['id'] as String?,
        creditSaleId: map['credit_sale_id'] as String,
        amount: (map['amount'] as num).toDouble(),
        paymentDate: map['payment_date'] as String,
        notes: map['notes'] as String?,
        method: map['method'] as String? ?? 'Fedha Taslimu',
        reference: map['reference'] as String?,
        cashierId: map['cashier_id'] as String?,
        cashierName: map['cashier_name'] as String?,
      );

  Map<String, dynamic> toMap() => {
        'credit_sale_id': creditSaleId,
        'amount': amount,
        'payment_date': paymentDate,
        'notes': notes,
        'method': method,
        'reference': reference,
        'cashier_id': cashierId,
        'cashier_name': cashierName,
      };
}
