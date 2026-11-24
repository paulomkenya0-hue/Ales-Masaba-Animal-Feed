import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings_sw.dart';
import '../../providers/dashboard_provider.dart';
import '../../providers/auth_provider.dart';
import '../products/product_list_screen.dart';
import '../sales/new_sale_screen.dart';
import '../sales/sales_list_screen.dart';
import '../credit/credit_list_screen.dart';
import '../customers/customer_list_screen.dart';
import '../expenses/expense_screen.dart';
import '../reports/reports_screen.dart';
import '../reports/my_sales_report_screen.dart';
import '../backup/backup_screen.dart';
import '../settings/settings_screen.dart';
import '../about/about_screen.dart';
import '../assistant/assistant_screen.dart';
import '../products/stock_movements_screen.dart';
import '../auth/login_screen.dart';
import '../../widgets/weekly_sales_chart.dart';
import '../../widgets/daily_closing_dialog.dart';
import '../../widgets/connectivity_banner.dart';

/// DashboardScreen - Mwonekano mkuu wa programu: takwimu, arifa, na uingiaji wa moduli zote
class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _currencyFmt = NumberFormat.currency(locale: 'sw', symbol: 'TZS ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _reload();
    });
  }

  Future<void> _reload() {
    final auth = context.read<AuthProvider>();
    return context.read<DashboardProvider>().loadDashboard(
          isSuperAdmin: auth.isSuperAdmin,
          userId: auth.currentUser?.uid,
        );
  }

  @override
  Widget build(BuildContext context) {
    final dash = context.watch<DashboardProvider>();
    final auth = context.watch<AuthProvider>();
    final isSuperAdmin = auth.isSuperAdmin;

    return Scaffold(
      appBar: AppBar(
        title: Text(isSuperAdmin
            ? SW.dashboard
            : (auth.currentUser?.branchName ?? SW.dashboard)),
        actions: [
          IconButton(
            icon: const Icon(Icons.smart_toy_outlined),
            tooltip: 'Msaidizi',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AssistantScreen()),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.info_outline),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AboutScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.settings_outlined),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())),
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await context.read<AuthProvider>().logout();
              if (context.mounted) {
                Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          const ConnectivityBanner(),
          Expanded(
            child: dash.isLoading
                ? const Center(child: CircularProgressIndicator())
                : RefreshIndicator(
                    onRefresh: _reload,
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Cashier haoni takwimu za jumla za biashara (stock/ripoti ya fedha)
                    if (!isSuperAdmin) ...[
                      Card(
                        color: AppColors.primaryGreen.withOpacity(0.08),
                        child: const Padding(
                          padding: EdgeInsets.all(16),
                          child: Row(
                            children: [
                              Icon(Icons.point_of_sale, color: AppColors.primaryGreen),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'Karibu! Tumia kitufe cha "Mauzo Mapya" chini kuanza mauzo.',
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.3,
                        children: [
                          _statCard(SW.myTodaySales, _currencyFmt.format(dash.todaySales), Icons.point_of_sale, AppColors.primaryGreen),
                          _statCard(SW.myTotalSalesCount, '${dash.todaySalesCount}', Icons.receipt_long_outlined, AppColors.darkGreen),
                          _statCard('Madeni Niliyoandika', _currencyFmt.format(dash.totalOutstandingCredit), Icons.people_outline, AppColors.danger),
                          _statCard(SW.lowStockProducts, '${dash.lowStockProducts.length}', Icons.warning_amber, AppColors.warning),
                        ],
                      ),
                      const SizedBox(height: 16),
                    ],

                    if (isSuperAdmin) ...[
                      if (dash.lowStockProducts.isNotEmpty || dash.todaySales == 0 || dash.backupOverdue)
                        _buildAlerts(dash),

                      GridView.count(
                        crossAxisCount: 2,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 12,
                        crossAxisSpacing: 12,
                        childAspectRatio: 1.3,
                        children: [
                          _statCard(SW.todaySales, _currencyFmt.format(dash.todaySales), Icons.point_of_sale, AppColors.primaryGreen),
                          _statCard(SW.todayProfit, _currencyFmt.format(dash.todayProfit), Icons.trending_up, AppColors.lightGreen),
                          _statCard(SW.weeklySales, _currencyFmt.format(dash.weeklySales), Icons.calendar_view_week, AppColors.warning),
                          _statCard(SW.monthlySales, _currencyFmt.format(dash.monthlySales), Icons.calendar_month, AppColors.darkGreen),
                          _statCard('Mauzo ya Mwaka', _currencyFmt.format(dash.yearlySales), Icons.calendar_today, AppColors.primaryGreen),
                          _statCard(SW.customersWithCredit, _currencyFmt.format(dash.totalOutstandingCredit), Icons.people_outline, AppColors.danger),
                          _statCard(SW.lowStockProducts, '${dash.lowStockProducts.length}', Icons.warning_amber, AppColors.warning),
                        ],
                      ),

                      const SizedBox(height: 24),
                      Text(SW.recentActivities, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      const SizedBox(height: 12),

                      if (dash.highestCreditCustomer != null)
                        Card(
                          child: ListTile(
                            leading: const Icon(Icons.person, color: AppColors.danger),
                            title: const Text(SW.highestCreditCustomer),
                            subtitle: Text('${dash.highestCreditCustomer!['name']} • ${dash.highestCreditCustomer!['phone'] ?? ''}'),
                            trailing: Text(_currencyFmt.format(dash.highestCreditCustomer!['balance'])),
                          ),
                        ),
                      if (dash.cashierPerformance.isNotEmpty) _rankCard('Utendaji wa Wauzaji (Mwezi huu)', dash.cashierPerformance),
                      if (dash.branchSales.length > 1) _rankCard('Mauzo kwa Tawi (Mwezi huu)', dash.branchSales),
                      const SizedBox(height: 16),
                    ],

                    _buildQuickActions(context, isSuperAdmin),

                    if (isSuperAdmin) ...[
                      const SizedBox(height: 24),
                      const WeeklySalesChart(),
                      const SizedBox(height: 16),
                      OutlinedButton.icon(
                        icon: const Icon(Icons.event_note),
                        label: const Text(SW.dailyClosingQuestion),
                        onPressed: () => DailyClosingDialog.show(context),
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NewSaleScreen())),
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text(SW.newSale),
        backgroundColor: AppColors.primaryGreen,
      ),
    );
  }

  Widget _rankCard(String title, List<Map<String, dynamic>> rows) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            ...rows.take(5).map((r) => Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(child: Text('${r['name']} (${r['count']})', overflow: TextOverflow.ellipsis)),
                      Text(_currencyFmt.format(r['total']), style: const TextStyle(fontWeight: FontWeight.w600)),
                    ],
                  ),
                )),
          ],
        ),
      ),
    );
  }

  Widget _buildAlerts(DashboardProvider dash) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.warning.withOpacity(0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.warning.withOpacity(0.4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: const [
              Icon(Icons.notifications_active, color: AppColors.warning),
              SizedBox(width: 8),
              Text(SW.notifications, style: TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          if (dash.todaySales == 0) const Text('• ${SW.alertNoSalesToday}'),
          if (dash.lowStockProducts.isNotEmpty) Text('• Bidhaa ${dash.lowStockProducts.length} zinapungua kwenye hifadhi'),
          if (dash.totalOutstandingCredit > 0) const Text('• ${SW.alertCustomersOwe}'),
          if (dash.backupOverdue) const Text('• ${SW.backupReminder}'),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Icon(icon, color: color, size: 26),
            Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            Text(
              value,
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: color),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildQuickActions(BuildContext context, bool isSuperAdmin) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _actionChip(context, SW.sales, Icons.receipt_long, const SalesListScreen()),
        if (isSuperAdmin)
          _actionChip(context, SW.products, Icons.inventory_2_outlined, const ProductListScreen()),
        if (isSuperAdmin)
          _actionChip(context, 'Historia ya Hifadhi', Icons.swap_vert, const StockMovementsScreen()),
        _actionChip(context, SW.customers, Icons.people_alt_outlined, const CustomerListScreen()),
        _actionChip(context, SW.creditList, Icons.credit_score_outlined, const CreditListScreen()),
        if (!isSuperAdmin)
          _actionChip(context, SW.mySalesReport, Icons.bar_chart_outlined, const MySalesReportScreen()),
        if (isSuperAdmin) ...[
          _actionChip(context, SW.expenses, Icons.receipt_long_outlined, const ExpenseScreen()),
          _actionChip(context, SW.reports, Icons.bar_chart_outlined, const ReportsScreen()),
          _actionChip(context, SW.backup, Icons.backup_outlined, const BackupScreen()),
        ],
      ],
    );
  }

  Widget _actionChip(BuildContext context, String label, IconData icon, Widget screen) {
    return ActionChip(
      avatar: Icon(icon, size: 18, color: AppColors.primaryGreen),
      label: Text(label),
      onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => screen)),
    );
  }
}
