import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../providers/auth_provider.dart';
import '../providers/transaction_provider.dart';
import '../models/transaction.dart';
import 'login_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() =>
        context.read<TransactionProvider>().loadTransactions());
  }

  String formatRupiah(dynamic n) {
    final num = double.tryParse(n.toString()) ?? 0;
    final formatter = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
    return formatter.format(num);
  }

  String formatRupiahShort(dynamic n) {
    final num = double.tryParse(n.toString()) ?? 0;
    if (num >= 1000000) return 'Rp ${(num / 1000000).toStringAsFixed(1).replaceAll('.0', '')}jt';
    if (num >= 1000) return 'Rp ${(num / 1000).toStringAsFixed(0)}rb';
    return formatRupiah(num);
  }

  final Map<String, String> _icons = {
    'Makanan & Minuman': '🍜', 'Transportasi': '🚗', 'Belanja': '🛍️',
    'Tagihan & Utilitas': '💡', 'Hiburan': '🎮', 'Kesehatan': '💊',
    'Pendidikan': '📚', 'Gaji': '💼', 'Freelance': '💻',
    'Investasi': '📈', 'Lainnya': '📌',
  };

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final txProvider = context.watch<TransactionProvider>();

    return Scaffold(
      backgroundColor: const Color(0xFF0C0F1A),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(auth, context),
            Expanded(
              child: RefreshIndicator(
                color: const Color(0xFF4ADE80),
                backgroundColor: const Color(0xFF131726),
                onRefresh: () => txProvider.loadTransactions(),
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildSummaryCards(txProvider),
                      const SizedBox(height: 24),
                      _buildFilterRow(txProvider, context),
                      const SizedBox(height: 16),
                      _buildTransactionList(txProvider),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color(0xFF4ADE80),
        foregroundColor: const Color(0xFF0C0F1A),
        onPressed: () => _showTransactionModal(context),
        child: const Icon(Icons.add_rounded, size: 28),
      ),
    );
  }

  Widget _buildTopBar(AuthProvider auth, BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0C0F1A).withOpacity(0.95),
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.07))),
      ),
      child: Row(
        children: [
          const Text('DompetKu',
              style: TextStyle(color: Color(0xFF4ADE80),
                  fontSize: 20, fontWeight: FontWeight.w800)),
          const Spacer(),
          Text('Halo, ${auth.user?.name.split(' ').first ?? '—'}',
              style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
          const SizedBox(width: 12),
          GestureDetector(
            onTap: () async {
              await context.read<AuthProvider>().logout();
              if (!mounted) return;
              Navigator.pushReplacement(context,
                  MaterialPageRoute(builder: (_) => const LoginScreen()));
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF1A1F33),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.white.withOpacity(0.07)),
              ),
              child: Text('Keluar',
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(TransactionProvider txProvider) {
    final summary = txProvider.summary;
    final income = summary['total_income'] ?? 0;
    final expense = summary['total_expense'] ?? 0;
    final balance = summary['balance'] ?? 0;

    return Row(
      children: [
        Expanded(child: _summaryCard('💰 Pemasukan', formatRupiahShort(income), const Color(0xFF4ADE80))),
        const SizedBox(width: 8),
        Expanded(child: _summaryCard('💸 Pengeluaran', formatRupiahShort(expense), const Color(0xFFF87171))),
        const SizedBox(width: 8),
        Expanded(child: _summaryCard('⚖️ Saldo', formatRupiahShort(balance),
            (double.tryParse(balance.toString()) ?? 0) >= 0
                ? const Color(0xFF60A5FA) : const Color(0xFFF87171))),
      ],
    );
  }

  Widget _summaryCard(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131726),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(
              color: Colors.white.withOpacity(0.4),
              fontSize: 10, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          Text(value, style: TextStyle(
              color: color, fontSize: 16, fontWeight: FontWeight.w800)),
        ],
      ),
    );
  }

  Widget _buildFilterRow(TransactionProvider txProvider, BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Text('Riwayat Transaksi',
                style: TextStyle(color: Colors.white,
                    fontSize: 16, fontWeight: FontWeight.w700)),
            const Spacer(),
            if (txProvider.filterType.isNotEmpty ||
                txProvider.filterStart.isNotEmpty ||
                txProvider.filterEnd.isNotEmpty)
              GestureDetector(
                onTap: () => txProvider.clearFilter(),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF87171).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: const Color(0xFFF87171).withOpacity(0.3)),
                  ),
                  child: const Text('Reset Filter',
                      style: TextStyle(color: Color(0xFFF87171), fontSize: 11)),
                ),
              ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _filterDropdown(txProvider)),
            const SizedBox(width: 8),
            Expanded(child: _filterDate('Mulai', txProvider, isStart: true, context: context)),
            const SizedBox(width: 8),
            Expanded(child: _filterDate('Akhir', txProvider, isStart: false, context: context)),
          ],
        ),
      ],
    );
  }

  Widget _filterDropdown(TransactionProvider txProvider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1A1F33),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: txProvider.filterType.isEmpty ? '' : txProvider.filterType,
          dropdownColor: const Color(0xFF1A1F33),
          style: const TextStyle(color: Colors.white, fontSize: 12),
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: '', child: Text('Semua')),
            DropdownMenuItem(value: 'income', child: Text('Pemasukan')),
            DropdownMenuItem(value: 'expense', child: Text('Pengeluaran')),
          ],
          onChanged: (v) => txProvider.setFilter(type: v ?? ''),
        ),
      ),
    );
  }

  Widget _filterDate(String label, TransactionProvider txProvider,
      {required bool isStart, required BuildContext context}) {
    final value = isStart ? txProvider.filterStart : txProvider.filterEnd;
    return GestureDetector(
      onTap: () async {
        final picked = await showDatePicker(
          context: context,
          initialDate: DateTime.now(),
          firstDate: DateTime(2020),
          lastDate: DateTime(2030),
          builder: (ctx, child) => Theme(
            data: Theme.of(ctx).copyWith(
              colorScheme: const ColorScheme.dark(primary: Color(0xFF4ADE80)),
            ),
            child: child!,
          ),
        );
        if (picked != null) {
          final formatted = DateFormat('yyyy-MM-dd').format(picked);
          txProvider.setFilter(
            start: isStart ? formatted : null,
            end: !isStart ? formatted : null,
          );
        }
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFF1A1F33),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: Colors.white.withOpacity(0.07)),
        ),
        child: Text(
          value.isEmpty ? label : value.substring(5),
          style: TextStyle(
            color: value.isEmpty ? Colors.white.withOpacity(0.3) : Colors.white,
            fontSize: 11,
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionList(TransactionProvider txProvider) {
    if (txProvider.state == ViewState.loading) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(48),
          child: CircularProgressIndicator(color: Color(0xFF4ADE80), strokeWidth: 2),
        ),
      );
    }

    if (txProvider.state == ViewState.error) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            children: [
              const Icon(Icons.wifi_off_rounded, color: Color(0xFFF87171), size: 40),
              const SizedBox(height: 12),
              Text(txProvider.error ?? 'Terjadi kesalahan',
                  style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13),
                  textAlign: TextAlign.center),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => txProvider.loadTransactions(),
                style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4ADE80),
                    foregroundColor: const Color(0xFF0C0F1A)),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      );
    }

    if (txProvider.transactions.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(48),
          child: Column(
            children: [
              const Text('💸', style: TextStyle(fontSize: 40)),
              const SizedBox(height: 12),
              Text('Belum ada transaksi.\nYuk catat keuanganmu!',
                  style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 13),
                  textAlign: TextAlign.center),
            ],
          ),
        ),
      );
    }

    return ListView.separated(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: txProvider.transactions.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, index) {
        final tx = txProvider.transactions[index];
        return _buildTxItem(tx, context);
      },
    );
  }

  Widget _buildTxItem(Transaction tx, BuildContext context) {
    final isIncome = tx.type == 'income';
    final color = isIncome ? const Color(0xFF4ADE80) : const Color(0xFFF87171);
    final icon = _icons[tx.category] ?? '💰';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFF131726),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white.withOpacity(0.07)),
      ),
      child: Row(
        children: [
          Container(
            width: 44, height: 44,
            decoration: BoxDecoration(
              color: color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(child: Text(icon, style: const TextStyle(fontSize: 20))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.category,
                    style: const TextStyle(color: Colors.white,
                        fontSize: 13, fontWeight: FontWeight.w500)),
                if (tx.description != null && tx.description!.isNotEmpty)
                  Text(tx.description!,
                      style: TextStyle(color: Colors.white.withOpacity(0.4), fontSize: 11),
                      maxLines: 1, overflow: TextOverflow.ellipsis),
                Text(
                  DateFormat('d MMM yyyy', 'id_ID').format(DateTime.parse(tx.date)),
                  style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 11),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text('${isIncome ? '+' : '-'}${formatRupiah(tx.amount)}',
                  style: TextStyle(color: color,
                      fontSize: 13, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Row(
                children: [
                  _actionBtn(Icons.edit_rounded, const Color(0xFF60A5FA),
                      () => _showTransactionModal(context, tx: tx)),
                  const SizedBox(width: 6),
                  _actionBtn(Icons.delete_rounded, const Color(0xFFF87171),
                      () => _confirmDelete(context, tx)),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _actionBtn(IconData icon, Color color, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: color.withOpacity(0.2)),
        ),
        child: Icon(icon, color: color, size: 14),
      ),
    );
  }

  void _confirmDelete(BuildContext context, Transaction tx) {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF131726),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Hapus Transaksi?',
            style: TextStyle(color: Colors.white, fontSize: 16)),
        content: Text('Transaksi "${tx.category}" akan dihapus permanen.',
            style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 13)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Batal', style: TextStyle(color: Colors.white.withOpacity(0.4))),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context);
              final ok = await context.read<TransactionProvider>().deleteTransaction(tx.id);
              if (!mounted) return;
              _showSnack(ok ? '🗑️ Transaksi dihapus.' : 'Gagal menghapus.', ok);
            },
            style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFF87171),
                foregroundColor: Colors.white),
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }

  void _showTransactionModal(BuildContext context, {Transaction? tx}) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => TransactionModal(
        tx: tx,
        onSave: (body) async {
          final provider = context.read<TransactionProvider>();
          final ok = tx != null
              ? await provider.updateTransaction(tx.id, body)
              : await provider.addTransaction(body);
          if (!mounted) return;
          _showSnack(
            ok ? (tx != null ? '✅ Transaksi diperbarui!' : '✅ Transaksi ditambahkan!') : 'Gagal menyimpan.',
            ok,
          );
        },
      ),
    );
  }

  void _showSnack(String msg, bool success) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text(msg),
      backgroundColor: success ? const Color(0xFF4ADE80) : const Color(0xFFF87171),
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    ));
  }
}

