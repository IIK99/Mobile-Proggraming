import 'package:flutter/material.dart';

import '../../core/utils/budget_calculator.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/budget_models.dart';
import '../../services/supabase_service.dart';
import '../auth/auth_screen.dart';
import '../dashboard/dashboard_screen.dart';

class OnboardingScreen extends StatefulWidget {
  final bool isPostAuthSetup;
  final bool isMonthlyReset;
  final BudgetProfile? existingProfile;

  const OnboardingScreen({
    super.key,
    this.isPostAuthSetup = false,
    this.isMonthlyReset = false,
    this.existingProfile,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  late String _selectedAgeGroup;
  late String _selectedMaritalStatus;
  late bool _hasInvestment;
  bool _isDailyWorker = false;
  bool _usePreviousIncome = false;
  bool _isSaving = false;

  final TextEditingController _incomeController = TextEditingController();
  final TextEditingController _invSourceController = TextEditingController();
  final TextEditingController _invBalanceController = TextEditingController();
  final _service = SupabaseService();

  BudgetAllocation? _allocation;
  double _monthlyIncome = 0;

  @override
  void initState() {
    super.initState();
    _selectedAgeGroup = widget.existingProfile?.ageGroup ?? '18-25';
    _selectedMaritalStatus = widget.existingProfile?.maritalStatus ?? 'single';
    _hasInvestment = widget.existingProfile?.hasInvestment ?? false;

    if (widget.existingProfile != null) {
      _invSourceController.text = widget.existingProfile!.investmentSource;
      if (widget.existingProfile!.investmentBalance > 0) {
        _invBalanceController.text = CurrencyFormatter.formatNumber(
          widget.existingProfile!.investmentBalance,
        );
      }

      if (widget.isMonthlyReset && widget.existingProfile!.monthlyIncome > 0) {
        _usePreviousIncome = true;
        _incomeController.text = CurrencyFormatter.formatNumber(
          widget.existingProfile!.monthlyIncome,
        );
      }
    }
  }

  void _generateRecommendation() {
    final income = CurrencyFormatter.parseRupiah(_incomeController.text);

    if (!_isDailyWorker && income <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Masukkan gaji pokok bulanan atau centang opsi pekerja harian.',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_hasInvestment && _invSourceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Isi sumber investasi / dana pensiun Anda terlebih dahulu.',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() {
      _monthlyIncome = income;
      _allocation = BudgetCalculator.calculateInitialAllocation(
        ageGroup: _selectedAgeGroup,
        maritalStatus: _selectedMaritalStatus,
        hasInvestment: _hasInvestment,
        monthlyIncome: income,
      );
    });
  }

  Future<void> _saveOrProceed() async {
    if (_allocation == null || !_allocation!.isValid) return;

    final draftProfile = BudgetProfile(
      ageGroup: _selectedAgeGroup,
      maritalStatus: _selectedMaritalStatus,
      hasInvestment: _hasInvestment,
      investmentSource: _invSourceController.text.trim(),
      investmentBalance: CurrencyFormatter.parseRupiah(
        _invBalanceController.text,
      ),
      monthlyIncome: _monthlyIncome,
    );

    final isLoggedIn =
        widget.isPostAuthSetup ||
        widget.isMonthlyReset ||
        _service.currentUser != null;

    if (isLoggedIn) {
      setState(() => _isSaving = true);
      try {
        await _service.saveInitialBudgetData(
          profile: draftProfile,
          allocation: _allocation!,
          clearCurrentMonthTransactions: widget.isMonthlyReset,
        );
        if (!mounted) return;
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(builder: (_) => const DashboardScreen()),
          (route) => false,
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Gagal menyimpan data: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      } finally {
        if (mounted) setState(() => _isSaving = false);
      }
    } else {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => AuthScreen(
            draftProfile: draftProfile,
            draftAllocation: _allocation!,
          ),
        ),
      );
    }
  }

