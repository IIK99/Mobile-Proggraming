import 'package:flutter/material.dart';

import '../../core/utils/budget_calculator.dart';
import '../../models/budget_models.dart';
import '../../services/supabase_service.dart';

class EditProfileScreen extends StatefulWidget {
  final BudgetProfile currentProfile;
  final double activeMonthlyDebt;

  const EditProfileScreen({
    super.key,
    required this.currentProfile,
    required this.activeMonthlyDebt,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late String _ageGroup;
  late String _maritalStatus;
  late bool _hasInvestment;
  late TextEditingController _incomeController;
  final _service = SupabaseService();
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _ageGroup = widget.currentProfile.ageGroup;
    _maritalStatus = widget.currentProfile.maritalStatus;
    _hasInvestment = widget.currentProfile.hasInvestment;
    _incomeController = TextEditingController(
      text: widget.currentProfile.monthlyIncome.toInt().toString(),
    );
  }

  Future<void> _saveChanges() async {
    final newIncome =
        double.tryParse(
          _incomeController.text.replaceAll(RegExp(r'[^0-9]'), ''),
        ) ??
        0;
    if (newIncome <= 0) return;

    setState(() => _isSaving = true);

    try {
      final updatedProfile = BudgetProfile(
        ageGroup: _ageGroup,
        maritalStatus: _maritalStatus,
        hasInvestment: _hasInvestment,
        monthlyIncome: newIncome,
      );

      // Hitung ulang persentase berdasarkan data profil terbaru & cicilan aktif
      final recalculatedAllocation =
          BudgetCalculator.calculateInitialAllocation(
            ageGroup: _ageGroup,
            maritalStatus: _maritalStatus,
            hasInvestment: _hasInvestment,
            monthlyIncome: newIncome,
            totalMonthlyDebtInstallment: widget.activeMonthlyDebt,
          );

      await _service.saveInitialBudgetData(
        profile: updatedProfile,
        allocation: recalculatedAllocation,
      );

      if (!mounted) return;
      Navigator.pop(context, true); // Kembali & trigger refresh Dashboard
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text('Gagal memperbarui profil: $e')));
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Update Profil Finansial')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Kelompok Usia',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: '18-25', label: Text('18–25')),
                ButtonSegment(value: '26-40', label: Text('26–40')),
                ButtonSegment(value: '41+', label: Text('41–Wafat')),
              ],
              selected: {_ageGroup},
              onSelectionChanged: (v) => setState(() => _ageGroup = v.first),
            ),
            const SizedBox(height: 16),
            const Text(
              'Status Pernikahan',
              style: TextStyle(fontWeight: FontWeight.bold),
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
            const SizedBox(height: 16),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Sudah Punya Investasi / Dana Pensiun?'),
              value: _hasInvestment,
              onChanged: (v) => setState(() => _hasInvestment = v),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _incomeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Pendapatan Bulanan Baru (Rp)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                onPressed: _isSaving ? null : _saveChanges,
                child: _isSaving
                    ? const CircularProgressIndicator(color: Colors.white)
                    : const Text('Simpan & Hitung Ulang Budget'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
