import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/firestore_service.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  final FirestoreService _firestoreService = FirestoreService();
  final TextEditingController _nameController = TextEditingController();

  // Fungsi buat Nampilin Dialog Input (Tambah / Edit)
  void _showForm({String? docId, String? currentName}) {
    if (currentName != null) {
      _nameController.text = currentName;
    } else {
      _nameController.clear();
    }

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text(docId == null ? "Tambah Kategori" : "Edit Kategori"),
        content: TextField(
          controller: _nameController,
          decoration: const InputDecoration(
            labelText: "Nama Kategori",
            hintText: "Contoh: Makanan, Bensin, Gaji",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _nameController.clear();
            },
            child: const Text("Batal"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue[800],
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              if (_nameController.text.isNotEmpty) {
                if (docId == null) {
                  // Tambah Baru
                  _firestoreService.addCategory(name: _nameController.text);
                } else {
                  // Update Data Lama
                  _firestoreService.updateCategory(docId: docId, name: _nameController.text);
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
        title: const Text("Kelola Kategori"),
        backgroundColor: Colors.blue[800],
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestoreService.getCategories(),
        builder: (context, snapshot) {
          // 1. Loading State
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          // 2. Data Kosong
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.category_outlined, size: 80, color: Colors.grey),
                  SizedBox(height: 10),
                  Text("Belum ada kategori.", style: TextStyle(color: Colors.grey)),
                  Text("Tekan tombol + untuk menambah.", style: TextStyle(color: Colors.grey)),
                ],
              ),
            );
          }

          // 3. Ada Data -> Tampilkan List
          return ListView.builder(
            padding: const EdgeInsets.all(10),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              final doc = snapshot.data!.docs[index];
              final data = doc.data() as Map<String, dynamic>;
              
              return Card(
                elevation: 2,
                margin: const EdgeInsets.symmetric(vertical: 5),
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: Colors.blue[100],
                    child: Icon(Icons.label, color: Colors.blue[800]),
                  ),
                  title: Text(
                    data['name'], 
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Tombol Edit
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showForm(docId: doc.id, currentName: data['name']),
                      ),
                      // Tombol Hapus
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          // Konfirmasi Hapus
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: const Text("Hapus Kategori?"),
                              content: const Text("Data yang dihapus tidak bisa dikembalikan."),
                              actions: [
                                TextButton(onPressed: () => Navigator.pop(ctx), child: const Text("Batal")),
                                TextButton(
                                  onPressed: () {
                                    _firestoreService.deleteCategory(doc.id);
                                    Navigator.pop(ctx);
                                  }, 
                                  child: const Text("HAPUS", style: TextStyle(color: Colors.red)),
                                )
                              ],
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: Colors.blue[800],
        onPressed: () => _showForm(),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}