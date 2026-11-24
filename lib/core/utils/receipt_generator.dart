import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:intl/intl.dart';
import '../../data/models/sale_model.dart';
import 'date_util.dart';
import 'file_saver.dart';

/// Taarifa za biashara zinazoonekana juu ya risiti
class BusinessInfo {
  final String name;
  final String? phone;
  final String? address;
  final String? logoPath;
  const BusinessInfo({
    this.name = 'Ales Masaba Animal Feed',
    this.phone,
    this.address,
    this.logoPath,
  });
}

/// ReceiptGenerator - Hutengeneza risiti ya kitaalamu (PDF) kutoka kwenye SaleModel:
/// jina la biashara, namba ya risiti, tarehe na saa (Tanzania time), muuzaji, mteja,
/// bidhaa zote (jina, kiasi, kipimo, bei, jumla ya mstari), jumla kuu,
/// kiasi kilicholipwa wakati wa mauzo (checkout), jumla iliyolipwa hadi sasa,
/// na salio la sasa (deni lililobaki au IMELIPWA KAMILI).
class ReceiptGenerator {
  static final _currencyFmt = NumberFormat.currency(locale: 'sw', symbol: 'TZS ', decimalDigits: 0);

  static String _qty(double v) => v == v.roundToDouble() ? v.toStringAsFixed(0) : v.toStringAsFixed(2);