  @override
  void dispose() {
    _incomeController.dispose();
    _invSourceController.dispose();
    _invBalanceController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    required IconData icon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      filled: true,
      fillColor: Colors.grey.shade50,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required List<Widget> children,
  }) {
    return Card(
      elevation: 2,
      shadowColor: Colors.teal.withOpacity(0.1),
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: Colors.teal.shade50,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, color: Colors.teal.shade700, size: 20),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.teal.shade900,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isLoggedIn =
        widget.isPostAuthSetup ||
        widget.isMonthlyReset ||
        _service.currentUser != null;
    final prevIncome = widget.existingProfile?.monthlyIncome ?? 0;

    final pageTitle = widget.isMonthlyReset
        ? 'Reset Siklus (${_service.currentMonthYear})'
        : (isLoggedIn ? 'Profil Finansial Anda' : 'Simulasi Smart Budget');

    final pageSubtitle = widget.isMonthlyReset
        ? 'Mulai bulan baru dari 0% dengan mengonfirmasi gaji pokok Anda'
        : (isLoggedIn
              ? 'Lengkapi profil untuk menyusun pembagian 5 pos utama Anda'
              : 'Rancang pembagian gaji otomatis sesuai usia dan tanggungan');

    return Scaffold(
      backgroundColor: Colors.teal.shade50.withOpacity(0.45),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.teal.shade900,
        actions: [
          if (!isLoggedIn)
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.teal.shade100,
                  foregroundColor: Colors.teal.shade900,
                ),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const AuthScreen()),
                  );
                },
                icon: const Icon(Icons.login, size: 18),
                label: const Text(
                  'Masuk',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ),
        ],
      ),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 36),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 580),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // --- HEADER BRANDING ---
                Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [Colors.teal.shade700, Colors.teal.shade500],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: Colors.teal.withOpacity(0.25),
                            blurRadius: 14,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                      child: Icon(
                        widget.isMonthlyReset
                            ? Icons.restart_alt_rounded
                            : Icons.calculate_rounded,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      pageTitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.teal.shade900,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pageSubtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

                // --- BANNER INFO RESET BULAN ---
                if (widget.isMonthlyReset)
                  Container(
                    margin: const EdgeInsets.only(bottom: 16),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.amber.shade50,
                      border: Border.all(color: Colors.amber.shade400),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.info_outline, color: Colors.amber.shade900),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text(
                            'Seluruh setoran & kewajiban bulan berjalan kembali ke 0%. Konfirmasi gaji pokok Anda untuk memulai.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                      ],
                    ),
                  ),

                // --- KARTU 1: USIA & STATUS KELUARGA ---
                _buildSectionCard(
                  icon: Icons.person_outline_rounded,
                  title: '1. Profil Usia & Keluarga',
                  children: [
                    const Text(
                      'Kelompok Usia',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: '18-25', label: Text('18–25 Thn')),
                        ButtonSegment(value: '26-40', label: Text('26–40 Thn')),
                        ButtonSegment(value: '41+', label: Text('41–Wafat')),
                      ],
                      selected: {_selectedAgeGroup},
                      onSelectionChanged: (newSelection) {
                        setState(() => _selectedAgeGroup = newSelection.first);
                      },
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Status Keluarga',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: Colors.black87,
                      ),
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'single', label: Text('Lajang')),
                        ButtonSegment(value: 'married', label: Text('Menikah')),
                        ButtonSegment(
                          value: 'married_with_kids',
                          label: Text('+ Anak'),
                        ),
                      ],
                      selected: {_selectedMaritalStatus},
                      onSelectionChanged: (newSelection) {
                        setState(
                          () => _selectedMaritalStatus = newSelection.first,
                        );
                      },
                    ),
                  ],
                ),

                // --- KARTU 2: INVESTASI & DANA PENSIUN ---
                _buildSectionCard(
                  icon: Icons.trending_up_rounded,
                  title: '2. Investasi & Dana Pensiun',
                  children: [
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Sudah Memiliki Investasi / Dana Pensiun?',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        _hasInvestment
                            ? 'Sudah punya (catat sumber dan nominal aset)'
                            : 'Belum punya (sistem menambah +5% porsi investasi)',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      value: _hasInvestment,
                      onChanged: (val) => setState(() => _hasInvestment = val),
                    ),
                    if (_hasInvestment) ...[
                      const SizedBox(height: 10),
                      TextField(
                        controller: _invSourceController,
                        decoration: _inputDecoration(
                          label: 'Sumber Investasi / Dana Pensiun',
                          hint: 'Contoh: Bibit Reksa Dana, Emas Antam, DPLK',
                          icon: Icons.account_balance_outlined,
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _invBalanceController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [ThousandsSeparatorInputFormatter()],
                        decoration: _inputDecoration(
                          label: 'Nominal Aset Investasi Saat Ini (Rp)',
                          hint: 'Contoh: 15.000.000',
                          icon: Icons.savings_outlined,
                        ),
                      ),
                    ],
                  ],
                ),

                // --- KARTU 3: GAJI POKOK BULAN INI ---
                _buildSectionCard(
                  icon: Icons.payments_outlined,
                  title: '3. Gaji Pokok Bulan Ini',
                  children: [
                    if (widget.isMonthlyReset && prevIncome > 0)
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          'Gunakan gaji sebelumnya (${CurrencyFormatter.formatRupiah(prevIncome)})',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: const Text(
                          'Matikan jika ada kenaikan/perubahan gaji',
                          style: TextStyle(fontSize: 12.5),
                        ),
                        value: _usePreviousIncome,
                        onChanged: (val) {
                          setState(() {
                            _usePreviousIncome = val;
                            _isDailyWorker = false;
                            if (val) {
                              _incomeController.text =
                                  CurrencyFormatter.formatNumber(prevIncome);
                            } else {
                              _incomeController.clear();
                            }
                          });
                        },
                      ),
                    CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      title: const Text(
                        'Pekerja Harian / UMKM / Ojol (Tanpa gaji pokok tetap)',
                        style: TextStyle(fontSize: 13.5),
                      ),
                      value: _isDailyWorker,
                      onChanged: (val) {
                        setState(() {
                          _isDailyWorker = val ?? false;
                          _usePreviousIncome = false;
                          if (_isDailyWorker) {
                            _incomeController.text = '0';
                          } else {
                            _incomeController.clear();
                          }
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _incomeController,
                      enabled: !_isDailyWorker && !_usePreviousIncome,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      decoration: _inputDecoration(
                        label: 'Gaji Pokok Bulan Ini (Rp)',
                        hint: 'Contoh: 6.000.000',
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      height: 50,
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(
                          backgroundColor: Colors.teal.shade700,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        onPressed: _generateRecommendation,
                        icon: const Icon(Icons.auto_graph_rounded),
                        label: const Text(
                          'Hitung Rekomendasi 5 Pos Utama',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),

                // --- KARTU 4: SLIDER PEMBAGIAN 5 POS (MUNCUL SETELAH DIHITUNG) ---
                if (_allocation != null)
                  _buildSectionCard(
                    icon: Icons.pie_chart_outline_rounded,
                    title: '4. Sesuaikan Persentase (Total 100%)',
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Expanded(
                            child: Text(
                              'Tunggakan & cicilan dipotong terpisah di Dashboard.',
                              style: TextStyle(
                                fontSize: 12.5,
                                color: Colors.black54,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Chip(
                            backgroundColor: _allocation!.isValid
                                ? Colors.teal.shade100
                                : Colors.red.shade100,
                            label: Text(
                              'Total: ${_allocation!.totalPct}%',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: _allocation!.isValid
                                    ? Colors.teal.shade900
                                    : Colors.red.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      _buildSliderTile(
                        title: 'Kebutuhan Primer (Pokok)',
                        pct: _allocation!.primaryPct,
                        amount: _allocation!.primaryAmount(_monthlyIncome),
                        color: Colors.blue,
                        onChanged: (val) => setState(
                          () => _allocation!.primaryPct = val.round(),
                        ),
                      ),
                      _buildSliderTile(
                        title: 'Kebutuhan Sekunder (Gaya Hidup)',
                        pct: _allocation!.secondaryPct,
                        amount: _allocation!.secondaryAmount(_monthlyIncome),
                        color: Colors.orange,
                        onChanged: (val) => setState(
                          () => _allocation!.secondaryPct = val.round(),
                        ),
                      ),
                      _buildSliderTile(
                        title: 'Tabungan',
                        pct: _allocation!.savingsPct,
                        amount: _allocation!.savingsAmount(_monthlyIncome),
                        color: Colors.teal,
                        onChanged: (val) => setState(
                          () => _allocation!.savingsPct = val.round(),
                        ),
                      ),
                      _buildSliderTile(
                        title: 'Dana Darurat',
                        pct: _allocation!.emergencyPct,
                        amount: _allocation!.emergencyAmount(_monthlyIncome),
                        color: Colors.indigo,
                        onChanged: (val) => setState(
                          () => _allocation!.emergencyPct = val.round(),
                        ),
                      ),
                      _buildSliderTile(
                        title: 'Investasi & Dana Pensiun',
                        pct: _allocation!.investmentPct,
                        amount: _allocation!.investmentAmount(_monthlyIncome),
                        color: Colors.purple,
                        onChanged: (val) => setState(
                          () => _allocation!.investmentPct = val.round(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (!_allocation!.isValid)
                        const Padding(
                          padding: EdgeInsets.only(bottom: 10),
                          child: Text(
                            '*Total persentase harus tepat 100% sebelum melanjutkan.',
                            style: TextStyle(color: Colors.red, fontSize: 13),
                          ),
                        ),
                      SizedBox(
                        height: 50,
                        child: FilledButton(
                          style: FilledButton.styleFrom(
                            backgroundColor: Colors.teal.shade700,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                          onPressed: (_allocation!.isValid && !_isSaving)
                              ? _saveOrProceed
                              : null,
                          child: _isSaving
                              ? const SizedBox(
                                  height: 22,
                                  width: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: Colors.white,
                                  ),
                                )
                              : Text(
                                  isLoggedIn
                                      ? 'Mulai Budget Bulan Ini (0%)'
                                      : 'Simpan & Lanjut Daftar / Masuk',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSliderTile({
    required String title,
    required int pct,
    required double amount,
    required Color color,
    required ValueChanged<double> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 4),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13.5,
                ),
              ),
              Text(
                '$pct% (${CurrencyFormatter.formatRupiah(amount)})',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: color,
                  fontSize: 13.5,
                ),
              ),
            ],
          ),
          Slider(
            value: pct.toDouble(),
            min: 0,
            max: 100,
            divisions: 100,
            activeColor: color,
            label: '$pct%',
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
