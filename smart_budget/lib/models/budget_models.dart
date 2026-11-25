class BudgetProfile {
  final String? id;
  final String? userId;
  final String ageGroup; // '18-25', '26-40', '41+'
  final String maritalStatus; // 'single', 'married', 'married_with_kids'
  final bool hasInvestment;
  final double monthlyIncome;

  BudgetProfile({
    this.id,
    this.userId,
    required this.ageGroup,
    required this.maritalStatus,
    required this.hasInvestment,
    required this.monthlyIncome,
  });

  factory BudgetProfile.fromJson(Map<String, dynamic> json) {
    return BudgetProfile(
      id: json['id'],
      userId: json['user_id'],
      ageGroup: json['age_group'],
      maritalStatus: json['marital_status'],
      hasInvestment: json['has_investment'] ?? false,
      monthlyIncome: (json['monthly_income'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson(String uid) {
    return {
      'user_id': uid,
      'age_group': ageGroup,
      'marital_status': maritalStatus,
      'has_investment': hasInvestment,
      'monthly_income': monthlyIncome,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }
}

class BudgetAllocation {
  int primaryPct; // Kebutuhan Primer
  int secondaryPct; // Kebutuhan Sekunder (Gaya Hidup)
  int debtPct; // Cicilan Utang / Tunggakan
  int savingsPct; // Tabungan / Dana Darurat
  int investmentPct; // Investasi / Dana Pensiun
  final bool isDebtCritical; // True jika cicilan > 30% pendapatan

  BudgetAllocation({
    required this.primaryPct,
    required this.secondaryPct,
    required this.debtPct,
    required this.savingsPct,
    required this.investmentPct,
    this.isDebtCritical = false,
  });

  int get totalPct =>
      primaryPct + secondaryPct + debtPct + savingsPct + investmentPct;

  bool get isValid => totalPct == 100;

  // Hitung nominal Rupiah berdasarkan pendapatan bulanan
  double primaryAmount(double income) => income * (primaryPct / 100);
  double secondaryAmount(double income) => income * (secondaryPct / 100);
  double debtAmount(double income) => income * (debtPct / 100);
  double savingsAmount(double income) => income * (savingsPct / 100);
  double investmentAmount(double income) => income * (investmentPct / 100);

  factory BudgetAllocation.fromJson(Map<String, dynamic> json) {
    return BudgetAllocation(
      primaryPct: json['primary_pct'],
      secondaryPct: json['secondary_pct'],
      debtPct: json['debt_pct'] ?? 0,
      savingsPct: json['savings_pct'],
      investmentPct: json['investment_pct'],
      isDebtCritical: (json['debt_pct'] ?? 0) > 30,
    );
  }

  Map<String, dynamic> toJson(String uid, String monthYear) {
    return {
      'user_id': uid,
      'month_year': monthYear,
      'primary_pct': primaryPct,
      'secondary_pct': secondaryPct,
      'debt_pct': debtPct,
      'savings_pct': savingsPct,
      'investment_pct': investmentPct,
    };
  }
}

class DebtReceivable {
  final String? id;
  final String
  type; // 'debt' (Utang), 'arrears' (Tunggakan), 'receivable' (Piutang)
  final String personOrInstitution;
  final double totalAmount;
  final double remainingAmount;
  final double monthlyInstallment;
  final DateTime? dueDate;
  final String status; // 'active', 'paid_off'

  DebtReceivable({
    this.id,
    required this.type,
    required this.personOrInstitution,
    required this.totalAmount,
    required this.remainingAmount,
    this.monthlyInstallment = 0,
    this.dueDate,
    this.status = 'active',
  });

  factory DebtReceivable.fromJson(Map<String, dynamic> json) {
    return DebtReceivable(
      id: json['id'],
      type: json['type'],
      personOrInstitution: json['person_or_institution'],
      totalAmount: (json['total_amount'] as num).toDouble(),
      remainingAmount: (json['remaining_amount'] as num).toDouble(),
      monthlyInstallment: (json['monthly_installment'] as num? ?? 0).toDouble(),
      dueDate: json['due_date'] != null
          ? DateTime.parse(json['due_date'])
          : null,
      status: json['status'] ?? 'active',
    );
  }

  Map<String, dynamic> toJson(String uid) {
    return {
      'user_id': uid,
      'type': type,
      'person_or_institution': personOrInstitution,
      'total_amount': totalAmount,
      'remaining_amount': remainingAmount,
      'monthly_installment': monthlyInstallment,
      'due_date': dueDate?.toIso8601String().split('T').first,
      'status': status,
    };
  }
}

class IncomeEntry {
  final String? id;
  final String sourceType; // 'daily_income', 'sidejob', 'freelance', 'bonus'
  final double amount;
  final String note;
  final DateTime incomeDate;

  IncomeEntry({
    this.id,
    required this.sourceType,
    required this.amount,
    required this.note,
    required this.incomeDate,
  });

  factory IncomeEntry.fromJson(Map<String, dynamic> json) {
    return IncomeEntry(
      id: json['id'],
      sourceType: json['source_type'],
      amount: (json['amount'] as num).toDouble(),
      note: json['note'] ?? '',
      incomeDate: DateTime.parse(json['income_date']),
    );
  }

  Map<String, dynamic> toJson(String uid) {
    return {
      'user_id': uid,
      'source_type': sourceType,
      'amount': amount,
      'note': note,
      'income_date': incomeDate.toIso8601String().split('T').first,
    };
  }
}
