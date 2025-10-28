// lib/screens/client/client_facture_detail_screen.dart

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:printing/printing.dart';
import '../../services/pdf_service.dart'; // Assure-toi que le chemin est correct

// --- PALETTE DE COULEURS ---
const Color primaryColor = Color(0xFF007EAA);
const Color backgroundColor = Color(0xFFF8F9FA);
const Color textColor = Color(0xFF1E293B);
const Color subtleTextColor = Color(0xFF64748B);
const Color successColor = Color(0xFF16A34A); // Ajouté pour le style

class ClientFactureDetailScreen extends StatelessWidget {
  final Map<String, dynamic> factureData;
  const ClientFactureDetailScreen({super.key, required this.factureData});

  @override
  Widget build(BuildContext context) {
    // Extraction sécurisée des données
    final dateEmission = (factureData['dateEmission'] as Timestamp).toDate();
    final clientNom = factureData['clientNom']?.toString() ?? 'N/A';
    final periode = factureData['periode']?.toString() ?? 'N/A';
    final numCompteur = factureData['numCompteur']?.toString() ?? 'N/A';
    final ancienIndex = factureData['indexAncien'] ?? 0;
    final nouvelIndex = factureData['indexNouveau'] ?? 0;
    final consommation = factureData['consommation_m3'] ?? 0;
    final prixM3 = factureData['prixM3'] ?? 0;
    final montantTotal = factureData['montantTotal'] ?? 0;

    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Détail de la Facture', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: textColor),
      ),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Card(
            elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Facture pour $periode", style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: primaryColor)),
                  const SizedBox(height: 8),
                  Text("Émise le ${DateFormat('d MMMM yyyy', 'fr_FR').format(dateEmission)}", style: const TextStyle(color: subtleTextColor)),
                  const Divider(height: 32),
                  _buildDetailRow("Client", clientNom),
                  _buildDetailRow("Numéro de Compteur", numCompteur),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Détail de la Consommation", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  _buildDetailRow("Ancien Index", "$ancienIndex m³"),
                  _buildDetailRow("Nouvel Index", "$nouvelIndex m³"),
                  _buildDetailRow("Consommation", "$consommation m³", isHighlighted: true),
                  _buildDetailRow("Prix par m³", "${NumberFormat("#,##0", "fr_FR").format(prixM3)} F CFA"),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            color: textColor,
            elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text("Montant :", style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold, color: Colors.white)),
                  Text(
                    '${NumberFormat("#,##0", "fr_FR").format(montantTotal)} F CFA',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: Colors.white)
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          // --- CORRECTION ICI ---
          // 1. On extrait les informations de l'agent depuis les données de la facture
          final String agentNom = factureData['agentNom'] ?? 'Agent non spécifié';
          final String agentNumero = factureData['agentNumero'] ?? 'N/A';

          final PdfService pdfService = PdfService();
          
          // 2. On passe toutes les informations requises à la fonction
          final Uint8List pdfData = await pdfService.genererFacturePdf(
            factureData,
            agentNom: agentNom,
            agentNumero: agentNumero,
          );
          
          await Printing.sharePdf(bytes: pdfData, filename: 'facture-$periode.pdf');
        },
        label: const Text("Télécharger PDF"),
        icon: const Icon(Icons.download),
        backgroundColor: primaryColor,
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildDetailRow(String label, String value, {bool isHighlighted = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: subtleTextColor, fontSize: 16)),
          Text(
            value,
            style: TextStyle(
              color: isHighlighted ? primaryColor : textColor,
              fontWeight: FontWeight.bold,
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }
}