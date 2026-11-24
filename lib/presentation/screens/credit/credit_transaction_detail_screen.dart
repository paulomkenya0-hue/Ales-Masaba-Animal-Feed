import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings_sw.dart';
import '../../../core/utils/date_util.dart';
import '../../../data/models/credit_model.dart';
import '../../../data/models/sale_model.dart';
import '../../../data/repositories/credit_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/record_payment_dialog.dart';
import '../sales/receipt_screen.dart';

/// CreditTransactionDetailScreen - Inaonyesha muamala wa mkopo kwa undani:
/// - Bidhaa zote alizochukua mteja (jina, kiasi, kipimo, bei, jumla ya kila bidhaa)
/// - Tarehe na muda wa asili (Tanzania time)
/// - Jumla ya mauzo ya asili (iliyohifadhiwa bila kubadilika)
/// - Kiasi kilicholipwa awali na jumla iliyolipwa hadi sasa
/// - Salio lililobaki (au "IMELIPWA KAMILI" likifikia sifuri)
/// - Historia ya malipo yote ya baadaye yaliyofanyika kwenye muamala huu
/// - Kitufe cha kufungua risiti (Open receipt)
/// - Kitufe cha kurekodi malipo mapya (kama bado kuna deni)
class CreditTransactionDetailScreen extends StatefulWidget {
  final CreditSaleModel credit;
  const CreditTransactionDetailScreen({super.key, required this.credit});

  @override
  State<CreditTransactionDetailScreen> createState() => _CreditTransactionDetailScreenState();
}

class _CreditTransactionDetailScreenState extends State<CreditTransactionDetailScreen> {
  final _salesRepo = SalesRepository();
  final _creditRepo = CreditRepository();
  final _currencyFmt = NumberFormat.currency(locale: 'sw', symbol: 'TZS ', decimalDigits: 0);

