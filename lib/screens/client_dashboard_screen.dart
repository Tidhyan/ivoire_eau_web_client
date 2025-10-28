// lib/screens/client/client_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'admin_login_screen.dart'; // Import pour la redirection après déconnexion
import 'client_factures_screen.dart'; 
import 'client_profil_screen.dart'; 
import 'client_facture_detail_screen.dart'; // Import pour le détail de la facture
import 'client_recus_screen.dart'; // Import pour les reçus

// --- PALETTE DE COULEURS ---
const Color primaryColor = Color(0xFF007EAA); 
const Color successColor = Color(0xFF16A34A);
const Color backgroundColor = Color(0xFFF8F9FA);
const Color textColor = Color(0xFF1E293B);
const Color subtleTextColor = Color(0xFF64748B);
const Color dangerColor = Color(0xFFDC2626);
const Color borderColor = Color(0xFFE2E8F0);

class ClientDashboardScreen extends StatefulWidget {
  const ClientDashboardScreen({super.key});

  @override
  State<ClientDashboardScreen> createState() => _ClientDashboardScreenState();
}

class _ClientDashboardScreenState extends State<ClientDashboardScreen> {
  final User? currentUser = FirebaseAuth.instance.currentUser;
  String clientName = "..."; 
  String? photoUrl;
  String? clientId; // On va stocker l'ID du document client

  @override
  void initState() {
    super.initState();
    _loadClientData();
  }

  // Fonction mise à jour pour charger nom, photo et clientId
  Future<void> _loadClientData() async {
    if (currentUser == null) return;
    try {
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(currentUser!.uid).get();
      
      // ⬅️ CORRECTION CLÉ : Utiliser 'authUid' pour trouver le document client
      final clientQuery = await FirebaseFirestore.instance
          .collection('clients')
          .where('authUid', isEqualTo: currentUser!.uid) 
          .limit(1)
          .get();

      if (userDoc.exists && mounted) {
        setState(() {
          clientName = userDoc.data()?['prenom'] ?? 'Client';
          photoUrl = userDoc.data()?['photoUrl'];
        });
      }
      if (clientQuery.docs.isNotEmpty && mounted) {
        setState(() {
          clientId = clientQuery.docs.first.id;
        });
      }
    } catch (e) {
      if (mounted) {
        // print('Erreur de chargement des données client: $e');
        setState(() { clientName = "Client"; });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        title: Text(
          "Bonjour, $clientName 👋",
          style: const TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 20),
        ),
        actions: [
          // Avatar cliquable
          Padding(
            padding: const EdgeInsets.only(right: 16.0),
            child: GestureDetector(
              onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ClientProfilScreen()));
              },
              child: CircleAvatar(
                radius: 22,
                backgroundColor: primaryColor.withOpacity(0.1),
                backgroundImage: photoUrl != null ? NetworkImage(photoUrl!) : null,
                child: photoUrl == null ? Icon(Icons.person, color: primaryColor.withOpacity(0.7), size: 24) : null,
              ),
            ),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Votre situation en un coup d'œil",
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: textColor,
                  ),
            ),
            const SizedBox(height: 24),

            // NOUVEAU : Carte pour la dernière facture (dépend de clientId)
            if (clientId != null)
              _buildDerniereFactureCard(clientId!),
            
            // ⬅️ Affiche un message d'attente si le clientId n'est pas encore chargé
            if (clientId == null)
              const Center(child: Padding(
                padding: EdgeInsets.all(16.0),
                child: Text("Chargement de votre profil client...", style: TextStyle(color: subtleTextColor)),
              )),

            const SizedBox(height: 32),
            
            _buildInfoCard(
              icon: Icons.receipt_long,
              title: "Toutes mes Factures",
              subtitle: "Consultez l'historique de vos factures",
              color: primaryColor,
              onTap: () {
                // ⬅️ CORRECTION : S'assurer que l'on passe le clientId, et ne naviguer que s'il est disponible
                if (clientId != null) {
                   Navigator.of(context).push(MaterialPageRoute(
                     builder: (context) => ClientFacturesScreen(),
                   ));
                }
              },
            ),
            const SizedBox(height: 16),
            _buildInfoCard(
              icon: Icons.receipt, // Icône pour les reçus
              title: "Mes Reçus",
              subtitle: "Consultez vos preuves de paiement",
              color: successColor, // Couleur verte pour les paiements réussis
              onTap: () {
                // ⬅️ CORRECTION: Le bloc `if (clientId != null)` est ce qui empêche la navigation
                if (clientId != null) {
                  Navigator.of(context).push(MaterialPageRoute(
                    builder: (context) => ClientRecusScreen(clientId: clientId!),
                  ));
                }
              },
            ),
            
            const SizedBox(height: 16),
            _buildInfoCard(
              icon: Icons.person,
              title: "Mon Profil",
              subtitle: "Consultez et modifiez vos informations",
              color: Colors.blueAccent,
                onTap: () {
                Navigator.of(context).push(MaterialPageRoute(builder: (context) => const ClientProfilScreen()));
              },
            ),
              const SizedBox(height: 16),
              _buildInfoCard(
              icon: Icons.logout,
              title: "Déconnexion",
              subtitle: "Se déconnecter de votre compte",
              color: dangerColor,
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  if (mounted) {
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
                      (route) => false,
                    );
                  }
                },
            ),
          ],
        ),
      ),
    );
  }

  // NOUVEAU WIDGET : Pour afficher la dernière facture
  Widget _buildDerniereFactureCard(String clientId) {
    // ... (code inchangé, utilise déjà clientId)
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('factures')
          .where('clientId', isEqualTo: clientId)
          .orderBy('dateEmission', descending: true)
          .limit(1)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: primaryColor));
        }
        if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
          return const Text("Aucune facture récente.");
        }
        
        final facture = snapshot.data!.docs.first;
        final data = facture.data() as Map<String, dynamic>;
        final statut = data['statut'] ?? 'N/A';
          Color statusColor;
        switch (statut) {
          case 'payée': statusColor = successColor; break;
          case 'en retard': statusColor = dangerColor; break;
          default: statusColor = primaryColor;
        }

        return Card(
          elevation: 2,
          color: statusColor,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          child: InkWell(
            onTap: () {
                Navigator.of(context).push(MaterialPageRoute(
                builder: (context) => ClientFactureDetailScreen(factureData: data),
              ));
            },
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Dernière Facture (${data['periode']})", style: const TextStyle(color: Colors.white, fontSize: 16)),
                  const SizedBox(height: 8),
                  Text(
                    '${NumberFormat("#,##0", "fr_FR").format(data['montantTotal'] ?? 0)} F CFA',
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 32),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        "Statut : ${statut.toUpperCase()}",
                        style: TextStyle(color: Colors.white.withOpacity(0.9), fontWeight: FontWeight.bold),
                      ),
                        Text(
                        "Voir les détails >",
                        style: TextStyle(color: Colors.white.withOpacity(0.9)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        side: const BorderSide(color: borderColor),
        borderRadius: BorderRadius.circular(12)
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: color.withOpacity(0.1),
                child: Icon(icon, color: color, size: 24),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
                    const SizedBox(height: 4),
                    Text(subtitle, style: const TextStyle(color: subtleTextColor)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, color: subtleTextColor, size: 16),
            ],
          ),
        ),
      ),
    );
  }
}