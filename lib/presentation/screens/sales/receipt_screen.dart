import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/strings_sw.dart';
import '../../../core/utils/receipt_generator.dart';
import '../../../core/utils/date_util.dart';
import '../../../data/models/sale_model.dart';
import '../../providers/settings_provider.dart';

/// ReceiptScreen - Huonyesha risiti ya mauzo kwenye kioo (on-screen) na muonekano
/// wa PDF (print preview), pamoja na vitendo vya Chapisha, Shiriki, na Pakua/Hifadhi.
class ReceiptScreen extends StatelessWidget {
  final SaleModel sale;
  const ReceiptScreen({super.key, required this.sale});

  static final _currencyFmt = NumberFormat.currency(locale: 'sw', symbol: 'TZS ', decimalDigits: 0);

  static String _qty(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  BusinessInfo _business(SettingsProvider settings) => BusinessInfo(
        name: settings.businessName,
        phone: settings.settings['phone'] as String?,
        address: settings.settings['address'] as String?,
        logoPath: settings.settings['logo_path'] as String?,
      );

  @override
  Widget build(BuildContext context) {
    final business = _business(context.watch<SettingsProvider>());

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: Text('${SW.receipt} ${sale.receiptNumber}'),
          bottom: const TabBar(
            tabs: [
              Tab(icon: Icon(Icons.receipt_long), text: 'Risiti'),
              Tab(icon: Icon(Icons.picture_as_pdf), text: 'Muonekano wa PDF'),
            ],
          ),
          actions: [
            IconButton(
              tooltip: SW.print,
              icon: const Icon(Icons.print),
              onPressed: () async {
                await ReceiptGenerator.printReceipt(sale, business: business);
              },
            ),
            IconButton(
              tooltip: SW.sharePdf,
              icon: const Icon(Icons.share),
              onPressed: () async {
                await ReceiptGenerator.shareReceipt(sale, business: business);
              },
            ),
            IconButton(
              tooltip: SW.savePdf,
              icon: const Icon(Icons.download),
              onPressed: () async {
                final messenger = ScaffoldMessenger.of(context);
                final res = await ReceiptGenerator.saveReceipt(sale, business: business);
                messenger.showSnackBar(SnackBar(content: Text(res)));
              },
            ),
          ],
        ),
        body: Column(
          children: [
            // Muhtasari wa haraka juu ya risiti
            Container(
              width: double.infinity,
              color: (sale.hasDebt ? AppColors.danger : AppColors.primaryGreen).withOpacity(0.08),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              child: Row(
                children: [
                  Icon(sale.hasDebt ? Icons.schedule : Icons.check_circle,
                      color: sale.hasDebt ? AppColors.danger : AppColors.primaryGreen),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      sale.hasDebt
                          ? 'Mauzo yenye deni - salio lililobaki: ${_currencyFmt.format(sale.balance)}'
                          : 'Mauzo yamekamilika - IMELIPWA KAMILI',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  // Tab 1: Risiti Kwenye Kioo (On-screen Receipt)
                  _buildOnScreenReceipt(context, business),
                  // Tab 2: PdfPreview
                  PdfPreview(
                    build: (format) async => (await ReceiptGenerator.buildReceipt(sale, business: business)).save(),
                    pdfFileName: '${sale.receiptNumber}.pdf',
                    canChangePageFormat: false,
                    canChangeOrientation: false,
                    canDebug: false,
                    allowPrinting: true,
                    allowSharing: true,
                    loadingWidget: const Center(child: CircularProgressIndicator()),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOnScreenReceipt(BuildContext context, BusinessInfo business) {
    final tzFormattedDate = DateUtil.formatTanzania(sale.saleDate);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Card(
            elevation: 2,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Kichwa cha Risiti
                  Text(
                    business.name,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                  ),
                  if (business.address != null && business.address!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        business.address!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  if (business.phone != null && business.phone!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        'Simu: ${business.phone}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  const SizedBox(height: 8),
                  const Text(
                    'RISITI YA MAUZO',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, letterSpacing: 1.5),
                  ),
                  const Divider(height: 24, thickness: 1),

                  // Taarifa za Risiti
                  _infoRow('Namba ya Risiti:', sale.receiptNumber, boldValue: true),
                  _infoRow('Tarehe na Saa (EAT):', '$tzFormattedDate (Saa za TZ)'),
                  if (sale.customerName != null && sale.customerName!.isNotEmpty)
                    _infoRow('Mteja:', sale.customerName!, boldValue: true),
                  if (sale.cashierName != null && sale.cashierName!.isNotEmpty)
                    _infoRow('Muuzaji:', sale.cashierName!),
                  if (sale.branchName != null && sale.branchName!.isNotEmpty)
                    _infoRow('Tawi:', sale.branchName!),

                  const Divider(height: 24, thickness: 1),

                  // Orodha ya Bidhaa (Line Items)
                  const Text(
                    'Bidhaa Zilizouzwa',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  if (sale.items.isNotEmpty) ...[
                    Table(
                      columnWidths: const {
                        0: FlexColumnWidth(3.0),
                        1: FlexColumnWidth(1.6),
                        2: FlexColumnWidth(1.8),
                        3: FlexColumnWidth(2.0),
                      },
                      border: const TableBorder(
                        bottom: BorderSide(color: Colors.black12, width: 1),
                      ),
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
                        ...sale.items.map((item) {
                          final qtyUnit = '${_qty(item.quantity)} ${item.unit ?? ''}'.trim();
                          return TableRow(
                            decoration: const BoxDecoration(
                              border: Border(bottom: BorderSide(color: Color(0x0D000000), width: 0.5)),
                            ),
                            children: [
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                child: Text(item.productName ?? 'Bidhaa', style: const TextStyle(fontSize: 12)),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                child: Text(qtyUnit.isNotEmpty ? qtyUnit : '—', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                child: Text(_currencyFmt.format(item.unitPrice), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12)),
                              ),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                child: Text(_currencyFmt.format(item.subtotal), textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              ),
                            ],
                          );
                        }),
                      ],
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.grey.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Maelezo ya bidhaa hayapatikani (kumbukumbu ya zamani ya mauzo)',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 12, color: Colors.grey),
                      ),
                    ),
                  ],

                  const SizedBox(height: 16),
                  const Divider(height: 1, thickness: 1),
                  const SizedBox(height: 12),

                  // Muhtasari wa Fedha na Malipo
                  _amountRow('JUMLA KUU YA MAUZO:', _currencyFmt.format(sale.totalAmount), isBig: true),
                  const SizedBox(height: 4),
                  _amountRow('Njia ya Malipo:', sale.amountPaid > 0 ? sale.paymentMethod : 'Mkopo'),
                  if (sale.paymentReference != null && sale.paymentReference!.isNotEmpty)
                    _amountRow('Namba ya Muamala:', sale.paymentReference!),
                  _amountRow('Kilicholipwa Wakati wa Mauzo:', _currencyFmt.format(sale.amountPaidAtCheckout)),
                  _amountRow('Jumla Iliyolipwa Hadi Sasa:', _currencyFmt.format(sale.totalPaidToDate), bold: true),
                  if (sale.changeGiven > 0)
                    _amountRow('Chenji:', _currencyFmt.format(sale.changeGiven)),

                  const SizedBox(height: 12),
                  if (sale.hasDebt) ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: AppColors.danger.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.danger.withOpacity(0.3)),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'DENI LILILOBAKI:',
                            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.danger),
                          ),
                          Text(
                            _currencyFmt.format(sale.balance),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: AppColors.danger),
                          ),
                        ],
                      ),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(10),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: AppColors.primaryGreen.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: AppColors.primaryGreen.withOpacity(0.4)),
                      ),
                      child: const Text(
                        'IMELIPWA KAMILI',
                        textAlign: TextAlign.center,
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14, color: AppColors.primaryGreen),
                      ),
                    ),
                  ],

                  const SizedBox(height: 24),
                  const Text(
                    'Asante kwa Kununua Nasi!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontStyle: FontStyle.italic, fontSize: 12, color: Colors.grey),
                  ),

                  const SizedBox(height: 20),
                  // Vitendo vya haraka chini ya risiti
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.print_outlined),
                          label: const Text(SW.print),
                          onPressed: () => ReceiptGenerator.printReceipt(sale, business: business),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: OutlinedButton.icon(
                          icon: const Icon(Icons.share_outlined),
                          label: const Text(SW.sharePdf),
                          onPressed: () => ReceiptGenerator.shareReceipt(sale, business: business),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value, {bool boldValue = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2.5),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 150,
            child: Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(fontSize: 12, fontWeight: boldValue ? FontWeight.bold : FontWeight.normal),
            ),
          ),
        ],
      ),
    );
  }

  Widget _amountRow(String label, String value, {bool bold = false, bool isBig = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: isBig ? 14 : 12,
              fontWeight: isBig || bold ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: isBig ? 15 : 12,
              fontWeight: isBig || bold ? FontWeight.bold : FontWeight.normal,
              color: isBig ? AppColors.primaryGreen : null,
            ),
          ),
        ],
      ),
    );
  }
}
