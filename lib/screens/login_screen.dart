import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../services/auth_service.dart'; // Import service yang tadi dibuat

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController emailController = TextEditingController();
  final TextEditingController passwordController = TextEditingController();
  final AuthService _authService = AuthService();
  
  // Variable buat loading
  bool isLoading = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Login Keuangan")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.account_balance_wallet, size: 80, color: Colors.blue),
            const SizedBox(height: 20),
            
            // Input Email
            TextField(
              controller: emailController,
              decoration: const InputDecoration(
                labelText: "Email",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.email),
              ),
            ),
            const SizedBox(height: 10),
            
            // Input Password
            TextField(
              controller: passwordController,
              obscureText: true, // Biar password jadi bintang-bintang
              decoration: const InputDecoration(
                labelText: "Password",
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock),
              ),
            ),
            const SizedBox(height: 20),

            // Tombol Login
            isLoading 
            ? const CircularProgressIndicator() // Kalau lagi loading, muncul muter2
            : ElevatedButton(
                onPressed: () async {
                  setState(() => isLoading = true);
                  
                  // Coba Login Dulu
                  User? user = await _authService.signIn(
                    emailController.text, 
                    passwordController.text
                  );

                  // Kalau gagal login, kita asumsikan dia mau DAFTAR (Register)
                  if (user == null) {
                     user = await _authService.signUp(
                      emailController.text, 
                      passwordController.text
                    );
                    
                    if (user != null) {
                       ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Akun baru berhasil dibuat!")),
                      );
                    } else {
                       ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text("Gagal Login/Daftar. Cek Email/Password!")),
                      );
                    }
                  }
                  
                  setState(() => isLoading = false);
                },
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 50), // Tombol lebar
                ),
                child: const Text("Masuk / Daftar"),
              ),
              
             const SizedBox(height: 10),
             const Text(
               "Catatan: Jika belum punya akun, otomatis akan dibuatkan akun baru saat tombol ditekan.",
               style: TextStyle(color: Colors.grey, fontSize: 12),
               textAlign: TextAlign.center,
             )
          ],
        ),
      ),
    );
  }
}