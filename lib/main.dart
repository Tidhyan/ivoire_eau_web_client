import 'package:flutter/material.dart';
// Imports nécessaires pour Firebase
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
// Import de notre futur écran de connexion
import 'package:intl/date_symbol_data_local.dart';
import 'screens/admin_login_screen.dart';


void main() async { // La fonction main devient asynchrone
  // Assure que les widgets Flutter sont prêts avant de continuer
  WidgetsFlutterBinding.ensureInitialized(); 
  
  // Initialise Firebase avec les options spécifiques à la plateforme
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // --- LIGNE À AJOUTER ICI ---
  await initializeDateFormatting('fr_FR', null);

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Ivoire Eau + | Distribution d'Eau Potable à Abidjan",
      theme: ThemeData(
        primarySwatch: Colors.blue,
        useMaterial3: true,
      ),
      debugShowCheckedModeBanner: false,
      // Ici, on choisit l'écran en fonction de la plateforme
      home: const AdminLoginScreen(),
    );
  }
}