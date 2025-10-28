// lib/screens/client/client_recu_detail_screen.dart

import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../../services/recu_pdf_service.dart'; // On utilise le service de reçu

// --- PALETTE DE COULEURS ---
const Color primaryColor = Color(0xFF007EAA);
const Color successColor = Color(0xFF16A34A);
const Color textColor = Color(0xFF1E293B);
const Color subtleTextColor = Color(0xFF64748B);
const Color backgroundColor = Color(0xFFF8F9FA);

class ClientRecuDetailScreen extends StatelessWidget {
  final Map<String, dynamic> recuData;
  const ClientRecuDetailScreen({super.key, required this.recuData});

  @override
  Widget build(BuildContext context) {
    // Extraction des données du reçu
    final datePaiement = (recuData['datePaiement'] as Timestamp).toDate();
    final clientNom = recuData['clientNom']?.toString() ?? 'N/A';
    final montantPaye = recuData['montantPaye'] ?? 0;
    final factureId = recuData['factureId']?.toString() ?? 'N/A';
    final agentNom = recuData['agentNom']?.toString() ?? 'N/A';

    final formatter = NumberFormat("#,##0", "fr_FR");

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Détail du Reçu', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: textColor),
        elevation: 1,
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            elevation: 2,
            shadowColor: Colors.black.withOpacity(0.1),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: CircleAvatar(
                      radius: 30,
                      backgroundColor: successColor.withOpacity(0.1),
                      child: const Icon(Icons.check_circle, color: successColor, size: 40),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Center(
                    child: Text(
                      "Paiement Confirmé",
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: successColor),
                    ),
                  ),
                  const Divider(height: 40),
                  _buildDetailRow("Client", clientNom),
                  _buildDetailRow("Montant Payé", "${formatter.format(montantPaye)} F CFA", isHighlighted: true),
                  _buildDetailRow("Date de paiement", DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(datePaiement)),
                  _buildDetailRow("Référence Facture", factureId.substring(0, 8).toUpperCase()),
                  _buildDetailRow("Paiement reçu par", agentNom),
                ],
              ),
            ),
          ),
        ],
      ),
      // Bouton flottant pour le téléchargement
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          showDialog(
            context: context,
            barrierDismissible: false,
            builder: (context) => const Center(child: CircularProgressIndicator()),
          );
          try {
            final pdfData = await RecuPdfService().genererRecuPdf(recuData);
            if (context.mounted) Navigator.of(context).pop();
            await Printing.sharePdf(bytes: pdfData, filename: 'recu-$factureId.pdf');
          } catch (e) {
            if (context.mounted) Navigator.of(context).pop();
            if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur: $e"), backgroundColor: Colors.red));
          }
        },
        label: const Text("Télécharger le Reçu"),
        icon: const Icon(Icons.download),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
    );
  }

  // Widget helper pour afficher une ligne de détail
  Widget _buildDetailRow(String label, String value, {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: subtleTextColor, fontSize: 15)),
          Text(
            value,
            style: TextStyle(
              color: isHighlighted ? successColor : textColor,
              fontWeight: FontWeight.bold,
              fontSize: 15,
            ),
          ),
        ],
      ),
    );
  }
}