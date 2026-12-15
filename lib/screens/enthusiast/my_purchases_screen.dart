import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:url_launcher/url_launcher.dart';
import 'package:printing/printing.dart';
import '../../models/order_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class MyPurchasesScreen extends StatelessWidget {
  const MyPurchasesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    if (user == null) {
      return Scaffold(
        appBar: AppBar(
          leading: const BackToLandingLeading(),
          title: const Text('My Purchases'),
        ),
        body: const Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('My Purchases'),
      ),
      body: StreamBuilder<List<OrderModel>>(
        stream: FirestoreService.instance.streamBuyerOrders(user.uid),
        builder: (ctx, snap) {
          if (snap.hasError) {
            // Log error to console and show a helpful message so developers can inspect the browser console
            // (useful for Firestore index / permission errors that can make the stream empty)
            // ignore: avoid_print
            print('MyPurchasesStream error: ${snap.error}');
            final errStr = snap.error.toString();
            // Attempt to extract the Firebase console create-index URL from the error message
            final uriRegex = RegExp(
              r'https:\/\/console\.firebase\.google\.com\/.*?create-index.*?\)',
            );
            final match = uriRegex.firstMatch(errStr);
            String? indexUrl;
            if (match != null) {
              indexUrl = errStr.substring(match.start, match.end);
              // strip trailing ')' if present
              if (indexUrl.endsWith(')')) {
                indexUrl = indexUrl.substring(0, indexUrl.length - 1);
              }
            }

            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 72,
                    color: AppColors.error,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Failed to load purchases',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 8),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      errStr,
                      style: const TextStyle(
                        color: AppColors.textHint,
                        fontSize: 12,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (indexUrl != null)
                    TextButton.icon(
                      onPressed: () async {
                        final uri = Uri.parse(indexUrl!);
                        if (await canLaunchUrl(uri)) {
                          await launchUrl(
                            uri,
                            mode: LaunchMode.externalApplication,
                          );
                        } else {
                          if (context.mounted) {
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Cannot open link')),
                            );
                          }
                        }
                      },
                      icon: const Icon(Icons.open_in_new),
                      label: const Text(
                        'Open Firestore index creation in Console',
                      ),
                    ),
                  if (indexUrl == null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16),
                      child: Text(
                        'If you see a create-index URL in your browser console, open it to create the required Firestore index.',
                        style: const TextStyle(
                          color: AppColors.textHint,
                          fontSize: 12,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            );
          }
          if (snap.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          final orders = snap.data ?? [];
          if (orders.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 80,
                    color: AppColors.border,
                  ),
                  SizedBox(height: 16),
                  Text(
                    "You haven't ordered anything yet",
                    style: TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 16,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    "Browse artworks and materials to get started",
                    style: TextStyle(color: AppColors.textHint),
                  ),
                ],
              ),
            );
          }
          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: orders.length,
            separatorBuilder: (_, _) => const SizedBox(height: 12),
            itemBuilder: (_, i) => _PurchaseCard(order: orders[i]),
          );
        },
      ),
    );
  }
}

class _PurchaseCard extends StatelessWidget {
  final OrderModel order;
  const _PurchaseCard({required this.order});

  Color get _sc {
    switch (order.status) {
      case 'delivered':
        return AppColors.success;
      case 'cancelled':
        return AppColors.error;
      case 'shipped':
        return AppColors.info;
      case 'processing':
        return AppColors.purple;
      default:
        return AppColors.warning;
    }
  }

  IconData get _si {
    switch (order.status) {
      case 'delivered':
        return Icons.check_circle_outline;
      case 'cancelled':
        return Icons.cancel_outlined;
      case 'shipped':
        return Icons.local_shipping_outlined;
      case 'processing':
        return Icons.settings_outlined;
      default:
        return Icons.pending_outlined;
    }
  }

