import '../../models/budget_models.dart';

class BudgetCalculator {
  /// Menghitung rekomendasi persentase awal berdasarkan profil demografis & cicilan bulanan
  static BudgetAllocation calculateInitialAllocation({
    required String ageGroup,
    required String maritalStatus,
    required bool hasInvestment,
    required double monthlyIncome,
    double totalMonthlyDebtInstallment = 0, // Total cicilan/tunggakan per bulan
  }) {
    int primary = 50;
    int secondary = 20;
    int savings = 15;
    int investment = 15;

    // 1. Aturan Dasar Berdasarkan Usia & Status Pernikahan
    if (ageGroup == '18-25') {
      if (maritalStatus == 'single') {
        primary = 45;
        secondary = 25;
        savings = 15;
        investment = 15;
      } else {
        primary = 55;
        secondary = 15;
        savings = 15;
        investment = 15;
      }
    } else if (ageGroup == '26-40') {
      if (maritalStatus == 'single') {
        primary = 45;
        secondary = 20;
        savings = 15;
        investment = 20;
      } else if (maritalStatus == 'married') {
        primary = 55;
        secondary = 15;
        savings = 15;
        investment = 15;
      } else {
        // married_with_kids
        primary = 60;
        secondary = 10;
        savings = 15;
        investment = 15;
      }
    } else {
      // Usia 41+ (Fokus Dana Pensiun & Kesehatan)
      primary = 50;
      secondary = 10;
      savings = 15;
      investment = 25;
    }

    // 2. Modifier: Jika belum punya investasi/dana pensiun, alihkan 5% dari Sekunder ke Investasi
    if (!hasInvestment && secondary >= 10) {
      secondary -= 5;
      investment += 5;
    }

    // 3. Modifier: Jika pendapatan di bawah batas aman (misal < Rp 4.000.000), utamakan Primer
    if (monthlyIncome > 0 && monthlyIncome < 4000000) {
      int shift = secondary > 5 ? 5 : secondary;
      secondary -= shift;
      primary += shift;
    }

    // 4. Penyesuaian Otomatis untuk Utang / Tunggakan Bulanan
    int debtPct = 0;
    bool isDebtCritical = false;

    if (monthlyIncome > 0 && totalMonthlyDebtInstallment > 0) {
      debtPct = ((totalMonthlyDebtInstallment / monthlyIncome) * 100).round();
      if (debtPct > 30) {
        isDebtCritical = true; // Peringatan rasio utang tidak sehat (>30%)
      }
      if (debtPct > 60) {
        debtPct = 60; // Batas maksimal agar masih ada sisa kebutuhan pokok
      }

      // Potong alokasi lain untuk menutup porsi cicilan/tunggakan
      // Urutan pemotongan: Sekunder -> Investasi -> Tabungan -> Primer
      int remainingToCut = debtPct;

      int cutSecondary = remainingToCut <= secondary
          ? remainingToCut
          : secondary;
      secondary -= cutSecondary;
      remainingToCut -= cutSecondary;

      if (remainingToCut > 0) {
        int cutInvestment = remainingToCut <= (investment - 5)
            ? remainingToCut
            : (investment - 5).clamp(0, investment);
        investment -= cutInvestment;
        remainingToCut -= cutInvestment;
      }

      if (remainingToCut > 0) {
        int cutSavings = remainingToCut <= (savings - 5)
            ? remainingToCut
            : (savings - 5).clamp(0, savings);
        savings -= cutSavings;
        remainingToCut -= cutSavings;
      }

      if (remainingToCut > 0) {
        primary = (primary - remainingToCut).clamp(20, primary);
      }
    }

    // 5. Pastikan total selalu tepat 100% (koreksi pembulatan)
    int currentTotal = primary + secondary + debtPct + savings + investment;
    if (currentTotal != 100) {
      primary += (100 - currentTotal);
    }

    return BudgetAllocation(
      primaryPct: primary,
      secondaryPct: secondary,
      debtPct: debtPct,
      savingsPct: savings,
      investmentPct: investment,
      isDebtCritical: isDebtCritical,
    );
  }
}
