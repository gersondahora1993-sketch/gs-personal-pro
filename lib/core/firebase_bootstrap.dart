import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import '../firebase_options.dart';

/// Inicializa Firebase com as opções geradas pelo flutterfire.
/// Retorna true se conectou (online), false se segue offline.
Future<bool> bootstrapFirebase() async {
  try {
    if (Firebase.apps.isNotEmpty) return true;
    await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
    debugPrint('Firebase online: ${Firebase.apps.first.name}');
    return true;
  } catch (e) {
    debugPrint('Firebase offline: $e');
    return false;
  }
}

Stream<User?> authState() => FirebaseAuth.instance.authStateChanges();

Future<UserCredential> signInEmail(String email, String senha) =>
    FirebaseAuth.instance.signInWithEmailAndPassword(email: email, password: senha);

Future<UserCredential> signUpEmail(String email, String senha) =>
    FirebaseAuth.instance.createUserWithEmailAndPassword(email: email, password: senha);

Future<void> signOutCloud() async {
  try {
    if (Firebase.apps.isEmpty) return;
    await FirebaseAuth.instance.signOut();
  } catch (_) {}
}

/// Usuário atualmente logado (sessão persistida), ou null.
User? usuarioAtual() {
  try {
    if (Firebase.apps.isEmpty) return null;
    return FirebaseAuth.instance.currentUser;
  } catch (_) {
    return null;
  }
}