  @override
  Widget build(BuildContext context) => Card(
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Order #${order.id.substring(0, 8).toUpperCase()}',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: _sc.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: _sc.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(_si, size: 13, color: _sc),
                    const SizedBox(width: 4),
                    Text(
                      order.status.toUpperCase(),
                      style: TextStyle(
                        fontSize: 10,
                        color: _sc,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            DateFormat('MMMM d, yyyy – h:mm a').format(order.createdAt),
            style: const TextStyle(fontSize: 12, color: AppColors.textHint),
          ),
          const Divider(height: 16),
          ...order.items.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                children: [
                  Container(
                    width: 10,
                    height: 10,
                    margin: const EdgeInsets.only(right: 8, top: 2),
                    decoration: BoxDecoration(
                      color: AppColors.purple.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                    ),
                  ),
                  Expanded(
                    child: Text(
                      '${item.itemName} × ${item.quantity}',
                      style: const TextStyle(fontSize: 13),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '₱${(item.unitPrice * item.quantity).toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const Divider(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Delivered to: ${order.shippingAddress.city}',
                style: const TextStyle(
                  fontSize: 12,
                  color: AppColors.textSecondary,
                ),
              ),
              Text(
                '₱ ${order.total.toStringAsFixed(2)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: AppColors.purple,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          if (order.trackingNumber != null) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(
                  Icons.local_shipping_outlined,
                  size: 14,
                  color: AppColors.info,
                ),
                const SizedBox(width: 4),
                Text(
                  'Tracking: ${order.trackingNumber}',
                  style: const TextStyle(fontSize: 12, color: AppColors.info),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          if (order.status == 'shipped')
            Align(
              alignment: Alignment.centerRight,
              child: ElevatedButton.icon(
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (_) => AlertDialog(
                      title: const Text('Confirm Delivery'),
                      content: const Text(
                        'Have you received your order? This will mark it as delivered and allow you to print your receipt.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(context, false),
                          child: const Text('Not Yet'),
                        ),
                        ElevatedButton(
                          onPressed: () => Navigator.pop(context, true),
                          child: const Text('Yes, Received'),
                        ),
                      ],
                    ),
                  );
                  if (confirmed != true) return;
                  try {
                    await FirestoreService.instance.updateOrderStatus(
                      order.id,
                      'delivered',
                    );
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Order confirmed as delivered'),
                          backgroundColor: AppColors.success,
                        ),
                      );
                    }
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text('Failed to confirm delivery: $e'),
                          backgroundColor: AppColors.error,
                        ),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.check_circle_outline),
                label: const Text('Confirm Delivery'),
              ),
            ),
          if (order.status == 'delivered')
            Align(
              alignment: Alignment.centerRight,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        final pdf = await _buildReceiptPdf(order);
                        await Printing.layoutPdf(
                          onLayout: (format) async => pdf.save(),
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Print failed: $e')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.print, size: 16),
                    label: const Text('Print'),
                  ),
                  const SizedBox(width: 8),
                  TextButton.icon(
                    onPressed: () async {
                      try {
                        final pdf = await _buildReceiptPdf(order);
                        final bytes = await pdf.save();
                        await Printing.sharePdf(
                          bytes: bytes,
                          filename: 'receipt_${order.id.substring(0, 8)}.pdf',
                        );
                      } catch (e) {
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Save failed: $e')),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.save_alt, size: 16),
                    label: const Text('Save as PDF'),
                  ),
                ],
              ),
            ),
        ],
      ),
    ),
  );
}