  late CreditSaleModel _currentCredit;
  SaleModel? _sale;
  List<PaymentModel> _payments = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _currentCredit = widget.credit;
    _loadDetails();
  }

  Future<void> _loadDetails() async {
    setState(() => _loading = true);
    try {
      // 1. Pata mauzo ya asili yaliyounganishwa na saleId
      final sale = await _salesRepo.getSaleWithItems(_currentCredit.saleId);

      // 2. Pata historia ya malipo ya baadaye ya mkopo huu
      final payments = _currentCredit.id != null
          ? await _creditRepo.getPaymentHistory(_currentCredit.id!)
          : <PaymentModel>[];

      // 3. Hakikisha taarifa za deni ziko sahihi (kama kuna doc iliyosasishwa)
      CreditSaleModel updatedCredit = _currentCredit;
      if (_currentCredit.id != null) {
        final reloaded = await _creditRepo.getCreditBySaleId(_currentCredit.saleId);
        if (reloaded != null) updatedCredit = reloaded;
      }

      if (!mounted) return;
      setState(() {
        _sale = sale;
        _payments = payments;
        _currentCredit = updatedCredit;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${SW.error}: $e')));
    }
  }

  Future<void> _recordPayment() async {
    final ok = await RecordPaymentDialog.show(context, _currentCredit);
    if (ok == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Malipo yamerekodiwa kwa mafanikio')));
      }
      await _loadDetails();
    }
  }

  void _openReceipt() {
    if (_sale == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Taarifa za risiti zinapakuliwa...')),
      );
      return;
    }
    // Sawazisha salio la sasa kwenye sale model kabla ya kuifungua
    final updatedSale = _sale!.copyWith(
      amountPaid: _currentCredit.amountPaid,
    );
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReceiptScreen(sale: updatedSale)),
    );
  }

  static String _qty(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  @override
  Widget build(BuildContext context) {
    final isPaid = _currentCredit.isFullyPaid;
    final tzCreated = DateUtil.formatTanzania(_currentCredit.createdAt);

    return Scaffold(
      appBar: AppBar(
        title: Text('Muamala wa Mkopo ${_currentCredit.receiptNumber ?? ''}'),
        actions: [
          IconButton(
            tooltip: 'Fungua Risiti',
            icon: const Icon(Icons.receipt_long),
            onPressed: _openReceipt,
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadDetails,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  // Hali ya malipo (Banner)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: (isPaid ? AppColors.primaryGreen : AppColors.danger).withOpacity(0.09),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: (isPaid ? AppColors.primaryGreen : AppColors.danger).withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          isPaid ? Icons.check_circle : Icons.pending_actions,
                          color: isPaid ? AppColors.primaryGreen : AppColors.danger,
                          size: 28,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                isPaid ? 'IMELIPWA KAMILI' : 'INADAIWA',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                  color: isPaid ? AppColors.primaryGreen : AppColors.danger,
                                ),
                              ),
                              Text(
                                isPaid
                                    ? 'Deni hili limelipwa lote na halina salio.'
                                    : 'Salio lililobaki: ${_currencyFmt.format(_currentCredit.balance)}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Muhtasari wa Asili wa Muamala
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Taarifa za Asili za Muamala',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                          const Divider(height: 20),
                          if (_currentCredit.receiptNumber != null)
                            _row('Namba ya Risiti:', _currentCredit.receiptNumber!, bold: true),
                          _row('Mteja:', _currentCredit.customerName ?? '—', bold: true),
                          if (_currentCredit.customerPhone != null)
                            _row('Namba ya Simu:', _currentCredit.customerPhone!),
                          _row('Tarehe na Saa (EAT):', '$tzCreated (Saa za TZ)'),
                          const Divider(height: 20),
                          _row('Jumla Kuu ya Asili:', _currencyFmt.format(_currentCredit.amountOwed), bold: true),
                          _row('Kiasi Kilicholipwa Hadi Sasa:', _currencyFmt.format(_currentCredit.amountPaid),
                              valueColor: AppColors.primaryGreen),
                          _row(
                            'Deni Lililobaki:',
                            isPaid ? 'TZS 0 (Imelipwa Kamili)' : _currencyFmt.format(_currentCredit.balance),
                            bold: true,
                            valueColor: isPaid ? AppColors.primaryGreen : AppColors.danger,
                          ),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Orodha ya Bidhaa Alizochukua (Line Items)
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Bidhaa Alizochukua Mteja',
                                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              TextButton.icon(
                                icon: const Icon(Icons.receipt_long, size: 16),
                                label: const Text('Fungua Risiti'),
                                onPressed: _openReceipt,
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          if (_sale != null && _sale!.items.isNotEmpty) ...[
                            Table(
                              columnWidths: const {
                                0: FlexColumnWidth(3.0),
                                1: FlexColumnWidth(1.6),
                                2: FlexColumnWidth(1.8),
                                3: FlexColumnWidth(2.0),
                              },
                              border: const TableBorder(bottom: BorderSide(color: Colors.black12, width: 0.5)),
                              children: [
                                const TableRow(
                                  decoration: BoxDecoration(color: Color(0x0A000000)),
                                  children: [
                                    Padding(padding: EdgeInsets.all(6), child: Text('Bidhaa', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                    Padding(padding: EdgeInsets.all(6), child: Text('Kiasi', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                    Padding(padding: EdgeInsets.all(6), child: Text('Bei', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                    Padding(padding: EdgeInsets.all(6), child: Text('Jumla', textAlign: TextAlign.right, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                                  ],
                                ),
                                ..._sale!.items.map((it) {
                                  final qtyUnit = '${_qty(it.quantity)} ${it.unit ?? ''}'.trim();
                                  return TableRow(
                                    decoration: const BoxDecoration(
                                      border: Border(bottom: BorderSide(color: Color(0x0D000000), width: 0.5)),
                                    ),
                                    children: [
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                        child: Text(it.productName ?? 'Bidhaa', style: const TextStyle(fontSize: 12)),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                        child: Text(qtyUnit.isNotEmpty ? qtyUnit : '—', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                        child: Text(_currencyFmt.format(it.unitPrice), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
                                      ),
                                      Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                        child: Text(_currencyFmt.format(it.subtotal), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                                      ),
                                    ],
                                  );
                                }),
                              ],
                            ),
                          ] else if (_sale != null && _sale!.items.isEmpty) ...[
                            Container(
                              padding: const EdgeInsets.all(12),
                              alignment: Alignment.center,
                              child: const Text(
                                'Maelezo ya bidhaa hayapatikani (kumbukumbu ya zamani)',
                                style: TextStyle(color: Colors.grey, fontSize: 12),
                              ),
                            ),
                          ] else ...[
                            const Center(child: Padding(padding: EdgeInsets.all(12), child: Text('Taarifa za bidhaa hazikupatikana'))),
                          ],
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Historia ya Malipo ya Baadaye (Payments Subcollection)
                  Card(
                    elevation: 1,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                '${SW.paymentHistory} (${_payments.length})',
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                              ),
                              if (!isPaid)
                                ElevatedButton.icon(
                                  icon: const Icon(Icons.payment, size: 16),
                                  label: const Text(SW.makePayment),
                                  style: ElevatedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                    textStyle: const TextStyle(fontSize: 12),
                                  ),
                                  onPressed: _recordPayment,
                                ),
                            ],
                          ),
                          const Divider(height: 20),
                          if (_payments.isEmpty)
                            const Padding(
                              padding: EdgeInsets.symmetric(vertical: 16),
                              child: Center(
                                child: Text('Bado hakuna malipo ya baadaye yaliyorekodiwa', style: TextStyle(color: Colors.grey)),
                              ),
                            )
                          else
                            ..._payments.map((p) {
                              final pDate = DateUtil.formatTanzania(p.paymentDate);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 8),
                                padding: const EdgeInsets.all(10),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryGreen.withOpacity(0.05),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(color: AppColors.primaryGreen.withOpacity(0.2)),
                                ),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Icon(Icons.check_circle_outline, color: AppColors.primaryGreen, size: 20),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                _currencyFmt.format(p.amount),
                                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primaryGreen),
                                              ),
                                              Text(
                                                pDate,
                                                style: const TextStyle(fontSize: 11, color: Colors.grey),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Njia: ${p.method}${p.reference != null ? ' (${p.reference})' : ''}',
                                            style: const TextStyle(fontSize: 12),
                                          ),
                                          if (p.cashierName != null)
                                            Text(
                                              'Mpokeaji: ${p.cashierName}',
                                              style: const TextStyle(fontSize: 11, color: Colors.grey),
                                            ),
                                          if (p.notes != null && p.notes!.isNotEmpty)
                                            Text(
                                              'Maelezo: ${p.notes}',
                                              style: const TextStyle(fontSize: 11, fontStyle: FontStyle.italic),
                                            ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                        ],
                      ),
                    ),
                  ),

                  const SizedBox(height: 24),

                  // Vitufe vya vitendo vya chini
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.receipt_long),
                          label: const Text('Fungua Risiti'),
                          onPressed: _openReceipt,
                        ),
                      ),
                      if (!isPaid) ...[
                        const SizedBox(width: 12),
                        Expanded(
                          child: ElevatedButton.icon(
                            icon: const Icon(Icons.payments_outlined),
                            label: const Text(SW.makePayment),
                            onPressed: _recordPayment,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
    );
  }

  Widget _row(String label, String value, {bool bold = false, Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
