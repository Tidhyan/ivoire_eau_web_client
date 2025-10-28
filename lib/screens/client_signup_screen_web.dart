// lib/screens/client_signup_screen_web.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'admin_login_screen.dart'; // Pour AuthClipper si tu veux l'importer

// --- PALETTE DE COULEURS (Identique à votre code) ---
const Color primaryColor = Color(0xFF007EAA);
const Color plusColor = Color(0xFFB2CB41); // Ajouté pour le dégradé du panneau de gauche
const Color successColor = Color(0xFF16A34A);
const Color backgroundColor = Colors.white; // Mis à jour pour un fond blanc cohérent
const Color textColor = Color(0xFF1E293B);
const Color subtleTextColor = Color(0xFF64748B);
const Color dangerColor = Color(0xFFDC2626);

class ClientSignupScreenWeb extends StatefulWidget {
  const ClientSignupScreenWeb({super.key});

  @override
  State<ClientSignupScreenWeb> createState() => _ClientSignupScreenWebState();
}

class _ClientSignupScreenWebState extends State<ClientSignupScreenWeb> {
  // --- TOUTE TA LOGIQUE EST CONSERVÉE INTACTE ---
  final _pageController = PageController();
  final _formKeyStep1 = GlobalKey<FormState>();
  final _formKeyStep2 = GlobalKey<FormState>();
  final _formKeyStep3 = GlobalKey<FormState>();
  int _currentStep = 0;

  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _telephoneController = TextEditingController(text: "+225");
  final _villaController = TextEditingController();
  final _numCompteurController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  
  bool _isLoading = false;
  bool _obscureText = true;