Future<pw.Document> _buildReceiptPdf(OrderModel order) async {
  final doc = pw.Document();
  final logoImage = await _loadLogoImage();
  final receiptNumber = 'VA-${_safeShortId(order.id)}';
  final orderNumber = _safeShortId(order.id);
  final transactionDate = DateFormat('MMMM d, yyyy').format(order.createdAt);
  final transactionTime = DateFormat('h:mm a').format(order.createdAt);
  final paymentMethod = _hasValue(order.paymentMethod)
      ? order.paymentMethod
      : 'Not available';
  final paymentStatus = _paymentStatusLabel(order.status);
  final deliveryAddress = order.shippingAddress.formatted;
  final sellerGroups = _groupItemsBySeller(order.items);

  doc.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4,
      margin: const pw.EdgeInsets.all(32),
      build: (context) => [
        if (logoImage != null) ...[
          pw.Center(child: pw.Image(logoImage, width: 72, height: 72)),
          pw.SizedBox(height: 10),
        ],
        pw.Center(
          child: pw.Text(
            'VIEWART',
            style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Center(
          child: pw.Text(
            'Virtual Museum and Art Marketplace',
            style: pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Center(
          child: pw.Text(
            'OFFICIAL PURCHASE RECEIPT',
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey900,
            ),
          ),
        ),
        pw.SizedBox(height: 12),
        pw.Divider(color: PdfColors.grey400, thickness: 1),
        pw.SizedBox(height: 16),
        _sectionHeader('RECEIPT INFORMATION'),
        _infoGrid([
          _infoEntry('Receipt Number', receiptNumber),
          _infoEntry('Order Number', orderNumber),
          _infoEntry('Transaction Date', transactionDate),
          _infoEntry('Transaction Time', transactionTime),
          _infoEntry('Order Status', _orderStatusLabel(order.status)),
        ]),
        pw.SizedBox(height: 10),
        _sectionHeader('CUSTOMER INFORMATION'),
        _infoGrid([
          _infoEntry('Buyer Name', order.buyerName),
          _infoEntry('Email Address', order.buyerEmail),
          if (_hasValue(order.shippingAddress.phone))
            _infoEntry('Contact Number', order.shippingAddress.phone),
          _infoEntry('Delivery Address', deliveryAddress),
        ]),
        pw.SizedBox(height: 10),
        _sectionHeader('SELLER INFORMATION'),
        ..._buildSellerSections(sellerGroups),
        pw.SizedBox(height: 10),
        _sectionHeader('VIEWART PLATFORM INFORMATION'),
        pw.Text(
          'This transaction was processed through ViewArt, a Virtual Museum and Art Marketplace.',
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
          textAlign: pw.TextAlign.left,
        ),
        pw.SizedBox(height: 10),
        _sectionHeader('ORDER DETAILS'),
        _orderDetailsTable(sellerGroups),
        pw.SizedBox(height: 12),
        _paymentSummary(
          order.subtotal,
          order.platformFee,
          order.shippingFee,
          order.total,
        ),
        pw.SizedBox(height: 10),
        _sectionHeader('PAYMENT INFORMATION'),
        _infoGrid([
          _infoEntry('Payment Method', paymentMethod),
          if (_hasValue(paymentStatus))
            _infoEntry('Payment Status', paymentStatus),
        ]),
        pw.SizedBox(height: 10),
        _sectionHeader('DELIVERY INFORMATION'),
        _infoGrid([
          _infoEntry('Recipient Name', order.shippingAddress.fullName),
          _infoEntry('Shipping Address', deliveryAddress),
          if (_hasValue(order.shippingAddress.phone))
            _infoEntry('Contact Number', order.shippingAddress.phone),
          if (_hasValue(order.trackingNumber))
            _infoEntry('Tracking Number', order.trackingNumber!),
        ]),
        pw.SizedBox(height: 10),
        _sectionHeader('ORDER STATUS'),
        pw.Container(
          padding: const pw.EdgeInsets.all(10),
          decoration: pw.BoxDecoration(
            border: pw.Border.all(color: PdfColors.grey400),
            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
          ),
          child: pw.Text(
            _orderStatusLabel(order.status),
            style: const pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(height: 20),
        pw.Divider(color: PdfColors.grey500, thickness: 1),
        pw.SizedBox(height: 10),
        pw.Center(
          child: pw.Text(
            'Thank you for choosing ViewArt!',
            style: const pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Center(
          child: pw.Text(
            'Supporting Artists, Inspiring Creativity.',
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Center(
          child: pw.Text(
            'ViewArt connects buyers with independent artists and sellers. Product fulfillment is handled by the identified seller.',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
            textAlign: pw.TextAlign.center,
          ),
        ),
        pw.SizedBox(height: 8),
        pw.Center(
          child: pw.Text(
            'support@viewart.ph | ViewArt',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Center(
          child: pw.Text(
            'Receipt generated on ${DateFormat('MMMM d, yyyy').format(DateTime.now())}',
            style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
          ),
        ),
      ],
    ),
  );

  return doc;
}

Future<pw.ImageProvider?> _loadLogoImage() async {
  try {
    final byteData = await rootBundle.load('assets/logo.png');
    return pw.MemoryImage(byteData.buffer.asUint8List());
  } catch (_) {
    return null;
  }
}

String _safeShortId(String id) {
  final trimmed = id.trim();
  if (trimmed.isEmpty) return 'UNKNOWN';
  return trimmed.length <= 8
      ? trimmed.toUpperCase()
      : trimmed.substring(0, 8).toUpperCase();
}

bool _hasValue(String? value) => value != null && value.trim().isNotEmpty;

String _orderStatusLabel(String status) {
  switch (status.toLowerCase()) {
    case 'pending':
      return 'Pending';
    case 'processing':
      return 'Processing';
    case 'shipped':
      return 'Shipped';
    case 'delivered':
      return 'Delivered';
    case 'cancelled':
    case 'canceled':
      return 'Cancelled';
    default:
      return status.isNotEmpty
          ? status[0].toUpperCase() + status.substring(1)
          : 'Unknown';
  }
}

String _paymentStatusLabel(String orderStatus) {
  switch (orderStatus.toLowerCase()) {
    case 'delivered':
    case 'shipped':
      return 'Paid';
    case 'cancelled':
      return 'Refunded';
    case 'processing':
    case 'pending':
      return 'Pending';
    default:
      return 'Pending';
  }
}

pw.Widget _sectionHeader(String title) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 6),
    child: pw.Text(
      title,
      style: const pw.TextStyle(
        fontSize: 12,
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.grey900,
      ),
    ),
  );
}

pw.Widget _infoRow(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.only(bottom: 4),
    child: pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          flex: 2,
          child: pw.Text(
            label,
            style: const pw.TextStyle(
              fontSize: 10,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey900,
            ),
          ),
        ),
        pw.Expanded(
          flex: 3,
          child: pw.Text(
            value,
            style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey800),
          ),
        ),
      ],
    ),
  );
}

pw.Widget _infoGrid(List<Map<String, String>> entries) {
  return pw.Column(
    children: entries
        .map((entry) => _infoRow(entry['label']!, entry['value']!))
        .toList(),
  );
}

Map<String, String> _infoEntry(String label, String value) => {
  'label': label,
  'value': value,
};

String _formatCurrency(double amount) {
  return 'PHP ${amount.toStringAsFixed(2)}';
}

List<Map<String, dynamic>> _groupItemsBySeller(List<OrderItemModel> items) {
  final grouped = <String, List<OrderItemModel>>{};
  for (final item in items) {
    final key = _hasValue(item.artistId) ? item.artistId!.trim() : 'unknown';
    grouped.putIfAbsent(key, () => []).add(item);
  }
  return grouped.entries.map((entry) {
    final sellerId = entry.key == 'unknown' ? null : entry.key;
    final sellerName = sellerId != null
        ? 'Artist ${_safeShortId(sellerId)}'
        : 'Independent Artist';
    return {
      'sellerId': sellerId,
      'sellerName': sellerName,
      'shopName': null,
      'items': entry.value,
    };
  }).toList();
}

List<pw.Widget> _buildSellerSections(List<Map<String, dynamic>> groups) {
  return groups.expand<pw.Widget>((group) {
    final sellerId = group['sellerId'] as String?;
    final sellerName = group['sellerName'] as String;
    final shopName = group['shopName'] as String?;
    final children = <pw.Widget>[
      pw.Padding(
        padding: const pw.EdgeInsets.only(bottom: 4, top: 4),
        child: pw.Text(
          sellerName,
          style: const pw.TextStyle(
            fontSize: 10,
            fontWeight: pw.FontWeight.bold,
          ),
        ),
      ),
      if (sellerId != null) _infoRow('Seller ID', sellerId),
      if (_hasValue(shopName)) _infoRow('Shop / Brand', shopName!),
      pw.SizedBox(height: 8),
    ];
    return children;
  }).toList();
}

pw.Widget _orderDetailsTable(List<Map<String, dynamic>> groups) {
  final headers = ['Item', 'Seller / Brand', 'Qty', 'Unit Price', 'Total'];
  final data = <List<String>>[];
  for (final group in groups) {
    final sellerName = group['sellerName'] as String;
    for (final item in group['items'] as List<OrderItemModel>) {
      data.add([
        item.itemName,
        sellerName,
        item.quantity.toString(),
        _formatCurrency(item.unitPrice),
        _formatCurrency(item.unitPrice * item.quantity),
      ]);
    }
  }

  return pw.TableHelper.fromTextArray(
    headers: headers,
    data: data,
    headerStyle: const pw.TextStyle(
      fontSize: 10,
      fontWeight: pw.FontWeight.bold,
      color: PdfColors.white,
    ),
    headerDecoration: const pw.BoxDecoration(color: PdfColors.grey800),
    cellAlignment: pw.Alignment.centerLeft,
    cellStyle: const pw.TextStyle(fontSize: 10, color: PdfColors.grey900),
    headerAlignments: {
      0: pw.Alignment.centerLeft,
      1: pw.Alignment.centerLeft,
      2: pw.Alignment.centerRight,
      3: pw.Alignment.centerRight,
      4: pw.Alignment.centerRight,
    },
    cellAlignments: {
      0: pw.Alignment.centerLeft,
      1: pw.Alignment.centerLeft,
      2: pw.Alignment.centerRight,
      3: pw.Alignment.centerRight,
      4: pw.Alignment.centerRight,
    },
    columnWidths: {
      0: const pw.FlexColumnWidth(3),
      1: const pw.FlexColumnWidth(2),
      2: const pw.FlexColumnWidth(1),
      3: const pw.FlexColumnWidth(1.2),
      4: const pw.FlexColumnWidth(1.2),
    },
    cellPadding: const pw.EdgeInsets.symmetric(vertical: 6, horizontal: 6),
    rowDecoration: pw.BoxDecoration(
      border: pw.Border(bottom: pw.BorderSide(color: PdfColors.grey200)),
    ),
    tableWidth: pw.TableWidth.max,
  );
}

pw.Widget _paymentSummary(
  double subtotal,
  double platformFee,
  double shippingFee,
  double total,
) {
  return pw.Column(
    children: [
      _summaryRow('Subtotal', _formatCurrency(subtotal)),
      if (platformFee > 0)
        _summaryRow('Platform Fee', _formatCurrency(platformFee)),
      if (shippingFee > 0)
        _summaryRow('Shipping Fee', _formatCurrency(shippingFee)),
      pw.Divider(color: PdfColors.grey400),
      pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            'Total Amount',
            style: const pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
          pw.Text(
            _formatCurrency(total),
            style: const pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey900,
            ),
          ),
        ],
      ),
    ],
  );
}

pw.Widget _summaryRow(String label, String value) {
  return pw.Padding(
    padding: const pw.EdgeInsets.symmetric(vertical: 2),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
        ),
        pw.Text(
          value,
          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey900),
        ),
      ],
    ),
  );
}
