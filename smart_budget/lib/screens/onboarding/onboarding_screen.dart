import 'package:flutter/material.dart';

import '../../core/utils/budget_calculator.dart';
import '../../core/utils/currency_formatter.dart';
import '../../models/budget_models.dart';
import '../auth/auth_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  // Step 1-3 State (Input Profil Pra-Login)
  String _selectedAgeGroup = '18-25';
  String _selectedMaritalStatus = 'single';
  bool _hasInvestment = false;

  final TextEditingController _incomeController = TextEditingController();
  final TextEditingController _debtController = TextEditingController();

  // State Hasil & Slider Kustomisasi
  BudgetAllocation? _allocation;
  double _monthlyIncome = 0;

  void _generateRecommendation() {
    final income =
        double.tryParse(
          _incomeController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    final debt =
        double.tryParse(
          _debtController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;

    if (income <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Masukkan nominal pendapatan bulanan terlebih dahulu.'),
          backgroundColor: Colors.red,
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
        totalMonthlyDebtInstallment: debt,
      );
    });
  }

  void _proceedToAuth() {
    if (_allocation == null || !_allocation!.isValid) return;

    final draftProfile = BudgetProfile(
      ageGroup: _selectedAgeGroup,
      maritalStatus: _selectedMaritalStatus,
      hasInvestment: _hasInvestment,
      monthlyIncome: _monthlyIncome,
    );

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

  @override
  void dispose() {
    _incomeController.dispose();
    _debtController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Simulasi Smart Budget'),
        centerTitle: true,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AuthScreen()),
              );
            },
            child: const Text('Masuk'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // --- BAGIAN 1: KELOMPOK USIA ---
            const Text(
              '1. Kelompok Usia Anda',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
            const SizedBox(height: 20),

            // --- BAGIAN 2: STATUS PERNIKAHAN ---
            const Text(
              '2. Status Keluarga',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'single', label: Text('Lajang')),
                ButtonSegment(value: 'married', label: Text('Menikah')),
                ButtonSegment(
                  value: 'married_with_kids',
                  label: Text('Menikah + Anak'),
                ),
              ],
              selected: {_selectedMaritalStatus},
              onSelectionChanged: (newSelection) {
                setState(() => _selectedMaritalStatus = newSelection.first);
              },
            ),
            const SizedBox(height: 20),

            // --- BAGIAN 3: INVESTASI & DANA PENSIUN ---
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text(
                '3. Sudah Memiliki Investasi / Dana Pensiun?',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              subtitle: Text(
                _hasInvestment
                    ? 'Sudah punya (porsi investasi standar)'
                    : 'Belum punya (sistem akan menambah +5% porsi investasi)',
              ),
              value: _hasInvestment,
              onChanged: (val) => setState(() => _hasInvestment = val),
            ),
            const SizedBox(height: 16),

            // --- BAGIAN 4: PENDAPATAN & CICILAN BULANAN ---
            const Text(
              '4. Pendapatan & Kewajiban Bulanan',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _incomeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Pendapatan Bulanan (Rp)',
                hintText: 'Contoh: 6000000',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.account_balance_wallet),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _debtController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Total Cicilan / Tunggakan per Bulan (Opsional)',
                hintText: 'Contoh: 1000000 (Isi 0 jika tidak ada)',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.credit_card_off),
              ),
            ),
            const SizedBox(height: 16),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton.icon(
                onPressed: _generateRecommendation,
                icon: const Icon(Icons.calculate),
                label: const Text('Hitung & Atur Persentase Budget'),
              ),
            ),

            // --- BAGIAN 5: HASIL & SLIDER KUSTOMISASI LANGSUNG ---
            if (_allocation != null) ...[
              const Divider(height: 40),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Atur Persentase Budget',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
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
              if (_allocation!.isDebtCritical)
                Container(
                  margin: const EdgeInsets.only(top: 8, bottom: 12),
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: Colors.red.shade50,
                    border: Border.all(color: Colors.red),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.warning_amber_rounded, color: Colors.red),
                      SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Peringatan: Cicilan/tunggakan Anda melebihi batas aman 30% pendapatan. Gaya hidup (Sekunder) otomatis ditekan.',
                          style: TextStyle(color: Colors.red, fontSize: 13),
                        ),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 8),
              _buildSliderTile(
                title: 'Kebutuhan Primer (Pokok)',
                pct: _allocation!.primaryPct,
                amount: _allocation!.primaryAmount(_monthlyIncome),
                color: Colors.blue,
                onChanged: (val) =>
                    setState(() => _allocation!.primaryPct = val.round()),
              ),
              _buildSliderTile(
                title: 'Kebutuhan Sekunder (Gaya Hidup)',
                pct: _allocation!.secondaryPct,
                amount: _allocation!.secondaryAmount(_monthlyIncome),
                color: Colors.orange,
                onChanged: (val) =>
                    setState(() => _allocation!.secondaryPct = val.round()),
              ),
              _buildSliderTile(
                title: 'Utang / Tunggakan Bulanan',
                pct: _allocation!.debtPct,
                amount: _allocation!.debtAmount(_monthlyIncome),
                color: Colors.red,
                onChanged: (val) =>
                    setState(() => _allocation!.debtPct = val.round()),
              ),
              _buildSliderTile(
                title: 'Tabungan & Dana Darurat',
                pct: _allocation!.savingsPct,
                amount: _allocation!.savingsAmount(_monthlyIncome),
                color: Colors.teal,
                onChanged: (val) =>
                    setState(() => _allocation!.savingsPct = val.round()),
              ),
              _buildSliderTile(
                title: 'Investasi & Dana Pensiun',
                pct: _allocation!.investmentPct,
                amount: _allocation!.investmentAmount(_monthlyIncome),
                color: Colors.purple,
                onChanged: (val) =>
                    setState(() => _allocation!.investmentPct = val.round()),
              ),
              const SizedBox(height: 16),
              if (!_allocation!.isValid)
                const Padding(
                  padding: EdgeInsets.only(bottom: 8),
                  child: Text(
                    '*Total persentase harus tepat 100% sebelum melanjutkan.',
                    style: TextStyle(color: Colors.red, fontSize: 13),
                  ),
                ),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: FilledButton(
                  onPressed: _allocation!.isValid ? _proceedToAuth : null,
                  child: const Text('Simpan & Lanjut Login / Daftar'),
                ),
              ),
            ],
          ],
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
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 4),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                Text(
                  '$pct% (${CurrencyFormatter.formatRupiah(amount)})',
                  style: TextStyle(fontWeight: FontWeight.bold, color: color),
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
      ),
    );
  }
}
