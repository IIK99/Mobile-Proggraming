class BudgetProfile {
  final String? id;
  final String? userId;
  final String ageGroup;
  final String maritalStatus;
  final bool hasInvestment;
  final String investmentSource;
  final double investmentBalance;
  final double monthlyIncome;

  BudgetProfile({
    this.id,
    this.userId,
    required this.ageGroup,
    required this.maritalStatus,
    required this.hasInvestment,
    this.investmentSource = '',
    this.investmentBalance = 0,
    required this.monthlyIncome,
  });

  factory BudgetProfile.fromJson(Map<String, dynamic> json) {
    return BudgetProfile(
      id: json['id'],
      userId: json['user_id'],
      ageGroup: json['age_group'],
      maritalStatus: json['marital_status'],
      hasInvestment: json['has_investment'] ?? false,
      investmentSource: json['investment_source'] ?? '',
      investmentBalance: (json['investment_balance'] as num? ?? 0).toDouble(),
      monthlyIncome: (json['monthly_income'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson(String uid) {
    return {
      'user_id': uid,
      'age_group': ageGroup,
      'marital_status': maritalStatus,
      'has_investment': hasInvestment,
      'investment_source': hasInvestment ? investmentSource : '',
      'investment_balance': hasInvestment ? investmentBalance : 0,
      'monthly_income': monthlyIncome,
      'updated_at': DateTime.now().toIso8601String(),
    };
  }
}

class BudgetAllocation {
  double monthlyIncome;
  int primaryPct; // Kebutuhan Primer
  int secondaryPct; // Kebutuhan Sekunder
  int savingsPct; // Tabungan
  int emergencyPct; // Dana Darurat
  int investmentPct; // Investasi & Dana Pensiun

  BudgetAllocation({
    this.monthlyIncome = 0,
    required this.primaryPct,
    required this.secondaryPct,
    required this.savingsPct,
    required this.emergencyPct,
    required this.investmentPct,
  });

  int get totalPct =>
      primaryPct + secondaryPct + savingsPct + emergencyPct + investmentPct;

  bool get isValid => totalPct == 100;

  double primaryAmount(double netIncome) =>
      netIncome > 0 ? netIncome * (primaryPct / 100) : 0;
  double secondaryAmount(double netIncome) =>
      netIncome > 0 ? netIncome * (secondaryPct / 100) : 0;
  double savingsAmount(double netIncome) =>
      netIncome > 0 ? netIncome * (savingsPct / 100) : 0;
  double emergencyAmount(double netIncome) =>
      netIncome > 0 ? netIncome * (emergencyPct / 100) : 0;
  double investmentAmount(double netIncome) =>
      netIncome > 0 ? netIncome * (investmentPct / 100) : 0;

  factory BudgetAllocation.fromJson(Map<String, dynamic> json) {
    return BudgetAllocation(
      monthlyIncome: (json['monthly_income'] as num? ?? 0).toDouble(),
      primaryPct: json['primary_pct'],
      secondaryPct: json['secondary_pct'],
      savingsPct: json['savings_pct'],
      emergencyPct: json['emergency_pct'] ?? 10,
      investmentPct: json['investment_pct'],
    );
  }

  Map<String, dynamic> toJson(String uid, String monthYear) {
    return {
      'user_id': uid,
      'month_year': monthYear,
      'monthly_income': monthlyIncome,
      'primary_pct': primaryPct,
      'secondary_pct': secondaryPct,
      'debt_pct': 0,
      'savings_pct': savingsPct,
      'emergency_pct': emergencyPct,
      'investment_pct': investmentPct,
    };
  }
}

class DebtReceivable {
  final String? id;
  final String type; // Hanya 'arrears' (Tunggakan Wajib) atau 'debt' (Cicilan)
  final String personOrInstitution;
  final double totalAmount;
  final double remainingAmount;
  final double monthlyInstallment;
  final DateTime? dueDate;
  final String status;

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
  final String sourceType;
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
