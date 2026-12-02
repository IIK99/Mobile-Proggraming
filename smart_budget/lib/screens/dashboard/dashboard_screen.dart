import 'package:fl_chart/fl_chart.dart';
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
  int _selectedTab = 0;

  BudgetProfile? _profile;
  BudgetAllocation? _allocation;
  CategoryTotals _spent = {};
  DebtList _debtsReceivables = [];
  double _extraIncome = 0;
  IncomeList _recentIncomes = [];
  TransactionList _recentTransactions = [];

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
      final recentTx = await _service.getRecentTransactions();

      if (!mounted) return;
      setState(() {
        _profile = profile;
        _allocation = allocation;
        _spent = spent;
        _debtsReceivables = items;
        _extraIncome = extraIncome;
        _recentIncomes = recentIncomes;
        _recentTransactions = recentTx;
        _isLoading = false;
      });
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  double get _totalIncomeIn => (_allocation?.monthlyIncome ?? 0) + _extraIncome;

  double get _totalMoneyOut =>
      (_spent['primary'] ?? 0) +
      (_spent['secondary'] ?? 0) +
      (_spent['debt'] ?? 0) +
      (_spent['savings'] ?? 0) +
      (_spent['emergency'] ?? 0) +
      (_spent['investment'] ?? 0);

  double get _currentBankBalance => _totalIncomeIn - _totalMoneyOut;

  double get _mandatoryMonthlyDebt => _debtsReceivables.fold(
    0.0,
    (sum, e) =>
        sum +
        (e.monthlyInstallment > 0 ? e.monthlyInstallment : e.remainingAmount),
  );

  double get _netIncomeFor5Posts =>
      (_totalIncomeIn - _mandatoryMonthlyDebt).clamp(0, double.infinity);

  void _showAddTransactionDialog() {
    String selectedCat = 'primary';
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Bayar / Setor Pos Anggaran'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Saldo Tersedia: ${CurrencyFormatter.formatRupiah(_currentBankBalance)}',
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.teal,
                ),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                value: selectedCat,
                decoration: const InputDecoration(labelText: 'Kategori Pos'),
                items: const [
                  DropdownMenuItem(
                    value: 'primary',
                    child: Text('Primer (Pokok)'),
                  ),
                  DropdownMenuItem(
                    value: 'secondary',
                    child: Text('Sekunder (Gaya Hidup)'),
                  ),
                  DropdownMenuItem(
                    value: 'savings',
                    child: Text('Setor Tabungan'),
                  ),
                  DropdownMenuItem(
                    value: 'emergency',
                    child: Text('Setor Dana Darurat'),
                  ),
                  DropdownMenuItem(
                    value: 'investment',
                    child: Text('Setor Investasi'),
                  ),
                ],
                onChanged: (v) => setDialogState(() => selectedCat = v!),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: amountCtrl,
                keyboardType: TextInputType.number,
                inputFormatters: [ThousandsSeparatorInputFormatter()],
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
                final amt = CurrencyFormatter.parseRupiah(amountCtrl.text);
                if (amt <= 0) return;

                if (amt > _currentBankBalance) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Saldo tidak mencukupi! Catat pemasukan terlebih dahulu.',
                      ),
                      backgroundColor: Colors.red,
                    ),
                  );
                  return;
                }

                try {
                  await _service.addTransaction(
                    category: selectedCat,
                    amount: amt,
                    note: noteCtrl.text,
                  );
                  if (!mounted) return;
                  Navigator.pop(ctx);
                  _loadDashboardData();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Gagal menyimpan setoran: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              },
              child: const Text('Bayar / Setor'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddIncomeDialog() {
    String sourceType = 'daily_income';
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();
    DateTime selectedDate = DateTime.now();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Catat Pemasukan Masuk'),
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
                      child: Text('Bonus / Tambahan Gaji'),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => sourceType = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: amountCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Nominal Masuk (Rp)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: noteCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Keterangan (Contoh: Narik / Project Web)',
                  ),
                ),
                const SizedBox(height: 10),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Tanggal Masuk'),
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
                final amt = CurrencyFormatter.parseRupiah(amountCtrl.text);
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
              },
              child: const Text('Tambah Saldo'),
            ),
          ],
        ),
      ),
    );
  }

  void _showAddDebtDialog() {
    String type = 'arrears';
    final nameCtrl = TextEditingController();
    final totalCtrl = TextEditingController();
    final monthlyCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: const Text('Tambah Tunggakan Wajib / Cicilan'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                DropdownButtonFormField<String>(
                  value: type,
                  decoration: const InputDecoration(labelText: 'Kategori'),
                  items: const [
                    DropdownMenuItem(
                      value: 'arrears',
                      child: Text('Tunggakan Wajib (KPR / Tagihan)'),
                    ),
                    DropdownMenuItem(
                      value: 'debt',
                      child: Text('Cicilan Bulanan'),
                    ),
                  ],
                  onChanged: (v) => setDialogState(() => type = v!),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                    labelText: 'Nama Tagihan / Lembaga (Contoh: KPR BTN)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: totalCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Total Sisa Pokok (Rp)',
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: monthlyCtrl,
                  keyboardType: TextInputType.number,
                  inputFormatters: [ThousandsSeparatorInputFormatter()],
                  decoration: const InputDecoration(
                    labelText: 'Wajib Bayar per Bulan (Rp)',
                    hintText: 'Contoh: 800.000',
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
                final total = CurrencyFormatter.parseRupiah(totalCtrl.text);
                final monthly = CurrencyFormatter.parseRupiah(monthlyCtrl.text);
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

  void _triggerMonthlyReset() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            OnboardingScreen(isMonthlyReset: true, existingProfile: _profile),
      ),
    );
  }

  void _confirmUndo({
    required String title,
    required String subtitle,
    required Future<void> Function() onConfirm,
  }) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(
          'Yakin ingin mengurungkan catatan "$subtitle"?\n\nSaldo tersedia dan progres anggaran akan otomatis dihitung ulang.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () async {
              try {
                await onConfirm();
                if (!mounted) return;
                Navigator.pop(ctx);
                _loadDashboardData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Catatan berhasil diurungkan & saldo diperbarui.',
                    ),
                  ),
                );
              } catch (e) {
                if (!mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Gagal mengurungkan: $e'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            child: const Text('Ya, Urungkan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (_profile == null) {
      return const OnboardingScreen(isPostAuthSetup: true);
    }

    if (_allocation == null) {
      return OnboardingScreen(isMonthlyReset: true, existingProfile: _profile);
    }

    return Scaffold(
      appBar: AppBar(
        title: Text('Smart Budget (${_service.currentMonthYear})'),
        actions: [
          IconButton(
            tooltip: 'Reset Akhir Bulan (Mulai 0%)',
            icon: const Icon(Icons.restart_alt),
            onPressed: _triggerMonthlyReset,
          ),
          IconButton(
            tooltip: 'Edit Profil & Aset Investasi',
            icon: const Icon(Icons.manage_accounts),
            onPressed: () async {
              final updated = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => EditProfileScreen(currentProfile: _profile!),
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
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: RefreshIndicator(
            onRefresh: _loadDashboardData,
            child: IndexedStack(
              index: _selectedTab,
              children: [
                _buildOverviewTab(),
                _buildCashflowTab(),
                _buildDebtTab(),
                _buildPieChartReportTab(),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedTab,
        onDestinationSelected: (idx) => setState(() => _selectedTab = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Dompet',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'Arus Kas',
          ),
          NavigationDestination(
            icon: Icon(Icons.assignment_late_outlined),
            selectedIcon: Icon(Icons.assignment_late),
            label: 'Tunggakan & Cicilan',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Laporan',
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddTransactionDialog,
        icon: const Icon(Icons.payments),
        label: const Text('Bayar / Setor'),
      ),
    );
  }

  Widget _buildOverviewTab() {
    final debtPaidThisMonth = _spent['debt'] ?? 0;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        Card(
          color: Colors.teal.shade800,
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Saldo Tersedia Saat Ini',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                const SizedBox(height: 4),
                Text(
                  CurrencyFormatter.formatRupiah(_currentBankBalance),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Divider(color: Colors.white24, height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Total Masuk: ${CurrencyFormatter.formatRupiah(_totalIncomeIn)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                    Text(
                      'Terpakai: ${CurrencyFormatter.formatRupiah(_totalMoneyOut)}',
                      style: const TextStyle(
                        color: Colors.white70,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                if (_profile!.hasInvestment) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Aset Investasi (${_profile!.investmentSource}): ${CurrencyFormatter.formatRupiah(_profile!.investmentBalance + (_spent['investment'] ?? 0))}',
                    style: const TextStyle(
                      color: Colors.amberAccent,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: Colors.teal.shade900,
                    ),
                    onPressed: _showAddIncomeDialog,
                    icon: const Icon(Icons.add_circle),
                    label: const Text('Tambah Pemasukan (Harian / Sidejob)'),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 14),

        const Text(
          '1. Tunggakan Wajib & Cicilan (Nominal Tetap)',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        _buildBudgetProgress(
          'Tunggakan & Cicilan Wajib',
          debtPaidThisMonth,
          _mandatoryMonthlyDebt,
          Colors.red,
        ),
        const SizedBox(height: 12),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              '2. Alokasi 5 Pos (Sisa Bersih)',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            Text(
              CurrencyFormatter.formatRupiah(_netIncomeFor5Posts),
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: Colors.teal,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _buildBudgetProgress(
          'Primer (${_allocation!.primaryPct}%)',
          _spent['primary'] ?? 0,
          _allocation!.primaryAmount(_netIncomeFor5Posts),
          Colors.blue,
        ),
        _buildBudgetProgress(
          'Sekunder (${_allocation!.secondaryPct}%)',
          _spent['secondary'] ?? 0,
          _allocation!.secondaryAmount(_netIncomeFor5Posts),
          Colors.orange,
        ),
        _buildBudgetProgress(
          'Tabungan (${_allocation!.savingsPct}%)',
          _spent['savings'] ?? 0,
          _allocation!.savingsAmount(_netIncomeFor5Posts),
          Colors.teal,
          isTargetSavings: true,
        ),
        _buildBudgetProgress(
          'Dana Darurat (${_allocation!.emergencyPct}%)',
          _spent['emergency'] ?? 0,
          _allocation!.emergencyAmount(_netIncomeFor5Posts),
          Colors.indigo,
          isTargetSavings: true,
        ),
        _buildBudgetProgress(
          'Investasi (${_allocation!.investmentPct}%)',
          _spent['investment'] ?? 0,
          _allocation!.investmentAmount(_netIncomeFor5Posts),
          Colors.purple,
          isTargetSavings: true,
        ),
      ],
    );
  }

  Widget _buildCashflowTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Pemasukan Tambahan Bulan Ini',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            TextButton.icon(
              onPressed: _showAddIncomeDialog,
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            ),
          ],
        ),
        if (_recentIncomes.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text('Belum ada pemasukan tambahan bulan ini.'),
          )
        else
          ..._recentIncomes.map((inc) {
            final label =
                '+ ${CurrencyFormatter.formatRupiah(inc.amount)} (${inc.sourceType})';
            return Card(
              child: ListTile(
                leading: const Icon(Icons.arrow_downward, color: Colors.green),
                title: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.green,
                  ),
                ),
                subtitle: Text(
                  'Tgl: ${inc.incomeDate.day}/${inc.incomeDate.month}/${inc.incomeDate.year}'
                  '${inc.note.isNotEmpty ? " • ${inc.note}" : ""}',
                ),
                trailing: inc.id == null
                    ? null
                    : OutlinedButton.icon(
                        onPressed: () => _confirmUndo(
                          title: 'Urungkan Pemasukan?',
                          subtitle: label,
                          onConfirm: () => _service.deleteIncomeEntry(inc.id!),
                        ),
                        icon: const Icon(Icons.undo, size: 16),
                        label: const Text('Urungkan'),
                      ),
              ),
            );
          }),
        const Divider(height: 32),
        const Text(
          'Riwayat Pembayaran & Setoran (Saldo Keluar)',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (_recentTransactions.isEmpty)
          const Text('Belum ada transaksi pembayaran bulan ini.')
        else
          ..._recentTransactions.map((tx) {
            final id = tx['id']?.toString();
            final amt = (tx['amount'] as num).toDouble();
            final cat = tx['category'] as String;
            final note = (tx['note'] as String?) ?? '';
            final label = '- ${CurrencyFormatter.formatRupiah(amt)} ($cat)';

            return Card(
              child: ListTile(
                leading: const Icon(Icons.arrow_upward, color: Colors.red),
                title: Text(
                  label,
                  style: const TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.red,
                  ),
                ),
                subtitle: Text(note.isNotEmpty ? note : 'Tanpa catatan'),
                trailing: id == null
                    ? null
                    : OutlinedButton.icon(
                        onPressed: () => _confirmUndo(
                          title: 'Urungkan Pembayaran?',
                          subtitle: label,
                          onConfirm: () => _service.deleteTransaction(id),
                        ),
                        icon: const Icon(Icons.undo, size: 16),
                        label: const Text('Urungkan'),
                      ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildDebtTab() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Daftar Tunggakan Wajib & Cicilan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            FilledButton.tonalIcon(
              onPressed: _showAddDebtDialog,
              icon: const Icon(Icons.add),
              label: const Text('Tambah'),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_debtsReceivables.isEmpty)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 20),
            child: Center(
              child: Text(
                'Belum ada catatan tunggakan wajib atau cicilan aktif.',
              ),
            ),
          )
        else
          ..._debtsReceivables.map((item) {
            final isArrears = item.type == 'arrears';
            final payAmount = item.monthlyInstallment > 0
                ? item.monthlyInstallment
                : item.remainingAmount;

            return Card(
              child: ListTile(
                leading: Icon(
                  isArrears ? Icons.warning_amber : Icons.credit_score,
                  color: Colors.red,
                ),
                title: Text(
                  '${item.personOrInstitution} (${isArrears ? "Tunggakan Wajib" : "Cicilan"})',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Wajib/bln: ${CurrencyFormatter.formatRupiah(payAmount)} • Sisa Total: ${CurrencyFormatter.formatRupiah(item.remainingAmount)}',
                ),
                trailing: FilledButton(
                  onPressed: () async {
                    if (payAmount > _currentBankBalance) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Saldo utama tidak cukup untuk membayar kewajiban ini!',
                          ),
                          backgroundColor: Colors.red,
                        ),
                      );
                      return;
                    }

                    await _service.payDebtReceivable(
                      item: item,
                      paymentAmount: payAmount,
                    );
                    _loadDashboardData();
                  },
                  child: const Text('Bayar'),
                ),
              ),
            );
          }),
      ],
    );
  }

  // --- TAB 4: LAPORAN REALISASI (SELESAI% / 100%) ---
  Widget _buildPieChartReportTab() {
    final primarySpent = _spent['primary'] ?? 0;
    final secondarySpent = _spent['secondary'] ?? 0;
    final debtSpent = _spent['debt'] ?? 0;
    final savingsSpent = _spent['savings'] ?? 0;
    final emergencySpent = _spent['emergency'] ?? 0;
    final investmentSpent = _spent['investment'] ?? 0;

    final primaryTarget = _allocation!.primaryAmount(_netIncomeFor5Posts);
    final secondaryTarget = _allocation!.secondaryAmount(_netIncomeFor5Posts);
    final debtTarget = _mandatoryMonthlyDebt;
    final savingsTarget = _allocation!.savingsAmount(_netIncomeFor5Posts);
    final emergencyTarget = _allocation!.emergencyAmount(_netIncomeFor5Posts);
    final investmentTarget = _allocation!.investmentAmount(_netIncomeFor5Posts);

    final totalSpent =
        primarySpent +
        secondarySpent +
        debtSpent +
        savingsSpent +
        emergencySpent +
        investmentSpent;
    final totalTarget =
        primaryTarget +
        secondaryTarget +
        debtTarget +
        savingsTarget +
        emergencyTarget +
        investmentTarget;

    final overallCompletionPct = totalTarget > 0
        ? ((totalSpent / totalTarget) * 100).clamp(0.0, 100.0)
        : 0.0;
    final remainingPct = (100.0 - overallCompletionPct).clamp(0.0, 100.0);

    final items = [
      {
        'label': 'Tunggakan & Cicilan',
        'spent': debtSpent,
        'target': debtTarget,
        'color': Colors.red,
      },
      {
        'label': 'Primer',
        'spent': primarySpent,
        'target': primaryTarget,
        'color': Colors.blue,
      },
      {
        'label': 'Sekunder',
        'spent': secondarySpent,
        'target': secondaryTarget,
        'color': Colors.orange,
      },
      {
        'label': 'Tabungan',
        'spent': savingsSpent,
        'target': savingsTarget,
        'color': Colors.teal,
      },
      {
        'label': 'Dana Darurat',
        'spent': emergencySpent,
        'target': emergencyTarget,
        'color': Colors.indigo,
      },
      {
        'label': 'Investasi',
        'spent': investmentSpent,
        'target': investmentTarget,
        'color': Colors.purple,
      },
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 80),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Laporan Realisasi (${_service.currentMonthYear})',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            Chip(
              backgroundColor: Colors.teal.shade100,
              label: Text(
                '${overallCompletionPct.toStringAsFixed(0)}% / 100%',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.teal.shade900,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Pie Chart Total Penyelesaian Keseluruhan vs Sisa Target (Total 100%)
        if (totalTarget <= 0)
          const Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Center(
                child: Text(
                  'Belum ada target anggaran bulan ini untuk ditampilkan.',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          )
        else ...[
          SizedBox(
            height: 220,
            child: Stack(
              alignment: Alignment.center,
              children: [
                PieChart(
                  PieChartData(
                    sectionsSpace: 2,
                    centerSpaceRadius: 56,
                    sections: [
                      if (overallCompletionPct > 0)
                        PieChartSectionData(
                          color: Colors.teal,
                          value: overallCompletionPct,
                          title: '${overallCompletionPct.toStringAsFixed(0)}%',
                          radius: 52,
                          titleStyle: const TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      if (remainingPct > 0)
                        PieChartSectionData(
                          color: Colors.grey.shade300,
                          value: remainingPct,
                          title: '${remainingPct.toStringAsFixed(0)}%',
                          radius: 48,
                          titleStyle: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: Colors.black54,
                          ),
                        ),
                    ],
                  ),
                ),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '${overallCompletionPct.toStringAsFixed(0)}% / 100%',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const Text(
                      'Terselesaikan',
                      style: TextStyle(fontSize: 11, color: Colors.black54),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.circle, size: 12, color: Colors.teal),
              const SizedBox(width: 4),
              Text(
                'Selesai (${CurrencyFormatter.formatRupiah(totalSpent)})',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(width: 16),
              Icon(Icons.circle, size: 12, color: Colors.grey.shade300),
              const SizedBox(width: 4),
              Text(
                'Sisa (${CurrencyFormatter.formatRupiah((totalTarget - totalSpent).clamp(0, double.infinity))})',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          const Divider(height: 32),

          const Text(
            'Rincian Penyelesaian per Pos (Selesai% / 100%)',
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),
          ...items.map((item) {
            final spent = item['spent'] as double;
            final target = item['target'] as double;
            final color = item['color'] as Color;
            final pct = target > 0
                ? ((spent / target) * 100).clamp(0.0, 100.0)
                : 0.0;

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
                        Row(
                          children: [
                            CircleAvatar(backgroundColor: color, radius: 7),
                            const SizedBox(width: 8),
                            Text(
                              item['label'] as String,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '${pct.toStringAsFixed(0)}% / 100%',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: color,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    LinearProgressIndicator(
                      value: (pct / 100).clamp(0.0, 1.0),
                      minHeight: 7,
                      borderRadius: BorderRadius.circular(4),
                      color: color,
                      backgroundColor: Colors.grey.shade200,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Tersetor: ${CurrencyFormatter.formatRupiah(spent)} dari target ${CurrencyFormatter.formatRupiah(target)}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),
        ],
      ],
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
    final pctDisplay = (ratio * 100).toStringAsFixed(0);
    final isOverWarning = !isTargetSavings && ratio >= 0.8 && limit > 0;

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
                  '$label ($pctDisplay%)',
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
          ],
        ),
      ),
    );
  }
}
