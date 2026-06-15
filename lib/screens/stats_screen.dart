import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../services/firestore_service.dart';

class StatsScreen extends StatelessWidget {
  const StatsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final FirestoreService firestoreService = FirestoreService();
    final formatCurrency = NumberFormat.currency(locale: 'id_ID', symbol: 'Rp ', decimalDigits: 0);

    return Scaffold(
      appBar: AppBar(
        title: const Text("Laporan Keuangan"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      backgroundColor: Colors.grey[50],
      body: StreamBuilder<QuerySnapshot>(
        stream: firestoreService.getTransactions(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Belum ada data transaksi."));
          }

          final data = snapshot.data!.docs;
          
          Map<String, double> incomeMap = {};
          Map<String, double> expenseMap = {};
          double totalIncome = 0;
          double totalExpense = 0;

          for (var doc in data) {
            Map<String, dynamic> trx = doc.data() as Map<String, dynamic>;
            String category = trx['category'] ?? 'Lainnya';
            int amount = trx['amount'];
            String type = trx['type'];

            if (type == 'pemasukan') {
              if (incomeMap.containsKey(category)) incomeMap[category] = incomeMap[category]! + amount;
              else incomeMap[category] = amount.toDouble();
              totalIncome += amount;
            } else {
              if (expenseMap.containsKey(category)) expenseMap[category] = expenseMap[category]! + amount;
              else expenseMap[category] = amount.toDouble();
              totalExpense += amount;
            }
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildChartCard(title: "Pemasukan", dataMap: incomeMap, totalAmount: totalIncome, isExpense: false, formatCurrency: formatCurrency),
                const SizedBox(height: 20),
                _buildChartCard(title: "Pengeluaran", dataMap: expenseMap, totalAmount: totalExpense, isExpense: true, formatCurrency: formatCurrency),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildChartCard({required String title, required Map<String, double> dataMap, required double totalAmount, required bool isExpense, required NumberFormat formatCurrency}) {
    if (dataMap.isEmpty) {
      return Card(child: Padding(padding: const EdgeInsets.all(20), child: Center(child: Text("Belum ada data $title"))));
    }

    List<PieChartSectionData> sections = dataMap.entries.toList().asMap().entries.map((entry) {
      int index = entry.key;
      Color color = isExpense 
        ? [Colors.red, Colors.orange, Colors.deepOrange, Colors.redAccent, Colors.pink][index % 5]
        : [Colors.green, Colors.teal, Colors.lightGreen, Colors.lime, Colors.greenAccent][index % 5];

      return PieChartSectionData(
        color: color,
        value: entry.value.value,
        title: '${(entry.value.value / totalAmount * 100).toStringAsFixed(0)}%',
        radius: 50,
        titleStyle: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white),
      );
    }).toList();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Text(title, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: isExpense ? Colors.red[800] : Colors.green[800])),
            const SizedBox(height: 20),
            SizedBox(height: 200, child: PieChart(PieChartData(sections: sections, sectionsSpace: 2, centerSpaceRadius: 40))),
            const SizedBox(height: 20),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 15),
              decoration: BoxDecoration(color: isExpense ? Colors.red[50] : Colors.green[50], borderRadius: BorderRadius.circular(10)),
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [const Text("Total:", style: TextStyle(fontWeight: FontWeight.bold)), Text(formatCurrency.format(totalAmount), style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: isExpense ? Colors.red : Colors.green))]),
            ),
            const SizedBox(height: 10),
            Column(children: dataMap.entries.map((entry) => Padding(padding: const EdgeInsets.symmetric(vertical: 4), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(entry.key), Text(formatCurrency.format(entry.value))]))).toList())
          ],
        ),
      ),
    );
  }
}