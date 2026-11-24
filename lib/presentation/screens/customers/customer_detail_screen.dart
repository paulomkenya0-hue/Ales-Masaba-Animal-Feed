import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings_sw.dart';
import '../../../core/utils/date_util.dart';
import '../../../data/models/customer_model.dart';
import '../../../data/models/credit_model.dart';
import '../../../data/models/sale_model.dart';
import '../../../data/repositories/credit_repository.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../providers/auth_provider.dart';
import '../../widgets/record_payment_dialog.dart';
import '../sales/receipt_screen.dart';
import '../credit/credit_transaction_detail_screen.dart';

/// CustomerDetailScreen - Wasifu kamili na taarifa ya mteja (Statement):
/// 1. Historia ya ununuzi wote (mauzo yaliyolipwa yote na yenye madeni)
/// 2. Orodha ya miamala ya mikopo, bidhaa zilizochukuliwa, na historia ya malipo
class CustomerDetailScreen extends StatefulWidget {
  final CustomerModel customer;
  final int initialTab;
  const CustomerDetailScreen({super.key, required this.customer, this.initialTab = 0});

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  final _creditRepo = CreditRepository();
  final _salesRepo = SalesRepository();
  final _currencyFmt = NumberFormat.currency(locale: 'sw', symbol: 'TZS ', decimalDigits: 0);

  List<SaleModel> _purchases = [];
  List<CreditSaleModel> _credits = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthProvider>();
      final userId = auth.isSuperAdmin ? null : auth.currentUser?.uid;
      final customerId = widget.customer.id!;

      final results = await Future.wait([
        _salesRepo.getCustomerSales(customerId, userId: userId),
        _creditRepo.getCustomerCredits(customerId, createdBy: userId),
      ]);

      if (!mounted) return;
      setState(() {
        _purchases = results[0] as List<SaleModel>;
        _credits = results[1] as List<CreditSaleModel>;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${SW.error}: $e')));
    }
  }

  double get _totalBalance => _credits.fold(0, (total, c) => total + c.balance);

