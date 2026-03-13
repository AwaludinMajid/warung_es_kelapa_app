import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:fl_chart/fl_chart.dart';

class AnalisisPage extends StatefulWidget {
  const AnalisisPage({super.key});

  @override
  State<AnalisisPage> createState() => _AnalisisPageState();
}

class _AnalisisPageState extends State<AnalisisPage> {
  String period = "30days";
  String groupBy = "day";

  DateTime? startDate;
  DateTime? endDate;

  int totalProdukTerjual = 0;
  int totalPenjualan = 0;
  int totalPengeluaran = 0;
  int totalPendapatanBersih = 0;

  List<Map<String, dynamic>> chartData = [];
  List<Map<String, dynamic>> topProduk = [];

  bool loading = true;

  final currency =
      NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('id_ID', null);
    loadAnalisis();
  }

  Future<void> loadAnalisis() async {
    if (!mounted) return;
    setState(() => loading = true);

    try {
      DateTime now = DateTime.now();
      DateTime startDateObj;

      /// Tentukan periode
      if (period == "week") {
        startDateObj = now.subtract(const Duration(days: 7));
        groupBy = "day";
      } else if (period == "month") {
        startDateObj = DateTime(now.year, now.month, 1);
        groupBy = "day";
      } else if (period == "year") {
        startDateObj = DateTime(now.year, 1, 1);
        groupBy = "month";
      } else if (period == "custom" && startDate != null && endDate != null) {
        startDateObj = startDate!;

        final diff = endDate!.difference(startDate!).inDays;

        if (diff <= 31) {
          groupBy = "day";
        } else if (diff <= 180) {
          groupBy = "week";
        } else {
          groupBy = "month";
        }
      } else {
        startDateObj = now.subtract(const Duration(days: 30));
        groupBy = "day";
      }

      DateTime endDateObj = period == "custom" && endDate != null
          ? endDate!.add(const Duration(days: 1))
          : now.add(const Duration(days: 1));

      /// Query Firestore
      final snapshot = await FirebaseFirestore.instance
          .collection('penjualan')
          .where('tanggal', isGreaterThanOrEqualTo: startDateObj)
          .where('tanggal', isLessThan: endDateObj)
          .get();

      Map<String, int> aggregatedData = {};
      Map<String, Map<String, dynamic>> productMap = {};

      int totalPendapatan = 0;
      int totalQty = 0;
      int totalBiaya = 0;

      // Fetch harga beli dari stok collection
      final stokSnapshot = await FirebaseFirestore.instance
          .collection('stok')
          .get();

      Map<String, int> hargaBeliMap = {};
      for (var stokDoc in stokSnapshot.docs) {
        final stokData = stokDoc.data();
        final namaBarang = (stokData['nama_barang'] ?? stokData['nama'] ?? '-').toString().toLowerCase().trim();
        final hargaBeli = (stokData['harga_beli'] as num?)?.toInt() ?? 0;
        hargaBeliMap[namaBarang] = hargaBeli;
        debugPrint("STOK: '$namaBarang' = Rp$hargaBeli");
      }

      for (var doc in snapshot.docs) {
        try {
          final data = doc.data();

          final Timestamp? ts = data['tanggal'];
          if (ts == null) continue;

          final DateTime tanggal = ts.toDate();

          final String key = _getGroupKey(tanggal);

          final int total = (data['total_harga'] as num?)?.toInt() ?? 0;

          aggregatedData[key] = (aggregatedData[key] ?? 0) + total;

          totalPendapatan += total;

          final items = (data['items'] as List?) ?? [];

          for (var item in items) {
            final map = Map<String, dynamic>.from(item);

            final String namaBarang = (map['nama'] ?? '-').toString().toLowerCase().trim();
            final int qty = (map['qty'] as num?)?.toInt() ?? 0;
            final int subtotal = (map['subtotal'] as num?)?.toInt() ?? 0;
            final int hargaBeli = hargaBeliMap[namaBarang] ?? 0;
            final int biayaItem = hargaBeli * qty;

            debugPrint("PENJUALAN: '$namaBarang' (qty=$qty, hargaBeli=$hargaBeli, biaya=$biayaItem)");

            totalQty += qty;
            totalBiaya += biayaItem;

            if (productMap.containsKey(namaBarang)) {
              productMap[namaBarang]!['total_terjual'] += qty;
              productMap[namaBarang]!['total_pendapatan'] += subtotal;
              productMap[namaBarang]!['total_biaya'] += biayaItem;
              productMap[namaBarang]!['total_profit'] = 
                  productMap[namaBarang]!['total_pendapatan'] - 
                  productMap[namaBarang]!['total_biaya'];
            } else {
              productMap[namaBarang] = {
                'nama_barang': namaBarang,
                'total_terjual': qty,
                'total_pendapatan': subtotal,
                'total_biaya': biayaItem,
                'total_profit': subtotal - biayaItem,
              };
            }
          }
        } catch (e) {
          debugPrint("ERROR PROCESS DOC: $e");
        }
      }

      /// Convert data chart
      List<Map<String, dynamic>> result = [];

      aggregatedData.forEach((key, total) {
        result.add({'key': key, 'total': total});
      });

      result.sort((a, b) => a['key'].compareTo(b['key']));

      /// Top produk
      List<Map<String, dynamic>> topProducts = productMap.values.toList();

      topProducts.sort(
          (a, b) => (b['total_terjual']).compareTo(a['total_terjual']));

      if (topProducts.length > 5) {
        topProducts = topProducts.sublist(0, 5);
      }

      if (!mounted) return;

      setState(() {
        chartData = result;
        topProduk = topProducts;
        totalPenjualan = totalPendapatan;
        totalProdukTerjual = totalQty;
        totalPengeluaran = totalBiaya;
        totalPendapatanBersih = totalPendapatan - totalBiaya;
        loading = false;
      });
    } catch (e) {
      debugPrint("LOAD ANALISIS ERROR: $e");
      if (!mounted) return;
      setState(() => loading = false);
    }
  }

  String _getGroupKey(DateTime date) {
    if (groupBy == "day") {
      return DateFormat('yyyy-MM-dd').format(date);
    } else if (groupBy == "week") {
      final startOfWeek = date.subtract(Duration(days: date.weekday - 1));
      final endOfWeek = startOfWeek.add(const Duration(days: 6));

      return "${DateFormat('dd/MM').format(startOfWeek)}-${DateFormat('dd/MM').format(endOfWeek)}";
    } else if (groupBy == "month") {
      return DateFormat('yyyy-MM').format(date);
    } else {
      return DateFormat('yyyy').format(date);
    }
  }

  double _getInterval() {
    int dataLength = chartData.length;

    if (dataLength <= 7) return 1;
    if (dataLength <= 15) return 2;
    if (dataLength <= 30) return 3;
    if (dataLength <= 60) return 7;

    return (dataLength / 10).ceil().toDouble();
  }

  double _getMaxY() {
    if (chartData.isEmpty) return 10;

    double max = 0;

    for (var d in chartData) {
      double val = (d['total'] as num).toDouble();
      if (val > max) max = val;
    }

    return max + (max * 0.2);
  }

  String _formatChartLabel(String label) {
    try {
      if (groupBy == "day") {
        final date = DateTime.parse(label);
        return DateFormat('dd/MM').format(date);
      }

      if (groupBy == "month") {
        final parts = label.split("-");
        final date = DateTime(int.parse(parts[0]), int.parse(parts[1]));
        return DateFormat('MMM yy', 'id_ID').format(date);
      }

      return label;
    } catch (_) {
      return label;
    }
  }

  Future<void> pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      locale: const Locale('id'),
    );

    if (picked != null) {
      setState(() {
        startDate = picked.start;
        endDate = picked.end;
        period = "custom";
      });

      loadAnalisis();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Analisis Penjualan')),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  children: [
                  DropdownButtonFormField(
                    initialValue: period,
                    items: const [
                      DropdownMenuItem(value: "week", child: Text("7 Hari")),
                      DropdownMenuItem(value: "month", child: Text("Bulan Ini")),
                      DropdownMenuItem(value: "year", child: Text("Tahun Ini")),
                      DropdownMenuItem(value: "30days", child: Text("30 Hari")),
                      DropdownMenuItem(value: "custom", child: Text("Custom")),
                    ],
                    onChanged: (val) {
                      setState(() => period = val.toString());

                      if (period == "custom") {
                        pickDateRange();
                      } else {
                        loadAnalisis();
                      }
                    },
                    decoration: const InputDecoration(
                      labelText: "Filter Periode",
                      border: OutlineInputBorder(),
                    ),
                  ),

                  const SizedBox(height: 16),

                  // Key metrics cards
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Row 1: Pendapatan Bersih & Produk Terjual
                      Row(
                        children: [
                          Expanded(
                            child: Card(
                              color: Colors.green.shade50,
                              child: ListTile(
                                title: const Text("Total Penjualan"),
                                subtitle: Text(
                                  currency.format(totalPenjualan),
                                  style: const TextStyle(
                                      fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Card(
                              color: Colors.green.shade50,
                              child: ListTile(
                                title: const Text("Pendapatan Bersih"),
                                subtitle: Text(
                                  currency.format(totalPendapatanBersih),
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.bold,
                                    color: totalPendapatanBersih >= 0
                                        ? Colors.green[700]
                                        : Colors.red[700],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      
                      // Row 2: Produk Terjual
                      Row(
                        children: [
                          Expanded(
                            child: Card(
                              color: Colors.purple.shade50,
                              child: ListTile(
                                title: const Text("Produk Terjual"),
                                subtitle: Text(
                                  "$totalProdukTerjual pcs",
                                  style: const TextStyle(
                                      fontSize: 18, fontWeight: FontWeight.bold),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          const Expanded(
                            child: SizedBox(),
                          ),
                        ],
                      ),
                    ],
                  ),

                  const SizedBox(height: 16),

                  SizedBox(
                    height: 380,
                    child: chartData.isEmpty
                        ? const Center(child: Text("Tidak ada data"))
                        : LineChart(
                            LineChartData(
                              minX: 0,
                              maxX: (chartData.length - 1).toDouble(),
                              minY: 0,
                              maxY: _getMaxY(),
                              gridData: const FlGridData(show: true),
                              borderData: FlBorderData(show: false),
                              titlesData: FlTitlesData(
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: _getInterval(),
                                    getTitlesWidget: (value, meta) {
                                      int index = value.toInt();

                                      if (index < 0 ||
                                          index >= chartData.length) {
                                        return const SizedBox();
                                      }

                                      final label = chartData[index]['key'];

                                      return Text(
                                        _formatChartLabel(label),
                                        style:
                                            const TextStyle(fontSize: 10),
                                      );
                                    },
                                  ),
                                ),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        NumberFormat.compact(locale: 'id')
                                            .format(value),
                                        style:
                                            const TextStyle(fontSize: 10),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              lineBarsData: [
                                LineChartBarData(
                                  isCurved: true,
                                  barWidth: 3,
                                  color: Colors.blue,
                                  spots: List.generate(
                                    chartData.length,
                                    (i) => FlSpot(
                                      i.toDouble(),
                                      (chartData[i]['total'] as num)
                                          .toDouble(),
                                    ),
                                  ),
                                  dotData: const FlDotData(show: true),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    color: Colors.blue.withOpacity(0.1),
                                  ),
                                )
                              ],
                            ),
                          ),
                  ),

                  const SizedBox(height: 16),

                  topProduk.isEmpty
                        ? const Center(child: Text("Belum ada penjualan"))
                        : Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "Top Produk",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 12),
                              ListView.separated(
                                shrinkWrap: true,
                                physics: const NeverScrollableScrollPhysics(),
                                itemCount: topProduk.length,
                                separatorBuilder: (context, i) => const SizedBox(height: 8),
                                itemBuilder: (context, i) {
                                    final p = topProduk[i];
                                    final profit = (p['total_profit'] ?? 0) as int;
                                    final profitColor = profit >= 0 ? Colors.green : Colors.red;

                                    return Card(
                                      elevation: 2,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.all(16),
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(12),
                                          border: Border(
                                            left: BorderSide(
                                              color: profitColor,
                                              width: 5,
                                            ),
                                          ),
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            // Header dengan rank dan nama barang
                                            Row(
                                              children: [
                                                Container(
                                                  width: 40,
                                                  height: 40,
                                                  decoration: BoxDecoration(
                                                    color: Colors.blue.shade100,
                                                    borderRadius: BorderRadius.circular(8),
                                                  ),
                                                  child: Center(
                                                    child: Text(
                                                      "${i + 1}",
                                                      style: const TextStyle(
                                                        fontSize: 18,
                                                        fontWeight: FontWeight.bold,
                                                      ),
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text(
                                                        p['nama_barang'] ?? '-',
                                                        style: const TextStyle(
                                                          fontSize: 18,
                                                          fontWeight: FontWeight.bold,
                                                        ),
                                                        maxLines: 2,
                                                        overflow: TextOverflow.ellipsis,
                                                      ),
                                                      const SizedBox(height: 4),
                                                      Text(
                                                        "Terjual: ${p['total_terjual']} pcs",
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          color: Colors.grey[600],
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ),
                                                Icon(
                                                  profit >= 0
                                                      ? Icons.trending_up
                                                      : Icons.trending_down,
                                                  color: profitColor,
                                                  size: 28,
                                                ),
                                              ],
                                            ),
                                            const SizedBox(height: 12),
                                            
                                            // Financial details
                                            Container(
                                              decoration: BoxDecoration(
                                                color: Colors.grey[50],
                                                borderRadius: BorderRadius.circular(8),
                                              ),
                                              padding: const EdgeInsets.all(12),
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Text(
                                                        "Penjualan",
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors.grey[600],
                                                        ),
                                                      ),
                                                      Text(
                                                        currency.format(p['total_pendapatan']),
                                                        style: const TextStyle(
                                                          fontSize: 15,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  const SizedBox(height: 6),
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Text(
                                                        "Biaya",
                                                        style: TextStyle(
                                                          fontSize: 13,
                                                          color: Colors.grey[600],
                                                        ),
                                                      ),
                                                      Text(
                                                        currency.format(p['total_biaya']),
                                                        style: const TextStyle(
                                                          fontSize: 15,
                                                          fontWeight: FontWeight.w600,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                  Divider(
                                                    color: Colors.grey[300],
                                                    height: 12,
                                                  ),
                                                  Row(
                                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                                    children: [
                                                      Text(
                                                        "Profit",
                                                        style: TextStyle(
                                                          fontSize: 14,
                                                          fontWeight: FontWeight.bold,
                                                          color: Colors.grey[700],
                                                        ),
                                                      ),
                                                      Text(
                                                        currency.format(profit),
                                                        style: TextStyle(
                                                          fontSize: 17,
                                                          fontWeight: FontWeight.bold,
                                                          color: profitColor,
                                                        ),
                                                      ),
                                                    ],
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    );
                                  },
                                ),
                            ],
                          ),
                  const SizedBox(height: 32),
                ],
                ),
              ),
            ),
    );
  }
}