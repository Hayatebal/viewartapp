import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    return Scaffold(
      appBar: AppBar(
        leading: const DrawerLeading(),
        title: const Text('Admin Dashboard'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.picture_as_pdf_outlined,
              color: Colors.white,
            ),
            tooltip: 'Export Report',
            onPressed: () => _exportPDF(context),
          ),
        ],
      ),
      drawer: const AdminDrawer(currentRoute: '/admin/dashboard'),
      body: StreamBuilder<Map<String, dynamic>>(
        stream: FirestoreService.instance.streamAdminStats(),
        builder: (ctx, snap) {
          final d = snap.data ?? {};
          final loading =
              snap.connectionState == ConnectionState.waiting && d.isEmpty;
          return RefreshIndicator(
            onRefresh: () async {},
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _WelcomeBanner(name: user?.fullName ?? 'Admin'),
                  const SizedBox(height: 24),

                  // ── Export button ──────────────────────────────────────
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () => _exportPDF(context),
                      icon: const Icon(Icons.picture_as_pdf_outlined),
                      label: const Text('Export PDF Report'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(color: AppColors.purple),
                        foregroundColor: AppColors.purple,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // ── Stats grid ─────────────────────────────────────────
                  _sectionTitle(context, 'Overview'),
                  const SizedBox(height: 12),
                  loading
                      ? const Center(child: CircularProgressIndicator())
                      : GridView.count(
                          crossAxisCount: 2,
                          shrinkWrap: true,
                          physics: const NeverScrollableScrollPhysics(),
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                          childAspectRatio: 1.6,
                          children: [
                            _StatCard(
                              'Total Users',
                              '${d['totalUsers'] ?? 0}',
                              Icons.people_outline,
                              AppColors.purple,
                              route: '/admin/users',
                            ),
                            _StatCard(
                              'Total Artists',
                              '${d['totalArtists'] ?? 0}',
                              Icons.brush_outlined,
                              AppColors.khakiDark,
                              route: '/admin/users',
                            ),
                            _StatCard(
                              'Enthusiasts',
                              '${d['totalEnthusiasts'] ?? 0}',
                              Icons.art_track_outlined,
                              AppColors.info,
                              route: '/admin/users',
                            ),
                            _StatCard(
                              'Total Artworks',
                              '${d['totalArtworks'] ?? 0}',
                              Icons.palette_outlined,
                              AppColors.purpleLight,
                              route: '/admin/artworks',
                            ),
                            _StatCard(
                              'Art Materials',
                              '${d['totalMaterials'] ?? 0}',
                              Icons.category_outlined,
                              AppColors.warning,
                              route: '/admin/materials',
                            ),
                            _StatCard(
                              'Total Orders',
                              '${d['totalOrders'] ?? 0}',
                              Icons.shopping_bag_outlined,
                              AppColors.khakiDark,
                              route: '/admin/orders',
                            ),
                            _StatCard(
                              'Completed',
                              '${d['completedOrders'] ?? 0}',
                              Icons.check_circle_outline,
                              AppColors.success,
                              route: '/admin/orders',
                            ),
                            _StatCard(
                              'Pending',
                              '${d['pendingOrders'] ?? 0}',
                              Icons.pending_outlined,
                              AppColors.warning,
                              route: '/admin/orders',
                            ),
                            _StatCard(
                              'App Revenue',
                              'PHP ${((d['appRevenue'] ?? d['totalSales'] ?? 0.0) as double).toStringAsFixed(0)}',
                              Icons.payments_outlined,
                              AppColors.success,
                              route: '/admin/transactions',
                            ),
                          ],
                        ),

                  const SizedBox(height: 24),

                  // ── Quick nav tiles ────────────────────────────────────
                  _sectionTitle(context, 'Quick Access'),
                  const SizedBox(height: 12),
                  _QuickNavGrid(),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _sectionTitle(BuildContext context, String t) => Text(
    t,
    style: Theme.of(
      context,
    ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
  );

  Future<void> _exportPDF(BuildContext context) async {
    try {
      final data = await FirestoreService.instance.getAdminReportData();
      final pdf = pw.Document();
      final now = DateTime.now();

      pdf.addPage(
        pw.MultiPage(
          pageFormat: PdfPageFormat.a4,
          margin: const pw.EdgeInsets.all(32),
          header: (ctx) => pw.Column(
            children: [
              pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Text(
                    'ViewArt Admin Report',
                    style: pw.TextStyle(
                      fontSize: 20,
                      fontWeight: pw.FontWeight.bold,
                    ),
                  ),
                  pw.Text(
                    DateFormat('MMMM d, yyyy').format(now),
                    style: pw.TextStyle(fontSize: 12, color: PdfColors.grey600),
                  ),
                ],
              ),
              pw.Divider(color: PdfColors.grey400),
              pw.SizedBox(height: 8),
            ],
          ),
          build: (ctx) => [
            pw.Text(
              'Dashboard Summary',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
            pw.SizedBox(height: 12),
            pw.TableHelper.fromTextArray(
              headers: ['Metric', 'Value'],
              data: [
                ['Total Users', '${data['totalUsers'] ?? 0}'],
                ['Total Artists', '${data['totalArtists'] ?? 0}'],
                ['Art Enthusiasts', '${data['totalEnthusiasts'] ?? 0}'],
                ['Total Artworks', '${data['totalArtworks'] ?? 0}'],
                ['Art Materials', '${data['totalMaterials'] ?? 0}'],
                ['Total Orders', '${data['totalOrders'] ?? 0}'],
                ['Completed Orders', '${data['completedOrders'] ?? 0}'],
                ['Pending Orders', '${data['pendingOrders'] ?? 0}'],
                [
                  'App Revenue',
                  'PHP ${((data['appRevenue'] ?? data['totalSales'] ?? 0.0) as double).toStringAsFixed(2)}',
                ],
              ],
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                color: PdfColors.white,
              ),
              headerDecoration: const pw.BoxDecoration(
                color: PdfColors.indigo800,
              ),
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.centerRight,
              },
              cellStyle: const pw.TextStyle(fontSize: 12),
              rowDecoration: const pw.BoxDecoration(color: PdfColors.white),
              oddRowDecoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
              ),
            ),
            pw.SizedBox(height: 20),
            pw.Text(
              'Generated by ViewArt Admin Panel · ${DateFormat('MMM d, yyyy h:mm a').format(now)}',
              style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey600),
            ),
          ],
        ),
      );

      await Printing.layoutPdf(onLayout: (_) => pdf.save());
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Export failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _WelcomeBanner extends StatelessWidget {
  final String name;
  const _WelcomeBanner({required this.name});

  @override
  Widget build(BuildContext context) => Container(
    width: double.infinity,
    padding: const EdgeInsets.all(20),
    decoration: BoxDecoration(
      gradient: const LinearGradient(
        colors: [AppColors.purpleDark, AppColors.purple],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderRadius: BorderRadius.circular(16),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Welcome back,',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.8),
                  fontSize: 14,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                name,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Administrator · ViewArt',
                style: TextStyle(
                  color: AppColors.khakiLight.withValues(alpha: 0.8),
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
        ClipOval(
          child: Image.asset(
            'assets/logo.png',
            width: 40,
            height: 40,
            fit: BoxFit.cover,
          ),
        ),
      ],
    ),
  );
}

class _StatCard extends StatelessWidget {
  final String label, value;
  final IconData icon;
  final Color color;
  final String route;
  const _StatCard(
    this.label,
    this.value,
    this.icon,
    this.color, {
    required this.route,
  });

  @override
  Widget build(BuildContext context) => Card(
    elevation: 2,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    child: InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 22),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    value,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                      color: color,
                    ),
                  ),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 11,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _QuickNavGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final items = [
      ('Users', Icons.people_outline, '/admin/users', AppColors.purple),
      (
        'Artworks',
        Icons.palette_outlined,
        '/admin/artworks',
        AppColors.khakiDark,
      ),
      (
        'Materials',
        Icons.category_outlined,
        '/admin/materials',
        AppColors.info,
      ),
      (
        'Orders',
        Icons.shopping_bag_outlined,
        '/admin/orders',
        AppColors.warning,
      ),
      (
        'Transactions',
        Icons.receipt_long_outlined,
        '/admin/transactions',
        AppColors.success,
      ),
      (
        'Reports',
        Icons.bar_chart_outlined,
        '/admin/reports',
        AppColors.purpleLight,
      ),
    ];
    return GridView.count(
      crossAxisCount: 3,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      childAspectRatio: 1.1,
      children: items
          .map(
            (item) => GestureDetector(
              onTap: () => Navigator.pushNamed(context, item.$3),
              child: Container(
                decoration: BoxDecoration(
                  color: item.$4.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: item.$4.withValues(alpha: 0.2)),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(item.$2, color: item.$4, size: 28),
                    const SizedBox(height: 6),
                    Text(
                      item.$1,
                      style: TextStyle(
                        fontSize: 11,
                        color: item.$4,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