  Future<void> _verifyAndCreateAccount() async {
    if (!_formKeyStep3.currentState!.validate()) return;
    setState(() { _isLoading = true; });

    try {
      final querySnapshot = await FirebaseFirestore.instance
          .collection('clients')
          .where('nom', isEqualTo: _nomController.text.trim())
          .where('prenom', isEqualTo: _prenomController.text.trim())
          .where('telephone', isEqualTo: _telephoneController.text.trim())
          .where('numCompteur', isEqualTo: _numCompteurController.text.trim())
          .limit(1)
          .get();

      if (querySnapshot.docs.isEmpty) {
        throw Exception("Aucun client correspondant trouvé. Veuillez vérifier vos informations.");
      }

      final clientDoc = querySnapshot.docs.first;
      
      if (clientDoc.data().containsKey('userId') && clientDoc.data()['userId'] != null && clientDoc.data()['userId'] != '') {
         throw Exception("Ce compte client a déjà été activé.");
      }

      final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      final user = userCredential.user;
      if (user == null) throw Exception("La création du compte a échoué.");

      WriteBatch batch = FirebaseFirestore.instance.batch();
      batch.update(clientDoc.reference, {
        'email': _emailController.text.trim(),
        'userId': user.uid,
      });

      DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(user.uid);
      batch.set(userRef, {
        'nom': _nomController.text.trim(),
        'prenom': _prenomController.text.trim(),
        'email': _emailController.text.trim(),
        'telephone': _telephoneController.text.trim(),
        'role': 'client',
        'createdAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Compte activé avec succès ! Veuillez vous connecter."), backgroundColor: successColor)
        );
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
          (route) => false,
        );
      }

    } catch (e) {
      if (mounted) {
        String errorMessage = e.toString().replaceFirst("Exception: ", "");
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorMessage), backgroundColor: dangerColor));
      }
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    _nomController.dispose();
    _prenomController.dispose();
    _telephoneController.dispose();
    _villaController.dispose();
    _numCompteurController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _nextStep() {
    bool isStepValid = false;
    if (_currentStep == 0) {
      isStepValid = _formKeyStep1.currentState!.validate();
    } else if (_currentStep == 1) {
      isStepValid = _formKeyStep2.currentState!.validate();
    }

    if (isStepValid) {
      _pageController.nextPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
    }
  }

  void _previousStep() {
    _pageController.previousPage(duration: const Duration(milliseconds: 300), curve: Curves.ease);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Row(
        children: [
          // PANNEAU DE GAUCHE (DESIGN AVEC CLIPPATH ET DÉGRADÉ)
          Expanded(
            flex: 2,
            child: ClipPath( // <<< AJOUT ICI pour la courbure
              clipper: AuthClipper(), // Utilise le clipper de AdminLoginScreen
              child: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [primaryColor, plusColor], // Utilise tes couleurs définies
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                ),
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32.0),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.water_drop, color: Colors.white, size: 80),
                        const SizedBox(height: 24),
                        RichText(
                          textAlign: TextAlign.center,
                          text: TextSpan(
                             style: Theme.of(context).textTheme.displaySmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            children: const [
                              TextSpan(text: "IVOIRE EAU "),
                              TextSpan(text: "+", style: TextStyle(color: Colors.white)),
                            ]
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          "Votre partenaire confiance pour la gestion de l'eau.",
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.titleMedium?.copyWith(color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),

          // PANNEAU DE DROITE (FORMULAIRE)
          Expanded(
            flex: 3,
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 64.0),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 450),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Activation de Compte Client",
                        style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: textColor,
                            ),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        "Veuillez renseigner vos informations pour activer votre espace.",
                        style: TextStyle(color: subtleTextColor, fontSize: 16),
                      ),
                      const SizedBox(height: 32),
                      
                      _buildStepIndicator(),
                      
                      SizedBox(
                        height: 300, // Hauteur fixe pour le PageView
                        child: PageView(
                          controller: _pageController,
                          physics: const NeverScrollableScrollPhysics(),
                          onPageChanged: (index) {
                            setState(() => _currentStep = index);
                          },
                          children: [
                            _buildStep1(),
                            _buildStep2(),
                            _buildStep3(),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      _buildNavigationButtons(),
                      _buildLoginLink(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // WIDGETS POUR L'INTERFACE (ADAPTÉS AU NOUVEAU DESIGN)
  Widget _buildStepIndicator() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(3, (index) => Container(
        margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
        width: 40,
        height: 8,
        decoration: BoxDecoration(
          color: _currentStep >= index ? primaryColor : Colors.grey.shade300,
          borderRadius: BorderRadius.circular(4),
        ),
      )),
    );
  }
  
  Widget _buildStep1() {
    return Form(
      key: _formKeyStep1,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextFormField(controller: _nomController, validator: (v) => v!.isEmpty ? 'Requis' : null, decoration: _inputDecoration('Nom de famille')),
          const SizedBox(height: 20),
          TextFormField(controller: _prenomController, validator: (v) => v!.isEmpty ? 'Requis' : null, decoration: _inputDecoration('Prénom(s)')),
          const SizedBox(height: 20),
          TextFormField(controller: _telephoneController, validator: (v) => v!.isEmpty ? 'Requis' : null, decoration: _inputDecoration('Numéro de téléphone', Icons.phone_outlined), keyboardType: TextInputType.phone),
        ],
      ),
    );
  }

  Widget _buildStep2() {
    return Form(
      key: _formKeyStep2,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextFormField(controller: _villaController, validator: (v) => v!.isEmpty ? 'Requis' : null, decoration: _inputDecoration('Numéro de villa / porte')),
          const SizedBox(height: 20),
          TextFormField(controller: _numCompteurController, validator: (v) => v!.isEmpty ? 'Requis' : null, decoration: _inputDecoration('Numéro de compteur', Icons.speed_outlined)),
        ],
      ),
    );
  }

  Widget _buildStep3() {
    return Form(
      key: _formKeyStep3,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          TextFormField(controller: _emailController, validator: (v) => v!.isEmpty ? 'Email requis' : null, decoration: _inputDecoration('Email', Icons.email_outlined), keyboardType: TextInputType.emailAddress),
          const SizedBox(height: 20),
          TextFormField(
            controller: _passwordController,
            validator: (v) => v!.length < 6 ? '6 caractères minimum' : null,
            decoration: _inputDecoration('Mot de passe', Icons.lock_outline).copyWith(
              suffixIcon: IconButton(
                icon: Icon(_obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: subtleTextColor),
                onPressed: () => setState(() => _obscureText = !_obscureText),
              ),
            ),
            obscureText: _obscureText,
          ),
        ],
      ),
    );
  }

  Widget _buildNavigationButtons() {
    return _isLoading
        ? const Center(child: CircularProgressIndicator(color: primaryColor))
        : Row(
            mainAxisAlignment: _currentStep == 0 ? MainAxisAlignment.end : MainAxisAlignment.spaceBetween,
            children: [
              if (_currentStep > 0)
                TextButton(
                  onPressed: _previousStep,
                  child: const Text("Précédent", style: TextStyle(color: subtleTextColor)),
                ),
              ElevatedButton(
                onPressed: _currentStep < 2 ? _nextStep : _verifyAndCreateAccount,
                style: ElevatedButton.styleFrom(
                  backgroundColor: primaryColor, foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 32),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                child: Text(_currentStep < 2 ? "Suivant" : "Activer mon compte"),
              ),
            ],
          );
  }
  
  Widget _buildLoginLink() {
    return Padding(
      padding: const EdgeInsets.only(top: 24.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text("Déjà un compte ?", style: TextStyle(color: subtleTextColor)),
          TextButton(
            onPressed: () => Navigator.of(context).pushReplacement(MaterialPageRoute(builder: (c) => const AdminLoginScreen())),
            child: const Text("Se connecter", style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  InputDecoration _inputDecoration(String label, [IconData? icon]) {
    return InputDecoration(
      labelText: label,
      prefixIcon: icon != null ? Icon(icon, color: subtleTextColor) : null,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: Colors.grey.shade300),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: primaryColor, width: 2),
      ),
    );
  }
}

// --- WIDGET POUR LA FORME DE VAGUE (COPIÉ DE admin_login_screen.dart) ---
class AuthClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.moveTo(0, 0);
    path.lineTo(size.width * 0.8, 0);
    path.quadraticBezierTo(size.width, size.height / 2, size.width * 0.8, size.height);
    path.lineTo(0, size.height);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) {
    return false;
  }
}