  Future<void> _showPaymentDialog(CreditSaleModel credit) async {
    final ok = await RecordPaymentDialog.show(context, credit);
    if (ok == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Malipo yamerekodiwa')));
      }
      _load();
    }
  }

  void _openReceipt(SaleModel sale) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReceiptScreen(sale: sale)),
    );
  }

  Future<void> _openCreditReceipt(CreditSaleModel credit) async {
    final sale = await _salesRepo.getSaleWithItems(credit.saleId);
    if (!mounted) return;
    if (sale != null) {
      // Sawazisha malipo ya sasa
      final syncedSale = sale.copyWith(amountPaid: credit.amountPaid);
      _openReceipt(syncedSale);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Taarifa za risiti ya muamala huu hazikupatikana')),
      );
    }
  }

  void _openCreditDetails(CreditSaleModel credit) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => CreditTransactionDetailScreen(credit: credit)),
    ).then((_) => _load());
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      initialIndex: widget.initialTab.clamp(0, 1),
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.customer.name),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.history), text: 'Historia ya Mauzo'),
              Tab(icon: Icon(Icons.credit_card), text: 'Miamala ya Mkopo'),
            ],
          ),
        ),
        body: _loading
            ? const Center(child: CircularProgressIndicator())
            : Column(
                children: [
                  // Kadi ya taarifa za mteja na salio
                  _buildCustomerHeader(),
                  Expanded(
                    child: TabBarView(
                      children: [
                        // Tab 1: Historia ya Mauzo Yote (Yaliyolipwa na Yenye Deni)
                        _buildPurchasesTab(),
                        // Tab 2: Miamala ya Mkopo
                        _buildCreditsTab(),
                      ],
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildCustomerHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
      child: Card(
        elevation: 1,
        color: AppColors.primaryGreen.withOpacity(0.06),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const CircleAvatar(
                    radius: 18,
                    backgroundColor: AppColors.primaryGreen,
                    foregroundColor: Colors.white,
                    child: Icon(Icons.person, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.customer.name,
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                        ),
                        Text(
                          '${widget.customer.phone ?? 'Bila simu'} • ${widget.customer.customerType}',
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (widget.customer.village != null && widget.customer.village!.isNotEmpty) ...[
                const SizedBox(height: 6),
                Row(
                  children: [
                    const Icon(Icons.place_outlined, size: 16, color: Colors.grey),
                    const SizedBox(width: 6),
                    Text(widget.customer.village!, style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
              ],
              const Divider(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(SW.totalOwed, style: TextStyle(fontWeight: FontWeight.bold)),
                  Text(
                    _currencyFmt.format(_totalBalance),
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                      color: _totalBalance > 0 ? AppColors.danger : AppColors.primaryGreen,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPurchasesTab() {
    if (_purchases.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text('Hakuna mauzo yaliyorekodiwa kwa mteja huyu', style: TextStyle(color: Colors.grey)),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _purchases.length,
        itemBuilder: (context, i) {
          final sale = _purchases[i];
          final tzDate = DateUtil.formatTanzania(sale.saleDate);
          final isPaid = sale.isFullyPaid;
          final statusColor = isPaid ? AppColors.primaryGreen : AppColors.danger;
          final statusText = isPaid ? 'Imelipwa Kamili' : 'Deni: ${_currencyFmt.format(sale.balance)}';

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(sale.receiptNumber, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                  const SizedBox(height: 4),
                  Text('$tzDate (EAT)', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                  const Divider(height: 14),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Jumla Kuu', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(_currencyFmt.format(sale.totalAmount), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Kilicholipwa', style: TextStyle(fontSize: 11, color: Colors.grey)),
                          Text(_currencyFmt.format(sale.totalPaidToDate), style: const TextStyle(fontSize: 13, color: AppColors.primaryGreen)),
                        ],
                      ),
                      if (sale.hasDebt)
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Salio', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Text(_currencyFmt.format(sale.balance), style: const TextStyle(fontSize: 13, color: AppColors.danger, fontWeight: FontWeight.bold)),
                          ],
                        ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      icon: const Icon(Icons.receipt_long, size: 16),
                      label: const Text('Fungua Risiti'),
                      onPressed: () => _openReceipt(sale),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCreditsTab() {
    if (_credits.isEmpty) {
      return RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          children: const [
            Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(
                child: Text('Mteja huyu hana historia ya mkopo', style: TextStyle(color: Colors.grey)),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        itemCount: _credits.length,
        itemBuilder: (context, i) {
          final credit = _credits[i];
          final tzDate = DateUtil.formatTanzania(credit.createdAt);
          final isPaid = credit.isFullyPaid;
          final statusColor = isPaid ? AppColors.primaryGreen : AppColors.danger;
          final statusText = isPaid ? 'Imelipwa Kamili' : 'Inadaiwa';

          return Card(
            margin: const EdgeInsets.only(bottom: 10),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _openCreditDetails(credit),
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          credit.receiptNumber ?? 'Muamala wa Mkopo',
                          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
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
                    const SizedBox(height: 4),
                    Text('$tzDate (EAT)', style: const TextStyle(fontSize: 11, color: Colors.grey)),
                    const Divider(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Deni la Asili', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Text(_currencyFmt.format(credit.amountOwed), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Kilicholipwa', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Text(_currencyFmt.format(credit.amountPaid), style: const TextStyle(fontSize: 13, color: AppColors.primaryGreen)),
                          ],
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            const Text('Salio', style: TextStyle(fontSize: 11, color: Colors.grey)),
                            Text(
                              isPaid ? 'TZS 0' : _currencyFmt.format(credit.balance),
                              style: TextStyle(
                                fontSize: 13,
                                color: isPaid ? AppColors.primaryGreen : AppColors.danger,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        TextButton.icon(
                          icon: const Icon(Icons.receipt_long, size: 16),
                          label: const Text('Fungua Risiti'),
                          onPressed: () => _openCreditReceipt(credit),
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
                            onPressed: () => _showPaymentDialog(credit),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
