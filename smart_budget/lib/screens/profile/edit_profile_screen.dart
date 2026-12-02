import 'package:flutter/material.dart';

import '../../core/utils/budget_calculator.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/budget_models.dart';
import '../../services/supabase_service.dart';

class EditProfileScreen extends StatefulWidget {
  final BudgetProfile currentProfile;

  const EditProfileScreen({super.key, required this.currentProfile});

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late String _ageGroup;
  late String _maritalStatus;
  late bool _hasInvestment;
  bool _isDailyWorker = false;
  late TextEditingController _incomeController;
  late TextEditingController _invSourceController;
  late TextEditingController _invBalanceController;
  final _service = SupabaseService();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _ageGroup = widget.currentProfile.ageGroup;
    _maritalStatus = widget.currentProfile.maritalStatus;
    _hasInvestment = widget.currentProfile.hasInvestment;
    _isDailyWorker = widget.currentProfile.monthlyIncome == 0;
    _incomeController = TextEditingController(
      text: CurrencyFormatter.formatNumber(widget.currentProfile.monthlyIncome),
    );
    _invSourceController = TextEditingController(
      text: widget.currentProfile.investmentSource,
    );
    _invBalanceController = TextEditingController(
      text: widget.currentProfile.investmentBalance > 0
          ? CurrencyFormatter.formatNumber(
              widget.currentProfile.investmentBalance,
            )
          : '',
    );
  }

  Future<void> _saveChanges() async {
    final newIncome = CurrencyFormatter.parseRupiah(_incomeController.text);
    if (newIncome < 0) return;

    if (_hasInvestment && _invSourceController.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            'Isi sumber investasi / dana pensiun terlebih dahulu.',
          ),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    setState(() => _isSaving = true);

    try {
      final updatedProfile = BudgetProfile(
        ageGroup: _ageGroup,
        maritalStatus: _maritalStatus,
        hasInvestment: _hasInvestment,
        investmentSource: _invSourceController.text.trim(),
        investmentBalance: CurrencyFormatter.parseRupiah(
          _invBalanceController.text,
        ),
        monthlyIncome: newIncome,
      );

      final recalculatedAllocation =
          BudgetCalculator.calculateInitialAllocation(
            ageGroup: _ageGroup,
            maritalStatus: _maritalStatus,
            hasInvestment: _hasInvestment,
            monthlyIncome: newIncome,
          );

      await _service.saveInitialBudgetData(
        profile: updatedProfile,
        allocation: recalculatedAllocation,
      );

      if (!mounted) return;
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Gagal memperbarui profil: $e'),
          backgroundColor: Colors.red.shade700,
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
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
    return Scaffold(
      backgroundColor: Colors.teal.shade50.withOpacity(0.45),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.teal.shade900,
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
                      child: const Icon(
                        Icons.manage_accounts_rounded,
                        size: 36,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Update Profil Finansial',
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
                      'Perbarui usia, status, aset investasi, atau gaji pokok bulan ini',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 22),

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
                      selected: {_ageGroup},
                      onSelectionChanged: (v) =>
                          setState(() => _ageGroup = v.first),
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
                      selected: {_maritalStatus},
                      onSelectionChanged: (v) =>
                          setState(() => _maritalStatus = v.first),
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
                        'Sudah Punya Investasi / Dana Pensiun?',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: Text(
                        _hasInvestment
                            ? 'Sudah punya (perbarui sumber atau nominal aset)'
                            : 'Belum punya (sistem menambah +5% porsi investasi)',
                        style: const TextStyle(fontSize: 12.5),
                      ),
                      value: _hasInvestment,
                      onChanged: (v) => setState(() => _hasInvestment = v),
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
                      enabled: !_isDailyWorker,
                      keyboardType: TextInputType.number,
                      inputFormatters: [ThousandsSeparatorInputFormatter()],
                      decoration: _inputDecoration(
                        label: 'Gaji Pokok Bulan Ini (Rp)',
                        hint: 'Contoh: 6.000.000',
                        icon: Icons.account_balance_wallet_outlined,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '*Menyimpan perubahan akan menghitung ulang persentase rekomendasi 5 pos untuk bulan berjalan.',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),

                // --- TOMBOL SIMPAN ---
                SizedBox(
                  height: 50,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.teal.shade700,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    onPressed: _isSaving ? null : _saveChanges,
                    icon: _isSaving
                        ? const SizedBox.shrink()
                        : const Icon(Icons.check_circle_outline),
                    label: _isSaving
                        ? const SizedBox(
                            height: 22,
                            width: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Simpan & Hitung Ulang Budget',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
