// lib/screens/admin/admin_login_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'client_dashboard_screen.dart'; 
import 'client_signup_screen_web.dart';
import 'forgot_password_screen.dart';

// --- PALETTE DE COULEURS ---
const Color primaryColor = Color(0xFF007EAA);
const Color plusColor = Color(0xFFB2CB41);
const Color backgroundColor = Colors.white;
const Color textColor = Color(0xFF1E293B);
const Color subtleTextColor = Color(0xFF64748B);
const Color dangerColor = Color(0xFFDC2626);


class AdminLoginScreen extends StatefulWidget {
  const AdminLoginScreen({super.key});

  @override
  State<AdminLoginScreen> createState() => _AdminLoginScreenState();
}

class _AdminLoginScreenState extends State<AdminLoginScreen> {
  // --- LOGIQUE INCHANGÉE ---
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscureText = true;

  Future<void> _loginUser() async {
    if (!mounted) return;
    setState(() { _isLoading = true; });

    try {
      final userCredential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );
      
      final user = userCredential.user;
      if (user == null) {
        throw Exception("Utilisateur non trouvé après la connexion.");
      }

      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();

      if (userDoc.exists) {
        final role = userDoc.data()?['role'];
        if (mounted) {
          
          if (role == 'client') {
            Navigator.of(context).pushReplacement(
              MaterialPageRoute(builder: (context) => const ClientDashboardScreen()),
            );
          } else {
            await FirebaseAuth.instance.signOut();
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text("Accès refusé. Rôle d'utilisateur invalide."),
                backgroundColor: dangerColor,
              ),
            );
          }
        }
      } else {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Accès refusé. Compte non trouvé."),
              backgroundColor: dangerColor,
            ),
          );
        }
      }

    } on FirebaseAuthException catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.message ?? "Une erreur est survenue"), backgroundColor: dangerColor),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Une erreur inattendue est survenue : $e"), backgroundColor: dangerColor),
        );
      }
    } finally {
      if (mounted) { setState(() { _isLoading = false; }); }
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  // --- NOUVELLE MISE EN PAGE RESPONSIVE ---
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      body: LayoutBuilder(
        builder: (context, constraints) {
          // Si l'écran est large (largeur > 700 pixels), on affiche les deux panneaux
          if (constraints.maxWidth > 700) {
            return _buildDesktopLayout();
          } 
          // Sinon (écran étroit comme un téléphone), on affiche seulement le formulaire
          else {
            return _buildMobileLayout();
          }
        },
      ),
    );
  }

  // WIDGET POUR LA VERSION ORDINATEUR (Row)
  Widget _buildDesktopLayout() {
    return Row(
      children: [
        // Panneau de gauche décoratif
        Expanded(
          flex: 2,
          child: ClipPath(
            clipper: AuthClipper(),
            child: Container(
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [primaryColor, plusColor],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: _buildBrandPanelContent(),
            ),
          ),
        ),
        // Panneau de droite avec le formulaire
        Expanded(
          flex: 3,
          child: _buildFormPanel(),
        ),
      ],
    );
  }
  
  // WIDGET POUR LA VERSION TÉLÉPHONE (Column simple)
  Widget _buildMobileLayout() {
    return SafeArea(
      child: Center(
        child: _buildFormPanel(), // On affiche directement le formulaire
      ),
    );
  }

  // WIDGET: Contenu du panneau de gauche (réutilisé)
  Widget _buildBrandPanelContent() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.water_drop, color: Colors.white, size: 80),
            const SizedBox(height: 24),
            Text(
              "IVOIRE EAU +",
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.displaySmall?.copyWith(
                fontWeight: FontWeight.bold,
                color: Colors.white,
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
    );
  }

  // WIDGET: Panneau du formulaire (réutilisé)
  Widget _buildFormPanel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 40.0, vertical: 20.0),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Portail de Connexion Client",
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                fontWeight: FontWeight.bold,
                color: textColor,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              "Connectez-vous pour accéder à votre espace.",
              style: TextStyle(color: subtleTextColor, fontSize: 16),
            ),
            const SizedBox(height: 40),
            TextField(
              controller: _emailController,
              decoration: _inputDecoration('Email', Icons.email_outlined),
              keyboardType: TextInputType.emailAddress,
            ),
            const SizedBox(height: 20),
            TextField(
              controller: _passwordController,
              decoration: _inputDecoration('Mot de passe', Icons.lock_outline).copyWith(
                suffixIcon: IconButton(
                  icon: Icon(_obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined, color: subtleTextColor),
                  onPressed: () => setState(() => _obscureText = !_obscureText),
                ),
              ),
              obscureText: _obscureText,
            ),
            const SizedBox(height: 32),
            _isLoading
                ? const Center(child: CircularProgressIndicator(color: primaryColor))
                : SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _loginUser,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: primaryColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 20),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      child: const Text("Se connecter"),
                    ),
                  ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Pas encore de compte ?", style: TextStyle(color: subtleTextColor)),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => const ClientSignupScreenWeb()),
                    );
                  },
                  child: const Text(
                    "Inscrivez-vous",
                    style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
             Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Mot de passe oublié ?", style: TextStyle(color: subtleTextColor)),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => const ForgotPasswordScreen()),
                    );
                  },
                  child: const Text(
                    "Réinitialiser",
                    style: TextStyle(color: primaryColor, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ],
        ),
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

// --- WIDGET POUR LA FORME DE VAGUE ---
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
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}