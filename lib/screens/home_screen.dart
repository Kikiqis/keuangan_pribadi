import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'stats_screen.dart'; 
import 'goals_screen.dart';
import 'wallets_screen.dart'; 
import 'categories_screen.dart'; 

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final List<Widget> _pages = [const DashboardTab(), const StatsScreen(), const GoalsScreen()];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.account_balance_wallet), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.pie_chart), label: 'Statistik'),
          BottomNavigationBarItem(icon: Icon(Icons.flag), label: 'Target'),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.blue[800],
        unselectedItemColor: Colors.grey,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});
  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  final FirestoreService _firestoreService = FirestoreService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final formatCurrency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);
  final formatDate = DateFormat('dd MMM yyyy, HH:mm');
  
  // --- STATE UNTUK FILTER ---
  DateTimeRange? _selectedDateRange; 
  String _filterLabel = "Bulan Ini"; 
  
  @override
  void initState() {
    super.initState();
    // Default Filter: Bulan Ini
    DateTime now = DateTime.now();
    DateTime start = DateTime(now.year, now.month, 1);
    DateTime end = DateTime(now.year, now.month + 1, 0, 23, 59, 59);
    _selectedDateRange = DateTimeRange(start: start, end: end);
  }

  String capitalize(String s) => s.isNotEmpty ? '${s[0].toUpperCase()}${s.substring(1)}' : '';

  // FUNGSI GANTI FILTER
  void _showFilterDialog() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Wrap(
          children: [
            Padding(
              padding: const EdgeInsets.all(15.0),
              child: Text("Pilih Laporan", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: Colors.blue[800])),
            ),
            ListTile(
              leading: const Icon(Icons.calendar_today),
              title: const Text("Bulan Ini"),
              onTap: () {
                DateTime now = DateTime.now();
                setState(() {
                  _selectedDateRange = DateTimeRange(start: DateTime(now.year, now.month, 1), end: DateTime(now.year, now.month + 1, 0, 23, 59, 59));
                  _filterLabel = "Bulan Ini";
                });
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.history),
              title: const Text("Bulan Lalu"),
              onTap: () {
                DateTime now = DateTime.now();
                setState(() {
                  _selectedDateRange = DateTimeRange(start: DateTime(now.year, now.month - 1, 1), end: DateTime(now.year, now.month, 0, 23, 59, 59));
                  _filterLabel = "Bulan Lalu";
                });
                Navigator.pop(ctx);
              },
            ),
            ListTile(
              leading: const Icon(Icons.date_range),
              title: const Text("Pilih Tanggal (Custom)"),
              onTap: () async {
                Navigator.pop(ctx);
                final picked = await showDateRangePicker(
                  context: context,
                  firstDate: DateTime(2020),
                  lastDate: DateTime(2100),
                  initialDateRange: _selectedDateRange,
                );
                if (picked != null) {
                  setState(() {
                    _selectedDateRange = picked;
                    _filterLabel = "${DateFormat('dd/MM').format(picked.start)} - ${DateFormat('dd/MM').format(picked.end)}";
                  });
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.list_alt),
              title: const Text("Tampilkan Semua Data"),
              onTap: () {
                setState(() {
                  _selectedDateRange = null; 
                  _filterLabel = "Semua Riwayat";
                });
                Navigator.pop(ctx);
              },
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    User? user = _auth.currentUser;
    return Scaffold(
      backgroundColor: Colors.grey[100],
      appBar: AppBar(
        title: const Text("Dompet Pintar"),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(icon: const Icon(Icons.category), tooltip: 'Kelola Kategori', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CategoriesScreen()))),
          IconButton(icon: const Icon(Icons.wallet), tooltip: 'Kelola Dompet', onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const WalletsScreen()))),
          IconButton(icon: const Icon(Icons.logout), onPressed: () async => await AuthService().signOut()),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getTransactions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          
          final allData = snapshot.hasData ? snapshot.data!.docs : [];
          
          // --- LOGIC FILTER ---
          List<DocumentSnapshot> filteredData = [];
          double saldoReal = 0; // Saldo Total (Abaikan Filter)
          double pemasukanLaporan = 0; // Sesuai Filter
          double pengeluaranLaporan = 0; // Sesuai Filter

          for (var doc in allData) {
            var trx = doc.data() as Map<String, dynamic>;
            double amount = (trx['amount'] as num).toDouble();
            DateTime date = (trx['date'] as Timestamp).toDate();

            // 1. Hitung Saldo Global (Semua Data)
            if (trx['type'] == 'pemasukan') saldoReal += amount; else saldoReal -= amount;

            // 2. Cek Filter
            bool masukKriteria = true;
            if (_selectedDateRange != null) {
              if (date.isBefore(_selectedDateRange!.start) || date.isAfter(_selectedDateRange!.end)) {
                masukKriteria = false;
              }
            }

            // 3. Masukkan ke Laporan jika lolos filter
            if (masukKriteria) {
              filteredData.add(doc);
              if (trx['type'] == 'pemasukan') pemasukanLaporan += amount; else pengeluaranLaporan += amount;
            }
          }

          return Stack(
            children: [
              Column(
                children: [
                  // --- HEADER BIRU ---
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 30),
                    decoration: BoxDecoration(color: Colors.blue[800], borderRadius: const BorderRadius.only(bottomLeft: Radius.circular(30), bottomRight: Radius.circular(30))),
                    child: Column(children: [
                      StreamBuilder<DocumentSnapshot>(
                        stream: FirebaseFirestore.instance.collection('users').doc(user!.uid).snapshots(),
                        builder: (context, snap) {
                          String displayName = user.email != null ? user.email!.split('@')[0] : "User";
                          if (snap.hasData && snap.data!.exists) {
                            var d = snap.data!.data() as Map<String, dynamic>;
                            if (d.containsKey('name') && d['name'] != null && d['name'] != "") displayName = d['name'];
                          }
                          return Align(alignment: Alignment.centerLeft, child: Text("Halo, ${capitalize(displayName)}", style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)));
                        },
                      ),
                      const SizedBox(height: 10),
                      Text("Sisa Saldo Dompet", style: TextStyle(color: Colors.blue[100], fontSize: 12)),
                      Text(formatCurrency.format(saldoReal), style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold)),
                      
                      const SizedBox(height: 15),
                      // Kartu Laporan Kecil (Sesuai Filter)
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(color: Colors.white.withOpacity(0.15), borderRadius: BorderRadius.circular(10)),
                        child: Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          Column(children: [Text("Masuk ($_filterLabel)", style: const TextStyle(color: Colors.white70, fontSize: 10)), Text(formatCurrency.format(pemasukanLaporan), style: const TextStyle(color: Colors.greenAccent, fontWeight: FontWeight.bold))]),
                          Container(height: 20, width: 1, color: Colors.white30),
                          Column(children: [Text("Keluar ($_filterLabel)", style: const TextStyle(color: Colors.white70, fontSize: 10)), Text(formatCurrency.format(pengeluaranLaporan), style: const TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))]),
                        ]),
                      )
                    ]),
                  ),
                  
                  // --- TOMBOL FILTER ---
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text("Riwayat Transaksi", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey[800])),
                        InkWell(
                          onTap: _showFilterDialog,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.blue.shade100)),
                            child: Row(children: [Icon(Icons.calendar_month, size: 14, color: Colors.blue[800]), const SizedBox(width: 5), Text(_filterLabel, style: TextStyle(color: Colors.blue[800], fontSize: 12, fontWeight: FontWeight.bold)), const Icon(Icons.arrow_drop_down, size: 16, color: Colors.grey)]),
                          ),
                        )
                      ],
                    ),
                  ),

                  // --- LIST TRANSAKSI ---
                  Expanded(
                    child: filteredData.isEmpty 
                      ? Center(child: Text("Tidak ada transaksi di $_filterLabel", style: const TextStyle(color: Colors.grey)))
                      : ListView.builder(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        itemCount: filteredData.length,
                        itemBuilder: (context, index) {
                          final doc = filteredData[index];
                          final trx = doc.data() as Map<String, dynamic>;
                          bool isExpense = trx['type'] == 'pengeluaran';

                          return Card(
                            elevation: 0.5,
                            margin: const EdgeInsets.only(bottom: 8),
                            child: ListTile(
                              leading: CircleAvatar(backgroundColor: isExpense ? Colors.red[50] : Colors.green[50], child: Icon(isExpense ? Icons.arrow_downward : Icons.arrow_upward, color: isExpense ? Colors.red : Colors.green, size: 20)),
                              title: Text(trx['category'] ?? 'Umum', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                              subtitle: Text(trx['note'] ?? '-', maxLines: 1, overflow: TextOverflow.ellipsis),
                              trailing: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                                Text(formatCurrency.format(trx['amount']), style: TextStyle(color: isExpense ? Colors.red : Colors.green, fontWeight: FontWeight.bold, fontSize: 14)),
                                Text(trx['date'] != null ? formatDate.format((trx['date'] as Timestamp).toDate()) : '-', style: const TextStyle(fontSize: 10, color: Colors.grey)),
                              ]),
                              onLongPress: () => _showActionMenu(context, doc.id, trx, saldoReal),
                            ),
                          );
                        },
                      ),
                  ),
                ],
              ),
              Positioned(
                bottom: 16,
                right: 16,
                child: FloatingActionButton(
                  backgroundColor: Colors.blue[800],
                  onPressed: () => _showForm(context, currentBalance: saldoReal),
                  child: const Icon(Icons.add, color: Colors.white),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showActionMenu(BuildContext context, String docId, Map<String, dynamic> data, double currentBalance) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => Wrap(
        children: [
          ListTile(leading: const Icon(Icons.edit, color: Colors.blue), title: const Text("Edit Transaksi"), onTap: () { Navigator.pop(ctx); _showForm(context, docId: docId, data: data, currentBalance: currentBalance); }),
          ListTile(leading: const Icon(Icons.delete, color: Colors.red), title: const Text("Hapus Transaksi"), onTap: () { Navigator.pop(ctx); 
            showDialog(context: context, builder: (alertCtx) => AlertDialog(title: const Text("Hapus?"), actions: [TextButton(onPressed: () => Navigator.pop(alertCtx), child: const Text("Batal")), TextButton(onPressed: () { _firestoreService.deleteTransaction(docId); Navigator.pop(alertCtx); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Dihapus!"))); }, child: const Text("HAPUS"))]));
          }),
        ],
      ),
    );
  }

  void _showForm(BuildContext context, {String? docId, Map<String, dynamic>? data, required double currentBalance}) {
    final amountController = TextEditingController(text: data != null ? data['amount'].toString() : '');
    final noteController = TextEditingController(text: data != null ? data['note'] : '');
    String type = data != null ? data['type'] : 'pengeluaran';
    String? selectedWallet = data != null ? data['wallet_name'] : null;
    String? selectedCategory = data != null ? data['category'] : null; 
    
    DateTime selectedDate = data != null ? (data['date'] as Timestamp).toDate() : DateTime.now();

    showModalBottomSheet(
      context: context, isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(top: 20, left: 20, right: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text(docId == null ? "Catat Transaksi" : "Edit Transaksi", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 20),
                Row(children: [
                  Expanded(child: RadioListTile(title: const Text("Keluar"), value: "pengeluaran", groupValue: type, contentPadding: EdgeInsets.zero, onChanged: (val) => setModalState(() => type = val!))),
                  Expanded(child: RadioListTile(title: const Text("Masuk"), value: "pemasukan", groupValue: type, contentPadding: EdgeInsets.zero, onChanged: (val) => setModalState(() => type = val!))),
                ]),
                InkWell(
                  onTap: () async {
                    final pickedDate = await showDatePicker(context: context, initialDate: selectedDate, firstDate: DateTime(2000), lastDate: DateTime(2100));
                    if (pickedDate != null) setModalState(() => selectedDate = pickedDate);
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
                    decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(4)),
                    child: Row(children: [const Icon(Icons.calendar_today, size: 20, color: Colors.grey), const SizedBox(width: 10), Text(DateFormat('dd MMMM yyyy', 'id_ID').format(selectedDate), style: const TextStyle(fontSize: 16))]),
                  ),
                ),
                const SizedBox(height: 10),
                TextField(controller: amountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Nominal", prefixText: "Rp ", border: OutlineInputBorder())),
                const SizedBox(height: 10),
                StreamBuilder<QuerySnapshot>(
                  stream: _firestoreService.getCategories(),
                  builder: (context, snapshot) {
                    List<DropdownMenuItem<String>> items = [];
                    if (snapshot.hasData) {
                      for (var doc in snapshot.data!.docs) items.add(DropdownMenuItem(value: doc['name'], child: Text(doc['name'])));
                    }
                    if (items.isEmpty) items.add(const DropdownMenuItem(value: "Umum", child: Text("Umum (Default)")));
                    return DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: "Pilih Kategori", border: OutlineInputBorder(), prefixIcon: Icon(Icons.category)),
                      value: items.any((i) => i.value == selectedCategory) ? selectedCategory : null,
                      items: items, onChanged: (val) => setModalState(() => selectedCategory = val), hint: const Text("Pilih Kategori"),
                    );
                  },
                ),
                const SizedBox(height: 10),
                StreamBuilder<QuerySnapshot>(
                  stream: _firestoreService.getWallets(),
                  builder: (context, snapshot) {
                    List<DropdownMenuItem<String>> items = [];
                    if (snapshot.hasData) {
                      for (var doc in snapshot.data!.docs) items.add(DropdownMenuItem(value: doc['name'], child: Text(doc['name'])));
                    }
                    if (items.isEmpty) items.add(const DropdownMenuItem(value: "Tunai", child: Text("Tunai")));
                    return DropdownButtonFormField<String>(
                      decoration: const InputDecoration(labelText: "Pilih Dompet", border: OutlineInputBorder(), prefixIcon: Icon(Icons.wallet)),
                      value: items.any((i) => i.value == selectedWallet) ? selectedWallet : null,
                      items: items, onChanged: (val) => setModalState(() => selectedWallet = val), hint: const Text("Pilih Sumber Dana"),
                    );
                  },
                ),
                const SizedBox(height: 10),
                TextField(controller: noteController, decoration: const InputDecoration(labelText: "Catatan (Opsional)", prefixIcon: Icon(Icons.note), border: OutlineInputBorder())),
                const SizedBox(height: 20),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(vertical: 15), backgroundColor: Colors.blue[800], foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)),
                  onPressed: () {
                    if (amountController.text.isNotEmpty && selectedCategory != null && selectedWallet != null) {
                      try {
                          int amount = int.parse(amountController.text);
                          // --- SALDO NEGATIF DIIZINKAN (Tidak ada pengecekan saldo) ---
                          if (docId == null) {
                            _firestoreService.addTransaction(type: type, amount: amount, category: selectedCategory!, walletName: selectedWallet!, note: noteController.text.isEmpty ? selectedCategory! : noteController.text, date: selectedDate);
                          } else {
                            _firestoreService.updateTransaction(docId: docId, type: type, amount: amount, category: selectedCategory!, walletName: selectedWallet!, note: noteController.text, date: selectedDate);
                          }
                          Navigator.pop(context);
                      } catch (e) {
                          ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Error: $e")));
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Lengkapi data!")));
                    }
                  },
                  child: Text(docId == null ? "SIMPAN" : "UPDATE", style: const TextStyle(fontSize: 16)),
                )
              ]),
            );
          },
        );
      },
    );
  }
}