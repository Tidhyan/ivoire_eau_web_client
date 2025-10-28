// lib/screens/admin/pdf_viewer_screen.dart

import 'package:flutter/material.dart';
import 'package:printing/printing.dart';
import '../../services/pdf_service.dart'; // Assure-toi que le chemin est correct

class PdfViewerScreen extends StatelessWidget {
  final Map<String, dynamic> factureData;

  const PdfViewerScreen({super.key, required this.factureData});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Facture: ${factureData['periode'] ?? ''}"),
      ),
      body: PdfPreview(
        build: (format) {
          // On lit les infos de l'agent DIRECTEMENT depuis les données de la facture
          final String agentNom = factureData['agentNom'] ?? 'Agent Inconnu';
          final String agentNumero = factureData['agentNumero'] ?? 'N/A';
          
          // On appelle le service avec les bonnes informations
          return PdfService().genererFacturePdf(
            factureData,
            agentNom: agentNom,
            agentNumero: agentNumero,
          );
        },
      ),
    );
  }
}