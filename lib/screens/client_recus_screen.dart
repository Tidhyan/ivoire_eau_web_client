// lib/screens/client/client_recus_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
// On utilise le service de reçu
// Pour la navigation
import 'client_recu_detail_screen.dart'; // Pour la navigation

// --- PALETTE DE COULEURS ---
const Color primaryColor = Color(0xFF007EAA);
const Color successColor = Color(0xFF16A34A);
const Color textColor = Color(0xFF1E293B);
const Color subtleTextColor = Color(0xFF64748B);
const Color dangerColor = Color(0xFFDC2626);

class ClientRecusScreen extends StatelessWidget {
  // CORRECTION : La page doit recevoir l'ID du document client, pas le chercher elle-même.
  final String clientId;
  const ClientRecusScreen({super.key, required this.clientId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text("Mes Reçus", style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 1,
        iconTheme: const IconThemeData(color: textColor),
      ),
      body: StreamBuilder<QuerySnapshot>(
        // CORRECTION : Le 'where' utilise maintenant le 'clientId' reçu en paramètre.
        stream: FirebaseFirestore.instance
            .collection('recus')
            .where('clientId', isEqualTo: clientId)
            .orderBy('datePaiement', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
             return Center(child: Text("Une erreur est survenue: ${snapshot.error}"));
          }
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("Aucun reçu de paiement trouvé."));
          }

          final recus = snapshot.data!.docs;
          return ListView.builder(
            padding: const EdgeInsets.all(16.0),
            itemCount: recus.length,
            itemBuilder: (context, index) {
              final recuDoc = recus[index];
              final recuData = recuDoc.data() as Map<String, dynamic>;
              final datePaiement = (recuData['datePaiement'] as Timestamp).toDate();

              return Card(
                elevation: 2,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: successColor, child: Icon(Icons.check, color: Colors.white)),
                  title: Text("Paiement de ${NumberFormat("#,##0", "fr_FR").format(recuData['montantPaye'] ?? 0)} F CFA", style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("Effectué le: ${DateFormat('dd MMMM yyyy', 'fr_FR').format(datePaiement)}"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: subtleTextColor),
                  onTap: () async {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (context) => const Center(child: CircularProgressIndicator()),
                    );
                    try {
                      final String? factureId = recuData['factureId'];
                      if (factureId == null) throw Exception("Référence de facture manquante.");

                      final factureDoc = await FirebaseFirestore.instance.collection('factures').doc(factureId).get();
                      if (!factureDoc.exists) throw Exception("Facture associée introuvable.");
                      
                      final factureData = factureDoc.data() as Map<String, dynamic>;

                      if (context.mounted) Navigator.of(context).pop();

                      if (context.mounted) {
                           Navigator.of(context).push(MaterialPageRoute(
                           builder: (context) => ClientRecuDetailScreen(recuData: recuData),
                          ));
                      }
                    } catch (e) {
                      if (context.mounted) Navigator.of(context).pop();
                      if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur: $e"), backgroundColor: dangerColor));
                    }
                  },
                ),
              );
            },
          );
        },
      ),
    );
  }
}