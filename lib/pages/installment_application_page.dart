import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class InstallmentApplicationPage extends StatefulWidget {
  const InstallmentApplicationPage({super.key});

  @override
  State<InstallmentApplicationPage> createState() =>
      _InstallmentApplicationPageState();
}

class _InstallmentApplicationPageState
    extends State<InstallmentApplicationPage> {
  // [INPUT] 1. GlobalKey, TextEditingController, dan FocusNode
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nikController;
  late final TextEditingController _waController;
  late final TextEditingController _priceController;
  late final TextEditingController _dpController;

  late final FocusNode _nikFocus;
  late final FocusNode _waFocus;
  late final FocusNode _priceFocus;
  late final FocusNode _dpFocus;

  // [STATE LOKAL] Variabel kalkulasi & pilihan tenor
  final List<int> _tenorOptions = [3, 6, 12];
  int _selectedTenor = 6; // Default 6 bulan
  final double _monthlyInterestRate = 0.015; // Bunga flat 1.5% per bulan

  double _itemPrice = 0;
  double _downPayment = 0;

  @override
  void initState() {
    super.initState();
    _nikController = TextEditingController();
    _waController = TextEditingController();
    _priceController = TextEditingController();
    _dpController = TextEditingController();

    _nikFocus = FocusNode();
    _waFocus = FocusNode();
    _priceFocus = FocusNode();
    _dpFocus = FocusNode();
  }

  @override
  void dispose() {
    // [OUTPUT MEMORI] Pembersihan 100% resource untuk mencegah memory leak
    _nikController.dispose();
    _waController.dispose();
    _priceController.dispose();
    _dpController.dispose();

    _nikFocus.dispose();
    _waFocus.dispose();
    _priceFocus.dispose();
    _dpFocus.dispose();
    super.dispose();
  }

  // Helper: Format angka ke Rupiah sederhana (contoh: Rp 1.500.000)
  String _formatRupiah(double amount) {
    if (amount <= 0) return 'Rp 0';
    final intVal = amount.round();
    final str = intVal.toString().replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
          (Match m) => '${m[1]}.',
    );
    return 'Rp $str';
  }

  // [PROSES] Kalkulasi & Cross-Field Trigger saat Harga Barang berubah
  void _onPriceChanged(String value) {
    final parsed = double.tryParse(value) ?? 0;
    setState(() {
      _itemPrice = parsed;
    });
    // Memicu ulang validasi form (khususnya validasi DP terhadap Harga baru)
    if (_dpController.text.isNotEmpty) {
      _formKey.currentState?.validate();
    }
  }

  // [PROSES] Kalkulasi saat Uang Muka (DP) berubah
  void _onDpChanged(String value) {
    final parsed = double.tryParse(value) ?? 0;
    setState(() {
      _downPayment = parsed;
    });
  }

  // [PROSES & OUTPUT] Validasi Akhir & Dialog Ringkasan Pengajuan
  void _submitApplication() {
    FocusScope.of(context).unfocus(); // Tutup keyboard saat submit

    if (_formKey.currentState?.validate() ?? false) {
      final double principal = (_itemPrice - _downPayment).clamp(
        0,
        double.infinity,
      );
      final double totalInterest =
          principal * _monthlyInterestRate * _selectedTenor;
      final double monthlyInstallment =
          (principal + totalInterest) / _selectedTenor;

      showDialog(
        context: context,
        builder: (ctx) => AlertDialog(
          title: const Text('Pengajuan Cicilan Terkirim'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('NIK: ${_nikController.text.trim()}'),
              Text('WhatsApp: ${_waController.text.trim()}'),
              const Divider(),
              Text('Harga Barang: ${_formatRupiah(_itemPrice)}'),
              Text('Uang Muka (DP): ${_formatRupiah(_downPayment)}'),
              Text('Pokok Pinjaman: ${_formatRupiah(principal)}'),
              Text('Tenor: $_selectedTenor Bulan (Flat 1.5%/bln)'),
              const SizedBox(height: 8),
              Text(
                'Cicilan/Bulan: ${_formatRupiah(monthlyInstallment)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF5D4037),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Selesai'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    // Kalkulasi Real-Time untuk Panel Ringkasan (Aman jika input kosong)
    final double principal = (_itemPrice > _downPayment)
        ? (_itemPrice - _downPayment)
        : 0;
    final double totalInterest =
        principal * _monthlyInterestRate * _selectedTenor;
    final double monthlyInstallment = principal > 0
        ? (principal + totalInterest) / _selectedTenor
        : 0;

    return GestureDetector(
      // [SMART KEYBOARD UX] Tap area luar form menutup keyboard secara halus
      onTap: () => FocusScope.of(context).unfocus(),
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Pengajuan Cicilan Elektronik'),
          backgroundColor: const Color(0xFF5D4037),
          foregroundColor: Colors.white,
        ),
        resizeToAvoidBottomInset: true,
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // 1. FIELD NIK (16 Digit Angka)
                  TextFormField(
                    controller: _nikController,
                    focusNode: _nikFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(16),
                    ],
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_waFocus),
                    decoration: const InputDecoration(
                      labelText: 'Nomor Induk Kependudukan (NIK)',
                      hintText: 'Masukkan 16 digit NIK',
                      prefixIcon: Icon(Icons.badge_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      final text = val?.trim() ?? '';
                      if (text.isEmpty) return 'NIK wajib diisi';
                      if (!RegExp(r'^[0-9]{16}$').hasMatch(text)) {
                        return 'NIK harus tepat 16 digit angka (saat ini: ${text.length} digit)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // 2. FIELD NOMOR WHATSAPP AKTIF (Format Indonesia)
                  TextFormField(
                    controller: _waController,
                    focusNode: _waFocus,
                    keyboardType: TextInputType.phone,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_priceFocus),
                    decoration: const InputDecoration(
                      labelText: 'Nomor WhatsApp Aktif',
                      hintText: 'Contoh: 081234567890 atau +6281234567890',
                      prefixIcon: Icon(Icons.phone_android_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      final text = val?.trim() ?? '';
                      if (text.isEmpty) return 'Nomor WhatsApp wajib diisi';
                      // Regex sesuai spesifikasi modul: awalan +628 atau 08 diikuti 8-11 digit
                      final waRegex = RegExp(r'^(\+62|0)8[1-9][0-9]{7,10}$');
                      if (!waRegex.hasMatch(text)) {
                        return 'Format nomor tidak valid (gunakan awalan 08 atau +628, 10-13 digit)';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // 3. FIELD HARGA BARANG (Minimal Rp 1.000.000)
                  TextFormField(
                    controller: _priceController,
                    focusNode: _priceFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 140),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: _onPriceChanged,
                    onFieldSubmitted: (_) =>
                        FocusScope.of(context).requestFocus(_dpFocus),
                    decoration: const InputDecoration(
                      labelText: 'Harga Barang Elektronik (Rp)',
                      hintText: 'Minimal 1000000',
                      prefixIcon: Icon(Icons.devices_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Harga barang wajib diisi';
                      }
                      final price = double.tryParse(val) ?? 0;
                      if (price < 1000000) {
                        return 'Harga barang minimal Rp 1.000.000';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // 4. FIELD UANG MUKA / DP (Cross-Field Validation: Min 20% & < Harga)
                  TextFormField(
                    controller: _dpController,
                    focusNode: _dpFocus,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    autovalidateMode: AutovalidateMode.onUserInteraction,
                    scrollPadding: const EdgeInsets.only(bottom: 160),
                    inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                    onChanged: _onDpChanged,
                    onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
                    decoration: const InputDecoration(
                      labelText: 'Uang Muka / DP (Rp)',
                      hintText: 'Minimal 20% dari harga barang',
                      prefixIcon: Icon(Icons.payments_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (val) {
                      if (val == null || val.trim().isEmpty) {
                        return 'Uang muka (DP) wajib diisi';
                      }
                      final dp = double.tryParse(val) ?? 0;
                      final currentPrice =
                          double.tryParse(_priceController.text) ?? 0;

                      if (currentPrice <= 0) {
                        return 'Isi Harga Barang terlebih dahulu';
                      }
                      final minDp = currentPrice * 0.20;
                      if (dp < minDp) {
                        return 'DP minimal 20% dari harga (${_formatRupiah(minDp)})';
                      }
                      if (dp >= currentPrice) {
                        return 'DP tidak boleh sama dengan atau melebihi Harga Barang';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  // 5. PILIHAN TENOR CICILAN (3, 6, 12 Bulan)
                  const Text(
                    'Pilih Tenor Cicilan (Bunga Flat 1.5% / bulan):',
                    style: TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: _tenorOptions.map((tenor) {
                      final isSelected = _selectedTenor == tenor;
                      return Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: ChoiceChip(
                            label: Center(child: Text('$tenor Bulan')),
                            selected: isSelected,
                            selectedColor: const Color(0xFFD7CCC8),
                            onSelected: (selected) {
                              if (selected) {
                                setState(() => _selectedTenor = tenor);
                              }
                            },
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 20),

                  // 6. PANEL RINGKASAN KALKULASI DINAMIS REAL-TIME
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFEBE9),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: const Color(0xFFBCAAA4)),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Simulasi Rincian Cicilan',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Color(0xFF3E2723),
                          ),
                        ),
                        const Divider(height: 16),
                        _buildSummaryRow(
                          'Pokok Pinjaman (Harga - DP)',
                          _formatRupiah(principal),
                        ),
                        const SizedBox(height: 6),
                        _buildSummaryRow(
                          'Total Bunga ($_selectedTenor bln × 1.5%)',
                          _formatRupiah(totalInterest),
                        ),
                        const Divider(height: 16),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Cicilan per Bulan:',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                            Text(
                              _formatRupiah(monthlyInstallment),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 18,
                                color: Color(0xFF5D4037),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),

                  // 7. TOMBOL AJUKAN CICILAN
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF5D4037),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    onPressed: _submitApplication,
                    child: const Text(
                      'Ajukan Permohonan Cicilan',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontSize: 13)),
        Text(
          value,
          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}