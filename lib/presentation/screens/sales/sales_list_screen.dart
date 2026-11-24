import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings_sw.dart';
import '../../../core/utils/date_util.dart';
import '../../../data/models/sale_model.dart';
import '../../../data/repositories/sales_repository.dart';
import '../../providers/auth_provider.dart';
import 'receipt_screen.dart';

/// SalesListScreen - Orodha ya miamala yote ya mauzo.
/// Staff wanaweza kutafuta mauzo na kufungua risiti ya kila muamala papo hapo.
class SalesListScreen extends StatefulWidget {
  const SalesListScreen({super.key});

  @override
  State<SalesListScreen> createState() => _SalesListScreenState();
}

class _SalesListScreenState extends State<SalesListScreen> {
  final _repo = SalesRepository();
  final _searchCtrl = TextEditingController();
  final _currencyFmt = NumberFormat.currency(locale: 'sw', symbol: 'TZS ', decimalDigits: 0);

  List<SaleModel> _allSales = [];
  List<SaleModel> _filteredSales = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSales();
  }

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadSales() async {
    setState(() => _loading = true);
    try {
      final auth = context.read<AuthProvider>();
      // Cashier anaona mauzo yake tu (Firestore rules)
      final userId = auth.isSuperAdmin ? null : auth.currentUser?.uid;
      final sales = await _repo.getRecentSales(userId: userId, limit: 100);
      if (!mounted) return;
      setState(() {
        _allSales = sales;
        _filter(_searchCtrl.text);
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${SW.error}: $e')));
    }
  }

  void _filter(String query) {
    final q = query.trim().toLowerCase();
    setState(() {
      if (q.isEmpty) {
        _filteredSales = List.from(_allSales);
      } else {
        _filteredSales = _allSales.where((s) {
          final receiptMatch = s.receiptNumber.toLowerCase().contains(q);
          final customerMatch = (s.customerName ?? '').toLowerCase().contains(q);
          final cashierMatch = (s.cashierName ?? '').toLowerCase().contains(q);
          return receiptMatch || customerMatch || cashierMatch;
        }).toList();
      }
    });
  }

  void _openReceipt(SaleModel sale) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ReceiptScreen(sale: sale)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(SW.sales),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchCtrl,
              decoration: InputDecoration(
                hintText: 'Tafuta kwa namba ya risiti au jina la mteja...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchCtrl.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchCtrl.clear();
                          _filter('');
                        },
                      )
                    : null,
              ),
              onChanged: _filter,
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _filteredSales.isEmpty
                    ? Center(
                        child: Text(
                          _searchCtrl.text.isEmpty ? SW.noData : 'Hakuna mauzo yanayolingana',
                          style: const TextStyle(color: Colors.grey),
                        ),
                      )
                    : RefreshIndicator(
                        onRefresh: _loadSales,
                        child: ListView.builder(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                          itemCount: _filteredSales.length,
                          itemBuilder: (context, i) {
                            final sale = _filteredSales[i];
                            return _buildSaleCard(sale);
                          },
                        ),
                      ),
          ),
        ],
      ),
    );
  }

  Widget _buildSaleCard(SaleModel sale) {
    final tzTime = DateUtil.formatTanzania(sale.saleDate);
    final isPaid = sale.isFullyPaid;
    final statusColor = isPaid
        ? AppColors.primaryGreen
        : (sale.amountPaid > 0 ? AppColors.warning : AppColors.danger);
    final statusText = isPaid ? 'Imelipwa Kamili' : (sale.amountPaid > 0 ? 'Sehemu' : 'Deni');

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    sale.receiptNumber,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                  ),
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
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.access_time, size: 14, color: Colors.grey),
                const SizedBox(width: 4),
                Text(
                  '$tzTime (EAT)',
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
            if (sale.customerName != null && sale.customerName!.isNotEmpty) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.person_outline, size: 14, color: Colors.grey),
                  const SizedBox(width: 4),
                  Text(
                    'Mteja: ${sale.customerName!}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                ],
              ),
            ],
            const Divider(height: 16),
            // Muhtasari wa kiasi
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Jumla Kuu', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(
                      _currencyFmt.format(sale.totalAmount),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Kilicholipwa', style: TextStyle(fontSize: 11, color: Colors.grey)),
                    Text(
                      _currencyFmt.format(sale.totalPaidToDate),
                      style: const TextStyle(fontSize: 13, color: AppColors.primaryGreen, fontWeight: FontWeight.w600),
                    ),
                  ],
                ),
                if (sale.hasDebt)
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      const Text('Salio/Deni', style: TextStyle(fontSize: 11, color: Colors.grey)),
                      Text(
                        _currencyFmt.format(sale.balance),
                        style: const TextStyle(fontSize: 13, color: AppColors.danger, fontWeight: FontWeight.bold),
                      ),
                    ],
                  ),
              ],
            ),
            const SizedBox(height: 10),
            // Kitufe cha Fungua Risiti
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.receipt_long, size: 16),
                label: const Text('Fungua Risiti'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  textStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
                ),
                onPressed: () => _openReceipt(sale),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
