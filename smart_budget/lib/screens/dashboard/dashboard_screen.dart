import 'package:flutter/material.dart';

import '../../core/utils/currency_formatter.dart';
import '../../models/budget_models.dart';
import '../../services/supabase_service.dart';
import '../onboarding/onboarding_screen.dart';
import '../profile/edit_profile_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final _service = SupabaseService();
  bool _isLoading = true;

  BudgetProfile? _profile;
  BudgetAllocation? _allocation;
  Map<String, double> _spent = {};
  List<DebtReceivable> _debtsReceivables = [];
  double _extraIncome = 0;
  List<IncomeEntry> _recentIncomes = [];

  @override
  void initState() {
    super.initState();
    _loadDashboardData();
  }

  Future<void> _loadDashboardData() async {
    setState(() => _isLoading = true);
    try {
      final profile = await _service.getProfile();
      final allocation = await _service.getCurrentAllocation();
      final spent = await _service.getMonthlySpentByCategory();
      final items = await _service.getActiveDebtsReceivables();
      final extraIncome = await _service.getMonthlyExtraIncome();
      final recentIncomes = await _service.getRecentIncomes();

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _allocation = allocation;
        _spent = spent;
        _debtsReceivables = items;
        _extraIncome = extraIncome;
        _recentIncomes = recentIncomes;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // Modal Tambah Transaksi Pengeluaran / Setoran
  void _showAddTransactionDialog() {
    String selectedCat = 'primary';
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Catat Pengeluaran / Setoran'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: selectedCat,
                decoration: const InputDecoration(labelText: 'Kategori Pos'),
                items: const [
                  DropdownMenuItem(value: 'primary', child: Text('Primer (Pokok)')),
                  DropdownMenuItem(value: 'secondary', child: Text('Sekunder (Gaya Hidup)')),
                  DropdownMenuItem(value: 'savings', child: Text('Setor Tabungan')),
                  DropdownMenuItem(value: 'investment', child: Text('Setor Investasi')),
                ],
                onChanged: (v) => setDialogState(() => selectedCat = v!),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: 'Nominal (Rp)'),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(labelText: 'Catatan'),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text) ?? 0;
                if (amt <= 0) return;
                await _service.addTransaction(
                  category: selectedCat,
                  amount: amt,
                  note: noteCtrl.text,
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                _loadDashboardData();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  // Modal Tambah Pemasukan Harian / Sidejob / Freelance
  void _showAddIncomeDialog() {
    String sourceType = 'daily_income';
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Catat Pemasukan Harian / Tambahan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: sourceType,
                  decoration: const InputDecoration(
                    labelText: 'Sumber Pemasukan',
                  ),
                  items: const [
                    DropdownMenuItem(
                      value: 'daily_income',
                      child: Text('Pendapatan Harian (UMKM / Ojol)'),
                    ),
                    DropdownMenuItem(value: 'sidejob', child: Text('Sidejob')),
                    DropdownMenuItem(
                      value: 'freelance',
                      child: Text('Freelance'),
                    ),
                    DropdownMenuItem(
                      value: 'bonus',
                      child: Text('Bonus / Lainnya'),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => sourceType = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Nominal Masuk (Rp)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan (Contoh: Narik / Orderan Web)',
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tanggal Pemasukan'),
                  subtitle: Text(
                    '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                  ),
                  trailing: const Icon(Icons.calendar_today),
                  onTap: () async {
                    final picked = await showDatePicker(
                      context: ctx,
                      initialDate: selectedDate,
                      firstDate: DateTime(2024),
                      lastDate: DateTime.now(),
                    );
                    if (picked != null) {
                      setDialogState(() => selectedDate = picked);
                    }
                  },
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final amt = double.tryParse(amountCtrl.text) ?? 0;
                if (amt <= 0) return;

                await _service.addIncomeEntry(
                  IncomeEntry(
                    sourceType: sourceType,
                    amount: amt,
                    note: noteCtrl.text,
                    incomeDate: selectedDate,
                  ),
                );

                if (!mounted) return;
                Navigator.pop(ctx);
                _loadDashboardData();

                if (_allocation != null) {
                  final saveCut = amt * (_allocation!.savingsPct / 100);
                  final invCut = amt * (_allocation!.investmentPct / 100);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 5),
                      content: Text(
                        'Tersimpan! Langsung sisihkan ${CurrencyFormatter.formatRupiah(saveCut)} ke Tabungan & ${CurrencyFormatter.formatRupiah(invCut)} ke Investasi.',
                      ),
                    ),
                  );
                }
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  // Modal Tambah Utang / Tunggakan / Piutang
  void _showAddDebtReceivableDialog() {
    String type = 'debt';
    final nameCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final monthlyCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Utang / Tunggakan / Piutang'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Jenis Catatan'),
                  items: const [
                    DropdownMenuItem(
                      value: 'debt',
                      child: Text('Utang / Cicilan'),
                    ),
                    DropdownMenuItem(
                      value: 'arrears',
                      child: Text('Tunggakan'),
                    ),
                    DropdownMenuItem(
                      value: 'receivable',
                      child: Text('Piutang (Orang Pinjam)'),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => type = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Pihak / Lembaga',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: totalCtrl,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Total Nominal (Rp)',
                  ),
                ),
                const SizedBox(height: 10),
                if (type != 'receivable')
                  TextField(
                    controller: monthlyCtrl,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(
                      labelText: 'Cicilan per Bulan (Rp)',
                    ),
                  ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                final total = double.tryParse(totalCtrl.text) ?? 0;
                final monthly = double.tryParse(monthlyCtrl.text) ?? 0;
                if (nameCtrl.text.isEmpty || total <= 0) return;

                await _service.addDebtReceivable(
                  DebtReceivable(
                    type: type,
                    personOrInstitution: nameCtrl.text,
                    totalAmount: total,
                    remainingAmount: total,
                    monthlyInstallment: monthly,
                    dueDate: DateTime.now().add(const Duration(days: 30)),
                  ),
                );
                if (!mounted) return;
                Navigator.pop(ctx);
                _loadDashboardData();
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_profile == null || _allocation == null) {
      return const OnboardingScreen();
    }

    final baseIncome = _profile!.monthlyIncome;
    final totalIncome = baseIncome + _extraIncome;
    final activeMonthlyDebt = _debtsReceivables
        .where((e) => e.type != 'receivable')
        .fold(0.0, (sum, e) => sum + e.monthlyInstallment);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Smart Budget'),
        actions: [
          IconButton(
            tooltip: 'Edit Profil & Pendapatan',
            icon: const Icon(Icons.manage_accounts),
            onPressed: () async {
              final updated = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(
                    currentProfile: _profile!,
                    activeMonthlyDebt: activeMonthlyDebt,
                  ),
                ),
              );
              if (updated == true) _loadDashboardData();
            },
          ),
          IconButton(
            tooltip: 'Keluar',
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _service.signOut();
              if (!mounted) return;
              Navigator.pushAndRemoveUntil(
                context,
                MaterialPageRoute(builder: (_) => const OnboardingScreen()),
                (route) => false,
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: _loadDashboardData,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            // Header Ringkasan Dana & Pemasukan Tambahan
            Card(
              color: Colors.teal.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Total Dana Bulan Ini: ${CurrencyFormatter.formatRupiah(totalIncome)}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Pokok: ${CurrencyFormatter.formatRupiah(baseIncome)}  •  '
                      'Harian/Sidejob: ${CurrencyFormatter.formatRupiah(_extraIncome)}',
                      style: const TextStyle(fontSize: 13),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Profil: Usia ${_profile!.ageGroup} • ${_profile!.maritalStatus} • '
                      '${_profile!.hasInvestment ? "Punya Investasi" : "Belum Punya Investasi"}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: _showAddIncomeDialog,
                        icon: const Icon(Icons.add_circle_outline),
                        label: const Text(
                          'Catat Pemasukan Harian / Sidejob / Freelance',
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Kontrol Progress Bar per Pos Anggaran (berdasarkan totalIncome)
            const Text(
              'Kontrol Pos Anggaran Bulan Ini',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            _buildBudgetProgress(
              'Primer (${_allocation!.primaryPct}%)',
              _spent['primary'] ?? 0,
              _allocation!.primaryAmount(totalIncome),
              Colors.blue,
            ),
            _buildBudgetProgress(
              'Sekunder (${_allocation!.secondaryPct}%)',
              _spent['secondary'] ?? 0,
              _allocation!.secondaryAmount(totalIncome),
              Colors.orange,
            ),
            _buildBudgetProgress(
              'Utang & Tunggakan (${_allocation!.debtPct}%)',
              _spent['debt'] ?? 0,
              _allocation!.debtAmount(totalIncome),
              Colors.red,
            ),
            _buildBudgetProgress(
              'Tabungan (${_allocation!.savingsPct}%)',
              _spent['savings'] ?? 0,
              _allocation!.savingsAmount(totalIncome),
              Colors.teal,
              isTargetSavings: true,
            ),
            _buildBudgetProgress(
              'Investasi (${_allocation!.investmentPct}%)',
              _spent['investment'] ?? 0,
              _allocation!.investmentAmount(totalIncome),
              Colors.purple,
              isTargetSavings: true,
            ),

            const Divider(height: 32),

            // Modul Utang, Tunggakan & Piutang
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Utang, Tunggakan & Piutang',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  onPressed: _showAddDebtReceivableDialog,
                  icon: const Icon(Icons.add),
                  label: const Text('Tambah'),
                ),
              ],
            ),
            if (_debtsReceivables.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  'Belum ada catatan utang, tunggakan, atau piutang aktif.',
                ),
              )
            else
              ..._debtsReceivables.map((item) {
                final isReceivable = item.type == 'receivable';
                return Card(
                  child: ListTile(
                    leading: Icon(
                      isReceivable ? Icons.call_received : Icons.call_made,
                      color: isReceivable ? Colors.green : Colors.red,
                    ),
                    title: Text(item.personOrInstitution),
                    subtitle: Text(
                      '${isReceivable ? "Piutang" : "Kewajiban"} • Sisa: ${CurrencyFormatter.formatRupiah(item.remainingAmount)}',
                    ),
                    trailing: FilledButton.tonal(
                      onPressed: () async {
                        await _service.payDebtReceivable(
                          item: item,
                          paymentAmount: item.monthlyInstallment > 0
                              ? item.monthlyInstallment
                              : item.remainingAmount,
                        );
                        _loadDashboardData();
                      },
                      child: Text(isReceivable ? 'Diterima' : 'Bayar'),
                    ),
                  ),
                );
              }),

            const Divider(height: 32),

            // Riwayat Pemasukan Harian / Tambahan
            const Text(
              'Riwayat Pemasukan Harian / Tambahan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            if (_recentIncomes.isEmpty)
              const Padding(
                padding: EdgeInsets.only(bottom: 60),
                child: Text('Belum ada pemasukan harian/sidejob yang dicatat bulan ini.'),
              )
            else
              ..._recentIncomes.map((inc) {
                final dailySavings = inc.amount * (_allocation!.savingsPct / 100);
                return Card(
                  child: ListTile(
                    leading: const Icon(Icons.payments, color: Colors.teal),
                    title: Text(
                      '${CurrencyFormatter.formatRupiah(inc.amount)} (${inc.sourceType})',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    subtitle: Text(
                      'Tgl: ${inc.incomeDate.day}/${inc.incomeDate.month}/${inc.incomeDate.year}'
                      '${inc.note.isNotEmpty ? " • ${inc.note}" : ""}\n'
                      'Jatah Tabungan: ${CurrencyFormatter.formatRupiah(dailySavings)}',
                    ),
                  ),
                );
              }),
            const SizedBox(height: 60),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTransactionDialog,
        icon: const Icon(Icons.add_shopping_cart),
        label: const Text('Catat Transaksi'),
      ),
    );
  }

  Widget _buildBudgetProgress(
    String label,
    double used,
    double limit,
    Color color, {
    bool isTargetSavings = false,
  }) {
    final ratio = limit > 0 ? (used / limit).clamp(0.0, 1.0) : 0.0;
    final isOverWarning = !isTargetSavings && ratio >= 0.8;

    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '${CurrencyFormatter.formatRupiah(used)} / ${CurrencyFormatter.formatRupiah(limit)}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isOverWarning ? Colors.red : Colors.black87,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: isOverWarning ? Colors.red : color,
              backgroundColor: Colors.grey.shade200,
            ),
            if (isOverWarning)
              const Padding(
                padding: EdgeInsets.only(top: 4),
                child: Text(
                  'Peringatan: Pengeluaran pos ini sudah mencapai ≥ 80%!',
                  style: TextStyle(color: Colors.red, fontSize: 12),
                ),
              ),
          ],
        ),
      ),
    );
  }
}