  /// Hujenga hati ya PDF ya risiti moja (A5 - inaweza kuchapishwa au kutumwa WhatsApp).
  /// Ukurasa unajipanua kwa bidhaa nyingi (MultiPage), hivyo orodha ndefu haikatiki.
  static Future<pw.Document> buildReceipt(SaleModel sale, {BusinessInfo business = const BusinessInfo()}) async {
    final doc = pw.Document();
    pw.MemoryImage? logo;

    if (business.logoPath != null && business.logoPath!.isNotEmpty) {
      final logoBytes = await platformLoadFileBytes(business.logoPath!);
      if (logoBytes != null) {
        logo = pw.MemoryImage(logoBytes);
      }
    }

    const small = pw.TextStyle(fontSize: 10);
    final tzFormattedDate = DateUtil.formatTanzania(sale.saleDate);

    doc.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a5,
        margin: const pw.EdgeInsets.all(24),
        build: (context) => [
          pw.Center(
            child: pw.Column(
              children: [
                if (logo != null) ...[
                  pw.Image(logo, height: 56, width: 56),
                  pw.SizedBox(height: 6),
                ],
                pw.Text(business.name, style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold)),
                if (business.address != null && business.address!.isNotEmpty)
                  pw.Text(business.address!, style: small),
                if (business.phone != null && business.phone!.isNotEmpty)
                  pw.Text('Simu: ${business.phone}', style: small),
                pw.SizedBox(height: 4),
                pw.Text('RISITI YA MAUZO', style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold, letterSpacing: 1.5)),
              ],
            ),
          ),
          pw.SizedBox(height: 10),
          pw.Divider(),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text('Namba ya Risiti: ${sale.receiptNumber}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
              pw.Text('Tarehe: $tzFormattedDate (EAT)', style: small),
            ],
          ),
          if (sale.cashierName != null && sale.cashierName!.isNotEmpty)
            pw.Text('Muuzaji: ${sale.cashierName}', style: small),
          if (sale.branchName != null && sale.branchName!.isNotEmpty)
            pw.Text('Tawi: ${sale.branchName}', style: small),
          if (sale.customerName != null && sale.customerName!.isNotEmpty)
            pw.Text('Mteja: ${sale.customerName}', style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 10),

          // Jedwali la bidhaa zilizonunuliwa
          if (sale.items.isNotEmpty) ...[
            pw.Table(
              border: const pw.TableBorder(bottom: pw.BorderSide(width: 0.5)),
              columnWidths: const {
                0: pw.FlexColumnWidth(3.0),
                1: pw.FlexColumnWidth(1.6),
                2: pw.FlexColumnWidth(1.6),
                3: pw.FlexColumnWidth(2.0),
              },
              children: [
                pw.TableRow(
                  decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.5))),
                  children: [
                    _cell('Bidhaa', bold: true),
                    _cell('Kiasi/Kipimo', bold: true, right: true),
                    _cell('Bei', bold: true, right: true),
                    _cell('Jumla', bold: true, right: true),
                  ],
                ),
                ...sale.items.map((item) {
                  final qtyUnit = '${_qty(item.quantity)} ${item.unit ?? ''}'.trim();
                  return pw.TableRow(children: [
                    _cell(item.productName ?? 'Bidhaa'),
                    _cell(qtyUnit.isNotEmpty ? qtyUnit : '—', right: true),
                    _cell(_currencyFmt.format(item.unitPrice), right: true),
                    _cell(_currencyFmt.format(item.subtotal), right: true),
                  ]);
                }),
              ],
            ),
          ] else ...[
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(vertical: 8),
              alignment: pw.Alignment.center,
              child: pw.Text(
                'Maelezo ya bidhaa hayapatikani (kumbukumbu ya zamani)',
                style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey700),
              ),
            ),
          ],

          pw.SizedBox(height: 10),
          _totalRow('JUMLA KUU YA MAUZO', _currencyFmt.format(sale.totalAmount),
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 3),
          _totalRow('Njia ya Malipo', sale.amountPaid > 0 ? sale.paymentMethod : 'Mkopo', style: small),
          if (sale.paymentReference != null && sale.paymentReference!.isNotEmpty)
            _totalRow('Namba ya Muamala', sale.paymentReference!, style: small),
          _totalRow('Kilicholipwa Wakati wa Mauzo', _currencyFmt.format(sale.amountPaidAtCheckout), style: small),
          _totalRow('Jumla Iliyolipwa Hadi Sasa', _currencyFmt.format(sale.totalPaidToDate),
              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold)),
          if (sale.changeGiven > 0)
            _totalRow('Chenji', _currencyFmt.format(sale.changeGiven), style: small),

          if (sale.hasDebt) ...[
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(8),
              decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text('DENI LILILOBAKI', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                  pw.Text(_currencyFmt.format(sale.balance), style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
                ],
              ),
            ),
          ] else ...[
            pw.SizedBox(height: 6),
            pw.Container(
              padding: const pw.EdgeInsets.all(6),
              alignment: pw.Alignment.center,
              decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.8)),
              child: pw.Text('IMELIPWA KAMILI', style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold)),
            ),
          ],
          pw.SizedBox(height: 18),
          pw.Center(child: pw.Text('Asante kwa Kununua Nasi!', style: const pw.TextStyle(fontSize: 10))),
        ],
      ),
    );

    return doc;
  }

  static pw.Widget _totalRow(String label, String value, {required pw.TextStyle style}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
        child: pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
          children: [pw.Text(label, style: style), pw.Text(value, style: style)],
        ),
      );

  static pw.Widget _cell(String text, {bool bold = false, bool right = false}) => pw.Padding(
        padding: const pw.EdgeInsets.symmetric(vertical: 4),
        child: pw.Text(
          text,
          textAlign: right ? pw.TextAlign.right : pw.TextAlign.left,
          style: pw.TextStyle(fontSize: 9, fontWeight: bold ? pw.FontWeight.bold : pw.FontWeight.normal),
        ),
      );

  /// Chapisha risiti moja kwa moja kwenye printer (inasaidia Android na Web)
  static Future<void> printReceipt(SaleModel sale, {BusinessInfo business = const BusinessInfo()}) async {
    final doc = await buildReceipt(sale, business: business);
    await Printing.layoutPdf(onLayout: (format) async => doc.save(), name: sale.receiptNumber);
  }

  /// Shiriki PDF kupitia WhatsApp, barua pepe, au pakua kwenye Chrome
  static Future<void> shareReceipt(SaleModel sale, {BusinessInfo business = const BusinessInfo()}) async {
    final doc = await buildReceipt(sale, business: business);
    await Printing.sharePdf(bytes: await doc.save(), filename: '${sale.receiptNumber}.pdf');
  }

  /// Hifadhi PDF kwenye kifaa (Android) au pakua kwenye kivinjari (Web)
  static Future<String> saveReceipt(SaleModel sale, {BusinessInfo business = const BusinessInfo()}) async {
    final doc = await buildReceipt(sale, business: business);
    final bytes = await doc.save();
    return platformSavePdf(bytes, '${sale.receiptNumber}.pdf');
  }
}
