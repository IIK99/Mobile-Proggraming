import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/budget_models.dart';

class SupabaseService {
  final SupabaseClient _client = Supabase.instance.client;

  User? get currentUser => _client.auth.currentUser;

  String get currentMonthYear {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}';
  }

  // --- 1. AUTHENTICATION ---
  Future<AuthResponse> signUp(String email, String password) async {
    return await _client.auth.signUp(email: email, password: password);
  }

  Future<AuthResponse> signIn(String email, String password) async {
    return await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );
  }

  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  // --- 2. PROFIL & ALOKASI BUDGET ---
  Future<void> saveInitialBudgetData({
    required BudgetProfile profile,
    required BudgetAllocation allocation,
  }) async {
    final uid = currentUser!.id;
    await _client.from('budget_profiles').upsert(profile.toJson(uid));
    await _client
        .from('budget_allocations')
        .upsert(allocation.toJson(uid, currentMonthYear));
  }

  Future<BudgetProfile?> getProfile() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    final res = await _client
        .from('budget_profiles')
        .select()
        .eq('user_id', uid)
        .maybeSingle();
    return res != null ? BudgetProfile.fromJson(res) : null;
  }

  Future<BudgetAllocation?> getCurrentAllocation() async {
    final uid = currentUser?.id;
    if (uid == null) return null;
    final res = await _client
        .from('budget_allocations')
        .select()
        .eq('user_id', uid)
        .eq('month_year', currentMonthYear)
        .maybeSingle();
    return res != null ? BudgetAllocation.fromJson(res) : null;
  }

  // --- 3. TRANSAKSI HARIAN ---
  Future<void> addTransaction({
    required String category,
    required double amount,
    required String note,
  }) async {
    final uid = currentUser!.id;
    await _client.from('transactions').insert({
      'user_id': uid,
      'category': category,
      'amount': amount,
      'note': note,
      'transaction_date': DateTime.now().toIso8601String(),
    });
  }

  Future<Map<String, double>> getMonthlySpentByCategory() async {
    final uid = currentUser!.id;
    final now = DateTime.now();
    final startOfMonth = DateTime(now.year, now.month, 1).toIso8601String();

    final res = await _client
        .from('transactions')
        .select('category, amount')
        .eq('user_id', uid)
        .gte('transaction_date', startOfMonth);

    final Map<String, double> totals = {
      'primary': 0,
      'secondary': 0,
      'debt': 0,
      'savings': 0,
      'investment': 0,
    };

    for (final row in res) {
      final cat = row['category'] as String;
      final amt = (row['amount'] as num).toDouble();
      totals[cat] = (totals[cat] ?? 0) + amt;
    }
    return totals;
  }

  // --- 4. UTANG, TUNGGAKAN & PIUTANG ---
  Future<List<DebtReceivable>> getActiveDebtsReceivables() async {
    final uid = currentUser!.id;
    final res = await _client
        .from('debts_receivables')
        .select()
        .eq('user_id', uid)
        .eq('status', 'active')
        .order('due_date', ascending: true);

    return (res as List).map((e) => DebtReceivable.fromJson(e)).toList();
  }

  Future<void> addDebtReceivable(DebtReceivable item) async {
    final uid = currentUser!.id;
    await _client.from('debts_receivables').insert(item.toJson(uid));
  }

  Future<void> payDebtReceivable({
    required DebtReceivable item,
    required double paymentAmount,
  }) async {
    final newRemaining = (item.remainingAmount - paymentAmount).clamp(
      0,
      item.totalAmount,
    );
    final newStatus = newRemaining <= 0 ? 'paid_off' : 'active';

    await _client
        .from('debts_receivables')
        .update({'remaining_amount': newRemaining, 'status': newStatus})
        .eq('id', item.id!);

    if (item.type == 'debt' || item.type == 'arrears') {
      await addTransaction(
        category: 'debt',
        amount: paymentAmount,
        note:
            'Bayar ${item.type == 'debt' ? 'Cicilan' : 'Tunggakan'}: ${item.personOrInstitution}',
      );
    }
  }

  // --- 5. PEMASUKAN HARIAN, SIDEJOB & FREELANCE ---
  Future<void> addIncomeEntry(IncomeEntry entry) async {
    final uid = currentUser!.id;
    await _client.from('incomes').insert(entry.toJson(uid));
  }

  Future<double> getMonthlyExtraIncome() async {
    final uid = currentUser!.id;
    final now = DateTime.now();
    final startOfMonth = DateTime(
      now.year,
      now.month,
      1,
    ).toIso8601String().split('T').first;

    final res = await _client
        .from('incomes')
        .select('amount')
        .eq('user_id', uid)
        .gte('income_date', startOfMonth);

    double total = 0;
    for (final row in res) {
      total += (row['amount'] as num).toDouble();
    }
    return total;
  }

  Future<List<IncomeEntry>> getRecentIncomes() async {
    final uid = currentUser!.id;
    final res = await _client
        .from('incomes')
        .select()
        .eq('user_id', uid)
        .order('income_date', ascending: false)
        .limit(10);

    return (res as List).map((e) => IncomeEntry.fromJson(e)).toList();
  }
}
