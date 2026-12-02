import '../../models/budget_models.dart';

class BudgetCalculator {
  static BudgetAllocation calculateInitialAllocation({
    required String ageGroup,
    required String maritalStatus,
    required bool hasInvestment,
    required double monthlyIncome,
  }) {
    int primary = 45;
    int secondary = 15;
    int savings = 15;
    int emergency = 10;
    int investment = 15;

    if (ageGroup == '18-25') {
      if (maritalStatus == 'single') {
        primary = 40;
        secondary = 20;
        savings = 15;
        emergency = 10;
        investment = 15;
      } else {
        primary = 50;
        secondary = 10;
        savings = 15;
        emergency = 15;
        investment = 10;
      }
    } else if (ageGroup == '26-40') {
      if (maritalStatus == 'single') {
        primary = 40;
        secondary = 15;
        savings = 15;
        emergency = 10;
        investment = 20;
      } else if (maritalStatus == 'married') {
        primary = 50;
        secondary = 10;
        savings = 15;
        emergency = 15;
        investment = 10;
      } else {
        primary = 55;
        secondary = 10;
        savings = 10;
        emergency = 15;
        investment = 10;
      }
    } else {
      primary = 45;
      secondary = 10;
      savings = 15;
      emergency = 10;
      investment = 20;
    }

    if (!hasInvestment && secondary >= 10) {
      secondary -= 5;
      investment += 5;
    }

    if (monthlyIncome > 0 && monthlyIncome < 4000000 && secondary >= 10) {
      secondary -= 5;
      primary += 5;
    }

    return BudgetAllocation(
      monthlyIncome: monthlyIncome,
      primaryPct: primary,
      secondaryPct: secondary,
      savingsPct: savings,
      emergencyPct: emergency,
      investmentPct: investment,
    );
  }
}
