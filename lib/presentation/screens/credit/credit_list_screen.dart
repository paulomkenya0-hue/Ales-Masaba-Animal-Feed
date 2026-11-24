import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings_sw.dart';
import '../../../core/utils/date_util.dart';
import '../../../data/repositories/credit_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../../data/models/credit_model.dart';
import '../../../data/models/sale_model.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/record_payment_dialog.dart';
import '../sales/receipt_screen.dart';
import 'credit_transaction_detail_screen.dart';

/// CreditListScreen - Orodha ya wateja na miamala ya mikopo:
/// Staff wanaweza:
/// - Kuona madeni yanayodaiwa na yale yaliyolipwa kamili
/// - Kufungua muamala kuona bidhaa zilizochukuliwa, bei, muda, na historia ya malipo
/// - Kufungua risiti ya muamala (Open receipt)
/// - Kurekodi malipo ya sehemu au kamili
class CreditListScreen extends StatefulWidget {
  const CreditListScreen({super.key});

  @override
  State<CreditListScreen> createState() => _CreditListScreenState();
}

class _CreditListScreenState extends State<CreditListScreen> {
  final _creditRepo = CreditRepository();
  final _salesRepo = SalesRepository();
  final _currencyFmt = NumberFormat.currency(locale: 'sw', symbol: 'TZS ', decimalDigits: 0);

  List<CreditSaleModel> _credits = [];
  bool _loading = true;
  String _filter = 'active'; // 'active' (Inayodaiwa) au 'all' (Yote)

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthProvider>();
      final createdBy = auth.isSuperAdmin ? null : auth.currentUser?.uid;

      if (_filter == 'active') {
        _credits = await _creditRepo.getActiveCredits(createdBy: createdBy);
      } else {
        _credits = await _creditRepo.getAllCredits(createdBy: createdBy);
      }
    } catch (e) {
      _credits = [];
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${SW.error}: $e')));
      }
    }
    if (mounted) setState(() => _loading = false);
  }

  Future<void> _showPaymentDialog(CreditSaleModel credit) async {
    final ok = await RecordPaymentDialog.show(context, credit);
    if (ok == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Malipo yamerekodiwa')));
      }
      _load();
    }
  }

  Future<void> _openReceipt(CreditSaleModel credit) async {
    final sale = await _salesRepo.getSaleWithItems(credit.saleId);
    if (!mounted) return;
    if (sale != null) {
      final syncedSale = sale.copyWith(amountPaid: credit.amountPaid);
      Navigator.push(
        context,
        MaterialPageRoute(builder: (_) => ReceiptScreen(sale: syncedSale)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Risiti ya muamala huu haikupatikana')),
      );
    }
  }

  void _openTransactionDetail(CreditSaleModel credit) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreditTransactionDetailScreen(credit: credit)),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text(SW.creditList)),
      body: Column(
        children: [
          // Kichujio: Inayodaiwa / Yote (Pamoja na zilizolipwa)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: SegmentedButton<String>(
                    segments: const [
                      ButtonSegment(value: 'active', label: Text('Inayodaiwa'), icon: Icon(Icons.schedule)),
                      ButtonSegment(value: 'all', label: Text('Yote'), icon: Icon(Icons.list_alt)),
                    ],
                    selected: {_filter},
                    onSelectionChanged: (val) {
                      setState(() => _filter = val.first);
                      _load();
                    },
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _credits.isEmpty
                    ? Center(
                        child: Text(
                          _filter == 'active' ? 'Hakuna madeni yanayodaiwa' : SW.noData,
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _load,
                        child: ListView.builder(
                          padding: const EdgeInsets.all(16),
                          itemCount: _credits.length,
                          itemBuilder: (context, i) {
                            final c = _credits[i];
                            return _buildCreditCard(c);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildCreditCard(CreditSaleModel c) {
    final tzDate = DateUtil.formatTanzania(c.createdAt);
    final isPaid = c.isFullyPaid;
    final statusColor = isPaid ? AppColors.primaryGreen : AppColors.danger;
    final statusText = isPaid ? 'Imelipwa Kamili' : 'Inadaiwa';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _openTransactionDetail(c),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 18,
                        backgroundColor: statusColor.withOpacity(0.12),
                        child: Icon(Icons.person, color: statusColor, size: 20),
                      ),
                      const SizedBox(width: 10),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c.customerName ?? 'Mteja wa Mkopo',
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          if (c.customerPhone != null && c.customerPhone!.isNotEmpty)
                            Text(
                              c.customerPhone!,
                              style: const TextStyle(fontSize: 12, color: Colors.grey),
                            ),
                        ],
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: statusColor.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: statusColor.withOpacity(0.3)),
                    ),
                    child: Text(
                      statusText,
                      style: TextStyle(color: statusColor, fontWeight: FontWeight.bold, fontSize: 11),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.access_time, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    '$tzDate (EAT)',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                  if (c.receiptNumber != null) ...[
                    const SizedBox(width: 8),
                    Text(
                      '• ${c.receiptNumber!}',
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                  ],
                ],
              ),
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Jumla ya Asili', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text(
                        _currencyFmt.format(c.amountOwed),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Kilicholipwa', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text(
                        _currencyFmt.format(c.amountPaid),
                        style: const TextStyle(fontSize: 13, color: AppColors.primaryGreen, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Salio', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text(
                        isPaid ? 'TZS 0' : _currencyFmt.format(c.balance),
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isPaid ? AppColors.primaryGreen : AppColors.danger,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  OutlinedButton.icon(
                    icon: const Icon(Icons.receipt_long, size: 15),
                    label: const Text('Fungua Risiti'),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      textStyle: const TextStyle(fontSize: 12),
                    ),
                    onPressed: () => _openReceipt(c),
                  ),
                  if (!isPaid) ...[
                    const SizedBox(width: 8),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.payment, size: 15),
                      label: const Text(SW.makePayment),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        textStyle: const TextStyle(fontSize: 12),
                      ),
                      onPressed: () => _showPaymentDialog(c),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