// ── MODAL TAMBAH/EDIT TRANSAKSI ──
class TransactionModal extends StatefulWidget {
  final Transaction? tx;
  final Function(Map<String, dynamic>) onSave;

  const TransactionModal({super.key, this.tx, required this.onSave});

  @override
  State<TransactionModal> createState() => _TransactionModalState();
}

class _TransactionModalState extends State<TransactionModal> {
  final _amountCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  String _type = 'expense';
  String _category = 'Makanan & Minuman';
  DateTime _date = DateTime.now();

  final List<String> _categories = [
    'Makanan & Minuman', 'Transportasi', 'Belanja', 'Tagihan & Utilitas',
    'Hiburan', 'Kesehatan', 'Pendidikan', 'Gaji', 'Freelance', 'Investasi', 'Lainnya',
  ];

  @override
  void initState() {
    super.initState();
    if (widget.tx != null) {
      final tx = widget.tx!;
      _type = tx.type;
      _category = tx.category;
      _amountCtrl.text = tx.amount.toStringAsFixed(0);
      _descCtrl.text = tx.description ?? '';
      _date = DateTime.parse(tx.date);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      decoration: const BoxDecoration(
        color: Color(0xFF131726),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(
              width: 40, height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(2),
              ),
            )),
            const SizedBox(height: 20),
            Text(widget.tx != null ? 'Edit Transaksi' : 'Tambah Transaksi',
                style: const TextStyle(color: Colors.white,
                    fontSize: 18, fontWeight: FontWeight.w700)),
            const SizedBox(height: 24),

            Row(children: [
              Expanded(child: _buildTypeBtn('expense', '💸 Pengeluaran')),
              const SizedBox(width: 8),
              Expanded(child: _buildTypeBtn('income', '💰 Pemasukan')),
            ]),
            const SizedBox(height: 16),

            _label('KATEGORI'),
            _dropdown(),
            const SizedBox(height: 16),

            _label('JUMLAH (Rp)'),
            _input(_amountCtrl, '0', keyboardType: TextInputType.number),
            const SizedBox(height: 16),

            _label('KETERANGAN (opsional)'),
            _input(_descCtrl, 'Contoh: Makan siang'),
            const SizedBox(height: 16),

            _label('TANGGAL'),
            GestureDetector(
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _date,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2030),
                  builder: (ctx, child) => Theme(
                    data: Theme.of(ctx).copyWith(
                      colorScheme: const ColorScheme.dark(primary: Color(0xFF4ADE80)),
                    ),
                    child: child!,
                  ),
                );
                if (picked != null) setState(() => _date = picked);
              },
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                decoration: BoxDecoration(
                  color: const Color(0xFF1A1F33),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.white.withOpacity(0.07)),
                ),
                child: Text(DateFormat('d MMMM yyyy', 'id_ID').format(_date),
                    style: const TextStyle(color: Colors.white, fontSize: 14)),
              ),
            ),
            const SizedBox(height: 24),

            Row(children: [
              Expanded(
                child: ElevatedButton(
                  onPressed: _save,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF4ADE80),
                    foregroundColor: const Color(0xFF0C0F1A),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Simpan',
                      style: TextStyle(fontWeight: FontWeight.w800)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.pop(context),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Colors.white54,
                    side: BorderSide(color: Colors.white.withOpacity(0.1)),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text('Batal'),
                ),
              ),
            ]),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeBtn(String type, String label) {
    final isSelected = _type == type;
    return GestureDetector(
      onTap: () => setState(() => _type = type),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFF4ADE80).withOpacity(0.15) : const Color(0xFF1A1F33),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? const Color(0xFF4ADE80).withOpacity(0.5) : Colors.white.withOpacity(0.07),
          ),
        ),
        child: Center(child: Text(label,
            style: TextStyle(
              color: isSelected ? const Color(0xFF4ADE80) : Colors.white54,
              fontSize: 13, fontWeight: FontWeight.w600,
            ))),
      ),
    );
  }

  Widget _label(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(text, style: TextStyle(
        color: Colors.white.withOpacity(0.4),
        fontSize: 11, fontWeight: FontWeight.w500, letterSpacing: 0.5)),
  );

  Widget _input(TextEditingController ctrl, String hint, {TextInputType? keyboardType}) =>
      TextField(
        controller: ctrl,
        keyboardType: keyboardType,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: TextStyle(color: Colors.white.withOpacity(0.2)),
          filled: true, fillColor: const Color(0xFF1A1F33),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.07))),
          enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: Colors.white.withOpacity(0.07))),
          focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF4ADE80), width: 1.5)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        ),
      );

  Widget _dropdown() => Container(
    padding: const EdgeInsets.symmetric(horizontal: 14),
    decoration: BoxDecoration(
      color: const Color(0xFF1A1F33),
      borderRadius: BorderRadius.circular(12),
      border: Border.all(color: Colors.white.withOpacity(0.07)),
    ),
    child: DropdownButtonHideUnderline(
      child: DropdownButton<String>(
        value: _category,
        dropdownColor: const Color(0xFF1A1F33),
        style: const TextStyle(color: Colors.white, fontSize: 14),
        isExpanded: true,
        items: _categories.map((c) => DropdownMenuItem(value: c, child: Text(c))).toList(),
        onChanged: (v) => setState(() => _category = v!),
      ),
    ),
  );

  void _save() {
    final amount = double.tryParse(_amountCtrl.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Jumlah harus lebih dari 0'),
        backgroundColor: Color(0xFFF87171),
      ));
      return;
    }
    Navigator.pop(context);
    widget.onSave({
      'type': _type,
      'category': _category,
      'amount': amount,
      'description': _descCtrl.text.trim(),
      'date': DateFormat('yyyy-MM-dd').format(_date),
    });
  }
}