import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  // 1. CARA AMAN AMBIL USER (Biar gak error null saat tombol ditekan)
  User? get user => FirebaseAuth.instance.currentUser;

  String get uid {
    if (user == null) throw Exception("User belum login!");
    return user!.uid;
  }

  // ==========================================================
  // HELPER: HITUNG SALDO REALTIME
  // ==========================================================
  Future<double> getCurrentBalance() async {
    final snapshot = await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('transactions')
        .get();
    
    double totalPemasukan = 0;
    double totalPengeluaran = 0;

    for (var doc in snapshot.docs) {
      final trx = doc.data();
      if (trx['type'] == 'pemasukan') {
        totalPemasukan += (trx['amount'] as num).toDouble();
      } else {
        totalPengeluaran += (trx['amount'] as num).toDouble();
      }
    }
    return totalPemasukan - totalPengeluaran;
  }

  // ==========================================================
  // 1. TRANSAKSI (CRUD)
  // ==========================================================
  Future<void> addTransaction({
    required String type,
    required int amount,
    required String category,
    required String walletName,
    required String note,
    required DateTime date,
  }) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('transactions') 
        .add({
      'type': type,
      'amount': amount,
      'category': category,
      'wallet_name': walletName,
      'note': note,
      'date': Timestamp.fromDate(date),
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getTransactions() {
    if (user == null) return const Stream.empty();

    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('transactions')
        // --- PERBAIKAN DI SINI: ORDERBY SAYA MATIKAN DULU BIAR DATA MUNCUL ---
        // .orderBy('date', descending: true) 
        .snapshots();
  }

  Future<void> updateTransaction({
    required String docId,
    required String type,
    required int amount,
    required String category,
    required String walletName,
    required String note,
    required DateTime date,
  }) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('transactions')
        .doc(docId)
        .update({
      'type': type,
      'amount': amount,
      'category': category,
      'wallet_name': walletName,
      'note': note,
      'date': Timestamp.fromDate(date),
    });
  }

  Future<void> deleteTransaction(String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('transactions')
        .doc(docId)
        .delete();
  }

  // ==========================================================
  // 2. WALLETS (DOMPET)
  // ==========================================================
  Future<void> addWallet({required String name}) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('wallets')
        .add({
      'name': name,
      'type': 'custom',
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getWallets() {
    if (user == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('wallets')
        // Wallets biasanya datanya sedikit, jadi orderBy jarang error, tapi kalau mau aman matikan juga boleh
        .orderBy('created_at', descending: false)
        .snapshots();
  }

  Future<void> updateWallet({required String docId, required String name}) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('wallets')
        .doc(docId)
        .update({
      'name': name,
    });
  }

  Future<void> deleteWallet(String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('wallets')
        .doc(docId)
        .delete();
  }

  // ==========================================================
  // 3. GOALS (TARGET TABUNGAN)
  // ==========================================================
  Future<void> addGoal({
    required String title,
    required int targetAmount,
    required int durationMonths,
  }) async {
    int monthlySaving = (targetAmount / durationMonths).ceil();
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('goals')
        .add({
      'title': title,
      'target_amount': targetAmount,
      'duration_months': durationMonths,
      'monthly_saving': monthlySaving,
      'current_amount': 0,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Future<void> depositToGoal(String goalId, String goalTitle, int amountToSave, int currentAmountGoal) async {
    double currentBalance = await getCurrentBalance();
    if (amountToSave > currentBalance) {
      throw Exception("Saldo utama tidak cukup!");
    }

    final db = FirebaseFirestore.instance;
    final batch = db.batch();

    var goalRef = db.collection('users').doc(uid).collection('goals').doc(goalId);
    batch.update(goalRef, {
      'current_amount': currentAmountGoal + amountToSave
    });

    var trxRef = db.collection('users').doc(uid).collection('transactions').doc();
    batch.set(trxRef, {
      'type': 'pengeluaran',
      'amount': amountToSave,
      'category': 'Tabungan',
      'wallet_name': 'Tunai', 
      'note': 'Setor ke target: $goalTitle',
      'date': Timestamp.now(),
      'created_at': FieldValue.serverTimestamp(),
    });

    await batch.commit();
  }

  Stream<QuerySnapshot> getGoals() {
    if (user == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('goals')
        .orderBy('created_at', descending: true)
        .snapshots();
  }

  Future<void> deleteGoal(String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('goals')
        .doc(docId)
        .delete();
  }

  // ==========================================================
  // 4. CATEGORIES (KATEGORI)
  // ==========================================================
  Future<void> addCategory({required String name}) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .add({
      'name': name,
      'created_at': FieldValue.serverTimestamp(),
    });
  }

  Stream<QuerySnapshot> getCategories() {
    if (user == null) return const Stream.empty();
    return FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        // --- PERBAIKAN: ORDERBY DIMATIKAN BIAR KATEGORI MUNCUL ---
        // .orderBy('name', descending: false) 
        .snapshots();
  }

  Future<void> updateCategory({required String docId, required String name}) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .doc(docId)
        .update({
      'name': name,
    });
  }

  Future<void> deleteCategory(String docId) async {
    await FirebaseFirestore.instance
        .collection('users')
        .doc(uid)
        .collection('categories')
        .doc(docId)
        .delete();
  }
}