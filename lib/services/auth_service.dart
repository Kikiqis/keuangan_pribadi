import 'package:firebase_auth/firebase_auth.dart';

class AuthService {
  // Panggil instance Firebase Auth
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // 1. Fungsi Login (Masuk)
  Future<User?> signIn(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
          email: email, password: password);
      return result.user;
    } catch (e) {
      print("Error Login: $e");
      return null;
    }
  }

  // 2. Fungsi Register (Daftar Baru)
  Future<User?> signUp(String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
          email: email, password: password);
      return result.user;
    } catch (e) {
      print("Error Daftar: $e");
      return null;
    }
  }

  // 3. Fungsi Logout (Keluar)
  Future<void> signOut() async {
    await _auth.signOut();
  }
  
  // 4. Cek Status Login (Realtime)
  Stream<User?> get userStream => _auth.authStateChanges();
}