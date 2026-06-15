import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';

class WalletsScreen extends StatefulWidget {
  const WalletsScreen({super.key});

  @override
  State<WalletsScreen> createState() => _WalletsScreenState();
}

class _WalletsScreenState extends State<WalletsScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _nameController = TextEditingController();

  void _showForm({String? docId, String? currentName}) {
    if (currentName != null) _nameController.text = currentName;

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(docId == null ? "Tambah Dompet" : "Edit Dompet"),
        content: TextField(
          controller: _nameController,
          decoration: const InputDecoration(labelText: "Nama Dompet (Misal: BCA)"),
        ),
        actions: [
          TextButton(onPressed: () { Navigator.pop(context); _nameController.clear(); }, child: const Text("Batal")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], foregroundColor: Colors.white), // TOMBOL BIRU
            onPressed: () {
              if (_nameController.text.isNotEmpty) {
                if (docId == null) {
                  _firestoreService.addWallet(name: _nameController.text);
                } else {
                  _firestoreService.updateWallet(docId: docId, name: _nameController.text);
                }
                _nameController.clear();
                Navigator.pop(context);
              }
            },
            child: Text(docId == null ? "Simpan" : "Update"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Kelola Dompet"),
        backgroundColor: Colors.blue[800], // GANTI JADI BIRU
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getWallets(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("Belum ada dompet."));

          return ListView.builder(
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: Colors.blue[100], // ICON JADI BIRU MUDA
                  child: Icon(Icons.account_balance_wallet, color: Colors.blue[800]),
                ),
                title: Text(data['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(icon: const Icon(Icons.edit, color: Colors.blue), onPressed: () => _showForm(docId: doc.id, currentName: data['name'])),
                    IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => _firestoreService.deleteWallet(doc.id)),
                  ],
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue[800], // FAB BIRU
        onPressed: () => _showForm(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}