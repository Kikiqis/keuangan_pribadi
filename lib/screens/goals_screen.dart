import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';

class GoalsScreen extends StatefulWidget {
  const GoalsScreen({super.key});
  @override
  State<GoalsScreen> createState() => _GoalsScreenState();
}

class _GoalsScreenState extends State<GoalsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final formatCurrency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Target Tabungan"),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      backgroundColor: Colors.blue[50],
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getGoals(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.rocket_launch, size: 80, color: Colors.blue[200]), const SizedBox(height: 10), const Text("Belum ada target impian.", style: TextStyle(color: Colors.grey))]));
          }

          final data = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(15),
            itemCount: data.length,
            itemBuilder: (context, index) {
              final doc = data[index];
              Map<String, dynamic> goal = doc.data() as Map<String, dynamic>;
              String title = goal['title'];
              double target = (goal['target_amount'] as num).toDouble();
              double current = (goal['current_amount'] as num).toDouble();
              int monthlySaving = (goal['monthly_saving'] ?? 0) as int;
              int months = (goal['duration_months'] ?? 0) as int;
              double progress = current / target;
              if (progress > 1.0) progress = 1.0;

              return Card(
                margin: const EdgeInsets.only(bottom: 15),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                elevation: 2,
                child: Padding(
                  padding: const EdgeInsets.all(15),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.black87)), IconButton(icon: const Icon(Icons.delete_outline, color: Colors.red), onPressed: () => _firestoreService.deleteGoal(doc.id))]),
                      Text("Target: ${formatCurrency.format(target)} (Dalam $months Bulan)", style: TextStyle(color: Colors.grey[600], fontSize: 12)),
                      const SizedBox(height: 10),
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: LinearProgressIndicator(value: progress, minHeight: 10, backgroundColor: Colors.grey[200], color: progress >= 1.0 ? Colors.green : Colors.blue[600])),
                      const SizedBox(height: 5),
                      Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text("Terkumpul: ${formatCurrency.format(current)}", style: TextStyle(color: Colors.blue[800], fontWeight: FontWeight.bold)), Text("${(progress * 100).toStringAsFixed(0)}%", style: const TextStyle(color: Colors.grey))]),
                      const Divider(height: 20),
                      if (progress < 1.0) ...[
                        Container(padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.blue[50], borderRadius: BorderRadius.circular(10)), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [const Text("Rekomendasi Nabung:", style: TextStyle(fontSize: 10, color: Colors.black54)), Text("${formatCurrency.format(monthlySaving)}/bln", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue[800]))]),
                          ElevatedButton.icon(style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[700], foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))), icon: const Icon(Icons.savings, size: 16), label: const Text("Setor"), onPressed: () { _showDepositConfirm(context, doc.id, title, monthlySaving, current.toInt()); })
                        ]))
                      ] else ...[
                         Container(width: double.infinity, padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: Colors.green[50], borderRadius: BorderRadius.circular(10)), child: const Center(child: Text("TARGET TERCAPAI! 🎉", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold))))
                      ]
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(backgroundColor: Colors.blue[800], onPressed: () => _showGoalForm(context), child: const Icon(Icons.add, color: Colors.white)),
    );
  }

  void _showGoalForm(BuildContext context) {
    final titleController = TextEditingController();
    final targetController = TextEditingController();
    final monthController = TextEditingController();

    showModalBottomSheet(
      context: context, isScrollControlled: true, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) {
        return Padding(padding: EdgeInsets.only(top: 20, left: 20, right: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20), child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Text("Buat Target Baru", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 20),
          TextField(controller: titleController, decoration: const InputDecoration(labelText: "Mau beli apa?", border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: targetController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Butuh Uang Berapa?", border: OutlineInputBorder())),
          const SizedBox(height: 10),
          TextField(controller: monthController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Target brp bulan?", border: OutlineInputBorder(), suffixText: "Bulan")),
          const SizedBox(height: 20),
          ElevatedButton(style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], foregroundColor: Colors.white, minimumSize: const Size(double.infinity, 50)), onPressed: () { if (titleController.text.isNotEmpty && targetController.text.isNotEmpty && monthController.text.isNotEmpty) { _firestoreService.addGoal(title: titleController.text, targetAmount: int.parse(targetController.text), durationMonths: int.parse(monthController.text)); Navigator.pop(context); }}, child: const Text("SIMPAN RENCANA"))
        ]));
      },
    );
  }

  // --- LOGIKA DEPOSIT DENGAN CEK SALDO (ASYNC & TRY-CATCH) ---
  void _showDepositConfirm(BuildContext context, String docId, String title, int amount, int current) {
    final customAmountController = TextEditingController(text: amount.toString());

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Setor Tabungan"),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          Text("Saldo utama akan dipotong untuk '$title'."),
          const SizedBox(height: 10),
          TextField(controller: customAmountController, keyboardType: TextInputType.number, decoration: const InputDecoration(labelText: "Jumlah Setor (Rp)", border: OutlineInputBorder())),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], foregroundColor: Colors.white),
            onPressed: () async {
              if (customAmountController.text.isNotEmpty) {
                try {
                  await _firestoreService.depositToGoal(docId, title, int.parse(customAmountController.text), current);
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Berhasil nabung!")));
                } catch (e) {
                  // TANGKAP ERROR "Saldo Kurang" DARI SERVICE
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Gagal: Saldo Utama Tidak Cukup!"), backgroundColor: Colors.red));
                }
              }
            },
            child: const Text("YA, SETOR"),
          )
        ],
      ),
    );
  }
}