// lib/screens/client/client_factures_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:intl/intl.dart';
import 'client_facture_detail_screen.dart'; // <-- Nouvel import

// --- PALETTE DE COULEURS ---
const Color primaryColor = Color(0xFF007EAA);
const Color successColor = Color(0xFF16A34A);
const Color backgroundColor = Color(0xFFF8F9FA);
const Color textColor = Color(0xFF1E293B);
const Color dangerColor = Color(0xFFDC2626);
const Color subtleTextColor = Color(0xFF64748B);
const Color borderColor = Color(0xFFE2E8F0);
const Color enAttente = Color(0xFFF97316);

class ClientFacturesScreen extends StatefulWidget {
  const ClientFacturesScreen({super.key});

  @override
  State<ClientFacturesScreen> createState() => _ClientFacturesScreenState();
}

class _ClientFacturesScreenState extends State<ClientFacturesScreen> {
  Future<String?>? _clientIdFuture;

  @override
  void initState() {
    super.initState();
    _clientIdFuture = _fetchClientId();
  }

  Future<String?> _fetchClientId() async {
    final String? userId = FirebaseAuth.instance.currentUser?.uid;
    if (userId == null) return null;

    final querySnapshot = await FirebaseFirestore.instance
        .collection('clients')
        .where('authUid', isEqualTo: userId)
        .limit(1)
        .get();
        
    if (querySnapshot.docs.isNotEmpty) {
      return querySnapshot.docs.first.id;
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Mes Factures', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: textColor),
      ),
      body: FutureBuilder<String?>(
        future: _clientIdFuture,
        builder: (context, clientIdSnapshot) {
          if (clientIdSnapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: primaryColor));
          }
          if (clientIdSnapshot.hasError || !clientIdSnapshot.hasData || clientIdSnapshot.data == null) {
            return const Center(child: Text("Impossible de lier votre compte à un profil client."));
          }

          final String clientId = clientIdSnapshot.data!;

          return StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('factures')
                .where('clientId', isEqualTo: clientId)
                .orderBy('dateEmission', descending: true)
                .snapshots(),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator(color: primaryColor));
              }
              if (snapshot.hasError) {
                return const Center(child: Text("Erreur de chargement des factures."));
              }
              if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                return const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long, size: 80, color: subtleTextColor),
                      SizedBox(height: 16),
                      Text("Aucune facture trouvée", style: TextStyle(color: subtleTextColor, fontSize: 18)),
                    ],
                  )
                );
              }

              final factures = snapshot.data!.docs;

              return ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: factures.length,
                itemBuilder: (context, index) {
                  final data = factures[index].data() as Map<String, dynamic>;
                  return _FactureCard(factureData: data);
                },
              );
            },
          );
        },
      ),
    );
  }
}


class _FactureCard extends StatelessWidget {
  final Map<String, dynamic> factureData;

  const _FactureCard({required this.factureData});

  @override
  Widget build(BuildContext context) {
    final dateEmission = (factureData['dateEmission'] as Timestamp).toDate();
    final statut = factureData['statut'] ?? 'N/A';
    
    Color statusColor;
    switch (statut) {
      case 'payée': statusColor = successColor; break;
      case 'en retard': statusColor = dangerColor; break;
      default: statusColor = enAttente;
    }

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(side: const BorderSide(color: borderColor), borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          // --- ACTION AJOUTÉE ICI ---
          Navigator.of(context).push(MaterialPageRoute(
            builder: (context) => ClientFactureDetailScreen(factureData: factureData),
          ));
        },
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
          leading: CircleAvatar(
            backgroundColor: statusColor.withOpacity(0.1),
            child: Icon(statut == 'payée' ? Icons.check : Icons.hourglass_empty, color: statusColor),
          ),
          title: Text("Facture de ${factureData['periode']}", style: const TextStyle(fontWeight: FontWeight.bold)),
          subtitle: Text(DateFormat('d MMMM yyyy', 'fr_FR').format(dateEmission)),
          trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: subtleTextColor),
        ),
      ),
    );
  }
}