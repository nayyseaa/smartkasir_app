import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../helpers/database_helper.dart';
import '../helpers/thermal_receipt_helper.dart';
import '../models/transaksi.dart';

class RiwayatTransaksiPage extends StatefulWidget {
  const RiwayatTransaksiPage({super.key});

  @override
  State<RiwayatTransaksiPage> createState() =>
      _RiwayatTransaksiPageState();
}

class _RiwayatTransaksiPageState
    extends State<RiwayatTransaksiPage> {
  final NumberFormat _currency = NumberFormat.currency(
    locale: 'id_ID',
    symbol: 'Rp ',
    decimalDigits: 0,
  );

  final TextEditingController _searchController =
      TextEditingController();

  String _keywordPencarian = '';

  late Future<List<Transaksi>> _transaksiFuture;
  late Future<dynamic> _omzetFuture;
  late Future<dynamic> _topProdukFuture;

  @override
  void initState() {
    super.initState();

    _transaksiFuture =
        DatabaseHelper.instance.getAllTransaksi();

    _omzetFuture =
        DatabaseHelper.instance.getRingkasanOmzetHariIni();

    _topProdukFuture =
        DatabaseHelper.instance.getTopProdukTerlaris(limit: 5);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  // Memuat ulang seluruh data riwayat transaksi
  Future<void> _muatDataRiwayat() async {
    setState(() {
      _transaksiFuture =
          DatabaseHelper.instance.getAllTransaksi();

      _omzetFuture =
          DatabaseHelper.instance.getRingkasanOmzetHariIni();

      _topProdukFuture =
          DatabaseHelper.instance.getTopProdukTerlaris(limit: 5);
    });

    await _transaksiFuture;
  }

  // Format tanggal transaksi
  String _formatTanggal(String isoString) {
    try {
      final tanggal = DateTime.parse(isoString);

      return DateFormat('dd MMM yyyy, HH:mm')
          .format(tanggal);
    } catch (_) {
      return isoString;
    }
  }

  // Filter transaksi berdasarkan nomor faktur, kasir, dan pelanggan
  List<Transaksi> _filterTransaksi(List<Transaksi> daftar) {
    if (_keywordPencarian.trim().isEmpty) {
      return daftar;
    }

    final keyword = _keywordPencarian.toLowerCase().trim();

    return daftar.where((trx) {
      return trx.nomorFaktur.toLowerCase().contains(keyword) ||
          (trx.namaKaryawan ?? '').toLowerCase().contains(keyword) ||
          (trx.namaPelanggan ?? '').toLowerCase().contains(keyword) ||
          trx.metodePembayaran.toLowerCase().contains(keyword);
    }).toList();
  }

  // Menampilkan detail transaksi
  Future<void> _tampilkanDetailTransaksi(Transaksi trx) async {
    try {
      final details = await DatabaseHelper.instance
          .getDetailTransaksi(trx.id!);

      if (!mounted) return;

      showDialog(
        context: context,
        builder: (ctx) {
          return AlertDialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            title: Row(
              children: [
                const Icon(
                  Icons.receipt_long,
                  color: Color(0xFF1E3A8A),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trx.nomorFaktur,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Waktu: ${_formatTanggal(trx.tanggalTransaksi)}',
                    style: const TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Kasir: ${trx.namaKaryawan ?? "Kasir"}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Pelanggan: ${trx.namaPelanggan ?? "Pelanggan Umum"}',
                    style: const TextStyle(fontSize: 12),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Metode: ${trx.metodePembayaran}',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(height: 24),
                  const Text(
                    'Rincian Belanja:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (details.isEmpty)
                    const Text(
                      'Tidak ada rincian produk.',
                      style: TextStyle(color: Colors.grey),
                    ),
                  ...details.map(
                    (item) => Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  item.namaProduk,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                Text(
                                  '${_currency.format(item.hargaSatuan)} x ${item.jumlahQty}',
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            _currency.format(item.subtotal),
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const Divider(height: 24),
                  _barisDetail(
                    'Total Tagihan',
                    _currency.format(trx.totalBelanja),
                    tebal: true,
                    warna: const Color(0xFF1E3A8A),
                  ),
                  _barisDetail(
                    'Nominal Bayar',
                    _currency.format(trx.nominalBayar),
                  ),
                  _barisDetail(
                    'Kembalian',
                    _currency.format(trx.nominalKembali),
                    warna: Colors.green.shade700,
                  ),
                  _barisDetail(
                    'Status',
                    trx.statusTransaksi,
                    tebal: true,
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Tutup'),
              ),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1E3A8A),
                  foregroundColor: Colors.white,
                ),
                icon: const Icon(
                  Icons.print_outlined,
                  size: 16,
                ),
                label: const Text('Struk Thermal 58mm'),
                onPressed: () {
                  Navigator.pop(ctx);

                  ThermalReceiptHelper.showThermalPreviewDialog(
                    context,
                    transaksi: trx,
                    details: details,
                  );
                },
              ),
            ],
          );
        },
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal mengambil detail transaksi: $e'),
          backgroundColor: Colors.red.shade700,
        ),
      );
    }
  }

  // Baris informasi pada dialog detail
  Widget _barisDetail(
    String label,
    String nilai, {
    bool tebal = false,
    Color? warna,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            '$label:',
            style: TextStyle(
              fontSize: 12,
              fontWeight:
                  tebal ? FontWeight.bold : FontWeight.normal,
            ),
          ),
          Flexible(
            child: Text(
              nilai,
              textAlign: TextAlign.end,
              style: TextStyle(
                fontSize: 12,
                fontWeight:
                    tebal ? FontWeight.bold : FontWeight.normal,
                color: warna,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // Banner ringkasan omzet
  Widget _buildRingkasanOmzet() {
    return FutureBuilder<dynamic>(
      future: _omzetFuture,
      builder: (context, snapshot) {
        final omzet =
            snapshot.data?['total_omzet'] ?? 0.0;

        final totalTrx =
            snapshot.data?['total_transaksi'] ?? 0;

        final totalItem =
            snapshot.data?['total_item_terjual'] ?? 0;

        return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [
                Color(0xFF1E3A8A),
                Color(0xFF2563EB),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: [
              BoxShadow(
                color: Colors.blue.withValues(alpha: 0.15),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment:
                    MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Omzet Penjualan Hari Ini',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      DateFormat('dd MMM yyyy')
                          .format(DateTime.now()),
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (snapshot.connectionState ==
                  ConnectionState.waiting)
                const LinearProgressIndicator(
                  color: Colors.white,
                  backgroundColor: Colors.white24,
                )
              else
                Text(
                  _currency.format(omzet),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              const Divider(
                color: Colors.white24,
                height: 24,
              ),
              Row(
                children: [
                  Expanded(
                    child: _itemRingkasan(
                      'Total Transaksi',
                      '$totalTrx Faktur',
                    ),
                  ),
                  Expanded(
                    child: _itemRingkasan(
                      'Produk Terjual',
                      '$totalItem Pcs',
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _itemRingkasan(String judul, String nilai) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          judul,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          nilai,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 15,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }

  // Analitik lima produk terlaris
  Widget _buildTopProduk() {
    return FutureBuilder<dynamic>(
      future: _topProdukFuture,
      builder: (context, snapshot) {
        final topList = snapshot.data ?? [];

        if (snapshot.connectionState ==
                ConnectionState.waiting &&
            topList.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(20),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError || topList.isEmpty) {
          return Card(
            elevation: 0,
            color: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: const Padding(
              padding: EdgeInsets.all(14),
              child: Text(
                'Belum ada data analitik produk terjual.',
                style: TextStyle(
                  fontSize: 12,
                  color: Colors.grey,
                ),
              ),
            ),
          );
        }

        return Card(
          elevation: 1,
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: List.generate(topList.length, (index) {
                final row = topList[index];

                final nama =
                    row['nama_produk']?.toString() ?? 'Produk';

                final totalQty =
                    (row['total_qty'] as num?)?.toInt() ?? 0;

                final totalOmzet =
                    (row['total_omzet'] as num?)?.toDouble() ??
                        0.0;

                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 7),
                  child: Row(
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: index == 0
                            ? const Color(0xFFFBBF24)
                            : const Color(0xFF1E3A8A)
                                .withValues(alpha: 0.1),
                        child: Text(
                          '#${index + 1}',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: index == 0
                                ? const Color(0xFF0F172A)
                                : const Color(0xFF1E3A8A),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment:
                              CrossAxisAlignment.start,
                          children: [
                            Text(
                              nama,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'Terjual: $totalQty Pcs',
                              style: const TextStyle(
                                fontSize: 11,
                                color: Colors.grey,
                              ),
                            ),
                          ],
                        ),
                      ),
                      Text(
                        _currency.format(totalOmzet),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF1E3A8A),
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ),
          ),
        );
      },
    );
  }

  // Kartu satu transaksi
  Widget _buildKartuTransaksi(Transaksi trx) {
    final isTunai = trx.metodePembayaran == 'TUNAI';

    return Card(
      elevation: 1,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        onTap: () => _tampilkanDetailTransaksi(trx),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        leading: CircleAvatar(
          backgroundColor: const Color(0xFF1E3A8A)
              .withValues(alpha: 0.1),
          child: const Icon(
            Icons.point_of_sale,
            color: Color(0xFF1E3A8A),
          ),
        ),
        title: Text(
          trx.nomorFaktur,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 5),
            Text(
              '${_formatTanggal(trx.tanggalTransaksi)} • ${trx.totalItem} Item',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
            ),
            Text(
              'Kasir: ${trx.namaKaryawan ?? "Kasir"} | Pelanggan: ${trx.namaPelanggan ?? "Umum"}',
              style: const TextStyle(
                fontSize: 11,
                color: Colors.black54,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 5),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 7,
                vertical: 3,
              ),
              decoration: BoxDecoration(
                color: isTunai
                    ? Colors.green.shade50
                    : Colors.blue.shade50,
                borderRadius: BorderRadius.circular(5),
              ),
              child: Text(
                trx.metodePembayaran,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: isTunai
                      ? Colors.green.shade800
                      : Colors.blue.shade800,
                ),
              ),
            ),
          ],
        ),
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              _currency.format(trx.totalBelanja),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Color(0xFF1E3A8A),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Lihat Detail >',
              style: TextStyle(
                fontSize: 10,
                color: Colors.blue,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Bagian daftar transaksi
  Widget _buildDaftarTransaksi() {
    return FutureBuilder<List<Transaksi>>(
      future: _transaksiFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState ==
            ConnectionState.waiting) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {
          return Center(
            child: Text(
              'Terjadi kesalahan: ${snapshot.error}',
              textAlign: TextAlign.center,
            ),
          );
        }

        final semuaTransaksi = snapshot.data ?? [];
        final daftar = _filterTransaksi(semuaTransaksi);

        if (semuaTransaksi.isEmpty) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    size: 60,
                    color: Colors.grey.shade400,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Belum ada transaksi tercatat',
                    style: TextStyle(
                      color: Colors.grey.shade600,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        if (daftar.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(24),
            child: Center(
              child: Text(
                'Transaksi yang kamu cari tidak ditemukan.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: daftar.length,
          separatorBuilder: (context, index) =>
              const SizedBox(height: 10),
          itemBuilder: (context, index) {
            return _buildKartuTransaksi(daftar[index]);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        title: const Text(
          'Riwayat Penjualan',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF1E3A8A),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: const Icon(Icons.table_view),
            tooltip: 'Ekspor Rekap CSV',
            onPressed: () async {
              final pageContext = context;
              final messenger = ScaffoldMessenger.of(context);

              try {
                final listTrx = await _transaksiFuture;

                if (!pageContext.mounted) return;

                if (listTrx.isEmpty) {
                  messenger.showSnackBar(
                    const SnackBar(
                      content: Text('Belum ada transaksi untuk diekspor.'),
                    ),
                  );
                  return;
                }

                ThermalReceiptHelper.showCsvExportDialog(
                  pageContext,
                  listTransaksi: listTrx,
                );
              } catch (e) {
                if (!pageContext.mounted) return;

                messenger.showSnackBar(
                  SnackBar(
                    content: Text('Gagal mengekspor data: $e'),
                    backgroundColor: Colors.red.shade700,
                  ),
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'Segarkan Laporan',
            onPressed: _muatDataRiwayat,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _muatDataRiwayat,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildRingkasanOmzet(),
              const SizedBox(height: 22),
              const Row(
                children: [
                  Icon(
                    Icons.trending_up,
                    color: Color(0xFF1E3A8A),
                    size: 21,
                  ),
                  SizedBox(width: 7),
                  Text(
                    'Analitik Top Produk Terlaris',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF1E3A8A),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              _buildTopProduk(),
              const SizedBox(height: 22),
              const Text(
                'Daftar Faktur Transaksi',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF1E3A8A),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _searchController,
                onChanged: (value) {
                  setState(() {
                    _keywordPencarian = value;
                  });
                },
                decoration: InputDecoration(
                  hintText: 'Cari faktur, kasir, atau pelanggan...',
                  prefixIcon: const Icon(Icons.search),
                  suffixIcon: _keywordPencarian.isNotEmpty
                      ? IconButton(
                          icon: const Icon(Icons.close),
                          onPressed: () {
                            _searchController.clear();

                            setState(() {
                              _keywordPencarian = '';
                            });
                          },
                        )
                      : null,
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              const SizedBox(height: 14),
              _buildDaftarTransaksi(),
            ],
          ),
        ),
      ),
    );
  }
}