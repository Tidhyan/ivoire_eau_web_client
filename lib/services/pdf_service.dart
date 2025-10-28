// lib/services/pdf_service.dart

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class PdfService {
  // --- PALETTE DE COULEURS (selon le modèle de l'image) ---
  static const PdfColor primaryColor = PdfColor.fromInt(0xFF007EAA); // Bleu principal pour le logo et les lignes
  static const PdfColor plusColor = PdfColor.fromInt(0xFFB2CB41);      // Vert-jaune pour le "+" du logo
  static const PdfColor titleBgColor = PdfColor.fromInt(0xFFE0F7FA); // Bleu très clair pour le fond du titre FACTURE
  static const PdfColor clientFrameBg = PdfColor.fromInt(0xFFF8FBFD); // Fond très clair pour le cadre client
  static const PdfColor clientFrameBorder = PdfColor.fromInt(0xFFDDEEFF); // Bordure pour le cadre client
  static const PdfColor tableHeaderBg = PdfColor.fromInt(0xFFE0F7FA); // Fond pour l'entête du tableau
  static const PdfColor totalPayBg = PdfColor.fromInt(0xFFE0F7FA);    // Fond pour le total à payer
  static const PdfColor footerDivider = PdfColor.fromInt(0xFF007EAA); // Ligne de séparation en bas
  static const PdfColor dateLimiteColor = PdfColor.fromInt(0xFF00A2E8); // Bleu pour la date limite

  static const PdfColor textColor = PdfColor.fromInt(0xFF333333);    // Texte sombre général
  static const PdfColor subtleTextColor = PdfColor.fromInt(0xFF666666); // Texte plus clair général

  // MODIFIÉ : La fonction accepte maintenant les infos de l'agent en paramètres nommés et requis
  Future<Uint8List> genererFacturePdf(
    Map<String, dynamic> factureData, {
    required String agentNom,
    required String agentNumero,
  }) async {
    final pdf = pw.Document();

    // --- CHARGEMENT DES RESSOURCES (POLICES ET IMAGES) ---
    final fontRegular = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Regular.ttf'));
    final fontBold = pw.Font.ttf(await rootBundle.load('assets/fonts/Roboto-Bold.ttf'));
    
    // Images
    final ByteData logoDropData = await rootBundle.load('assets/images/logo_drop.png');
    final Uint8List logoDropBytes = logoDropData.buffer.asUint8List();
    final pw.ImageProvider logoDropImage = pw.MemoryImage(logoDropBytes);

    final ByteData bgWatermarkData = await rootBundle.load('assets/images/background_watermark.png');
    final Uint8List bgWatermarkBytes = bgWatermarkData.buffer.asUint8List();
    final pw.ImageProvider bgWatermarkImage = pw.MemoryImage(bgWatermarkBytes);

    // --- EXTRACTION ET PRÉPARATION DES DONNÉES ---
    final clientNom = factureData['clientNom']?.toString() ?? 'N/A';
    final clientId = factureData['clientId']?.toString() ?? 'N/A';
    
    final clientDoc = await FirebaseFirestore.instance.collection('clients').doc(clientId).get();
    final clientAdresseDetail = clientDoc.data()?['adresse'] ?? 'Adresse non fournie';
    final clientTelephone = clientDoc.data()?['telephone'] ?? 'N/A';
    
    final factureId = factureData['factureId']?.toString() ?? 'N/A';
    final periode = factureData['periode']?.toString() ?? 'N/A';
    final numCompteur = factureData['numCompteur']?.toString() ?? 'N/A';
    final indexAncien = factureData['indexAncien'] ?? 0;
    final indexNouveau = factureData['indexNouveau'] ?? 0;
    final consommationM3 = factureData['consommation_m3'] ?? 0;
    final prixM3 = factureData['prixM3'] ?? 0;
    final montantTotal = factureData['montantTotal'] ?? 0;

    final entretien = factureData['entretien'] ?? 0;
    final tva = factureData['tva'] ?? 0;
    final impaye = factureData['impaye'] ?? 0;

    final sousTotalCalcul = montantTotal;
    final totalAPayer = sousTotalCalcul + entretien + tva + impaye;

    DateTime dateEmission = (factureData['dateEmission'] as Timestamp).toDate();
    final dateLimitePaiement = dateEmission.add(const Duration(days: 10));
    final dateFormat = DateFormat('dd/MM/yyyy', 'fr_FR');
    final dateEmissionStr = dateFormat.format(dateEmission);
    final dateLimiteStr = dateFormat.format(dateLimitePaiement);

    final formatCurrency = NumberFormat("#,##0", "fr_FR");

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.fromLTRB(35, 25, 35, 25),
        theme: pw.ThemeData.withFont(base: fontRegular, bold: fontBold),
        build: (pw.Context context) {
          return pw.Stack(
            children: [
              pw.Positioned(
                right: 0,
                bottom: 50,
                child: pw.Opacity(
                  opacity: 0.1,
                  child: pw.Image(bgWatermarkImage, height: 400),
                ),
              ),
              
              pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  _buildHeader(logoDropImage),
                  pw.SizedBox(height: 25),
                  _buildTitle(),
                  pw.SizedBox(height: 25),
                  _buildClientAndInvoiceInfo(
                    factureId: factureId,
                    dateEmissionStr: dateEmissionStr,
                    periode: periode,
                    clientNom: clientNom,
                    clientAdresseDetail: clientAdresseDetail,
                    numCompteur: numCompteur,
                    clientTelephone: clientTelephone,
                    // MODIFIÉ : On passe les nouvelles informations de l'agent
                    agentNom: agentNom,
                    agentNumero: agentNumero,
                  ),
                  pw.SizedBox(height: 25),

                  _buildConsumptionTable(
                    indexAncien: indexAncien.toString(),
                    indexNouveau: indexNouveau.toString(),
                    consommationM3: consommationM3.toString(),
                    tarifUnitaire: formatCurrency.format(prixM3),
                    montant: formatCurrency.format(montantTotal),
                  ),
                  pw.SizedBox(height: 20),
                  
                  _buildBillingDetails(
                    formatCurrency: formatCurrency,
                    entretien: entretien,
                    sousTotal: sousTotalCalcul,
                    tva: tva,
                    impaye: impaye,
                    totalAPayer: totalAPayer
                  ),
                  pw.SizedBox(height: 20),
                  _buildDueDate(dateLimiteStr),
                  pw.Spacer(),
                  _buildPaymentInfo(),
                  pw.SizedBox(height: 10),
                  _buildFooter(),
                ],
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  // Dans la classe PdfService, ajoute cette fonction complète

Future<Uint8List> genererRapportFacturesPdf(List<QueryDocumentSnapshot> factures) async {
  final pdf = pw.Document();
  final dateFormat = DateFormat('dd/MM/yyyy', 'fr_FR');

  // Prépare les données pour le tableau
  final List<List<String>> tableData = factures.map((doc) {
    final data = doc.data() as Map<String, dynamic>?;
    if (data == null) return List.filled(6, 'Erreur');

    final periode = data['periode']?.toString() ?? 'N/A';
    final clientNom = data['clientNom']?.toString() ?? 'N/A';
    final numCompteur = data['numCompteur']?.toString() ?? 'N/A';
    final montantTotal = (data['montantTotal'] ?? 0).toString();
    final statut = data['statut']?.toString() ?? 'N/A';
    
    String dateEmissionStr = 'N/A';
    if (data['dateEmission'] is Timestamp) {
      dateEmissionStr = dateFormat.format((data['dateEmission'] as Timestamp).toDate());
    }

    return [periode, clientNom, numCompteur, montantTotal, statut, dateEmissionStr];
  }).toList();

  pdf.addPage(
    pw.MultiPage(
      pageFormat: PdfPageFormat.a4.landscape,
      header: (pw.Context context) => pw.Header(
        child: pw.Text('Rapport de Facturation - IVOIRE EAU+', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18, color: primaryColor)),
      ),
      build: (pw.Context context) {
        return [
          pw.Table.fromTextArray(
            headers: ['Période', 'Client', 'Compteur', 'Montant (F CFA)', 'Statut', 'Date Émission'],
            data: tableData,
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            cellStyle: const pw.TextStyle(fontSize: 10),
            cellAlignments: {
              0: pw.Alignment.centerLeft, 1: pw.Alignment.centerLeft, 2: pw.Alignment.center,
              3: pw.Alignment.centerRight, 4: pw.Alignment.center, 5: pw.Alignment.center,
            },
          ),
        ];
      },
    ),
  );
  return pdf.save();
}

  

  // --- WIDGETS DE DESIGN ---

  pw.Widget _buildHeader(pw.ImageProvider logoImage) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              children: [
                pw.Image(logoImage, width: 35),
                pw.SizedBox(width: 5),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.RichText(
                      text: pw.TextSpan(
                        style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 18, color: primaryColor),
                        children: [
                          const pw.TextSpan(text: 'IVOIRE EAU'),
                          pw.TextSpan(
                            text: '+',
                            style: pw.TextStyle(color: plusColor, fontSize: 22),
                          ),
                        ],
                      ),
                    ),
                    pw.Text('Votre eau à portée de main', style: const pw.TextStyle(fontSize: 8, color: subtleTextColor)),
                  ]
                )
              ]
            ),
          ]
        ),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text('Adresse : Abadjin-Kouté, Abidjan - Côte d\'Ivoire', style: const pw.TextStyle(fontSize: 9, color: subtleTextColor)),
            pw.Text('Tél. : +225 07 47 133 967 | Email : contact@ivoireeauplus.com', style: const pw.TextStyle(fontSize: 9, color: subtleTextColor)),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildTitle() {
    return pw.Center(
      child: pw.Container(
        padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 40),
        decoration: const pw.BoxDecoration(color: titleBgColor),
        child: pw.Text('FACTURE', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 16, color: textColor)),
      ),
    );
  }

  // MODIFIÉ : La fonction accepte et affiche maintenant les infos de l'agent
  pw.Widget _buildClientAndInvoiceInfo({
      required String factureId, required String dateEmissionStr, required String periode,
      required String clientNom, required String clientAdresseDetail, required String numCompteur, required String clientTelephone,
      // NOUVEAU : Ajout des paramètres de l'agent
      required String agentNom, required String agentNumero
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text('FACTURE N° $factureId', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.SizedBox(height: 5),
            pw.Text('Date : $dateEmissionStr', style: const pw.TextStyle(fontSize: 10)),
            pw.Text('Période : $periode', style: const pw.TextStyle(fontSize: 10)),
          ]
        ),
        pw.SizedBox(width: 30),

        pw.Expanded(
          child: pw.Container(
            padding: const pw.EdgeInsets.all(8),
            decoration: pw.BoxDecoration(
              color: clientFrameBg,
              border: pw.Border.all(color: clientFrameBorder, width: 0.5),
            ),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                  pw.Text("Client :", style: const pw.TextStyle(fontSize: 10)),
                  pw.SizedBox(height: 2),
                  pw.Text(clientNom, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  pw.Text("Maison N° - $clientAdresseDetail", style: const pw.TextStyle(fontSize: 10)),
                  pw.Text("Numéro d'abonné : $numCompteur", style: const pw.TextStyle(fontSize: 10)),
                  pw.Text('Téléphone (whatsapp) : $clientTelephone', style: const pw.TextStyle(fontSize: 10)),
                  
                  // --- NOUVELLES LIGNES POUR L'AGENT ---
                  pw.Divider(height: 10, color: clientFrameBorder),
                  pw.Text("Votre agent :", style: const pw.TextStyle(fontSize: 10)),
                  pw.Text(agentNom, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                  pw.Text('Contact agent : $agentNumero', style: const pw.TextStyle(fontSize: 10)),
              ]
            )
          )
        ),
      ]
    );
  }
  
  pw.Widget _buildConsumptionTable({
    required String indexAncien, required String indexNouveau, required String consommationM3,
    required String tarifUnitaire, required String montant
  }) {
    return pw.Table.fromTextArray(
      cellAlignments: {
        0: pw.Alignment.center, 1: pw.Alignment.center, 2: pw.Alignment.center,
        3: pw.Alignment.center, 4: pw.Alignment.center,
      },
      headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 9, color: textColor),
      headerDecoration: const pw.BoxDecoration(color: tableHeaderBg),
      cellPadding: const pw.EdgeInsets.all(5),
      cellStyle: const pw.TextStyle(fontSize: 9),
      columnWidths: {
        0: const pw.FlexColumnWidth(1.2),
        1: const pw.FlexColumnWidth(1.2),
        2: const pw.FlexColumnWidth(1.2),
        3: const pw.FlexColumnWidth(1.2),
        4: const pw.FlexColumnWidth(1),
      },
      headers: ['Index précédent', 'Index nouveau', 'Consommation (m³)', 'Tarif unitaire (FCFA)', 'Montant (FCFA)'],
      data: [
        [indexAncien, indexNouveau, consommationM3, tarifUnitaire, montant],
      ],
    );
  }

  pw.Widget _buildBillingDetails({
    required NumberFormat formatCurrency, required num entretien, required num sousTotal,
    required num tva, required num impaye, required num totalAPayer,
  }) {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Spacer(),
        pw.SizedBox(
          width: 250,
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.end,
            children: [
              _buildFacturationRow('Entretien :', formatCurrency.format(entretien)),
              _buildFacturationRow('Sous-total :', formatCurrency.format(sousTotal)),
              _buildFacturationRow('TVA (0%) :', formatCurrency.format(tva)),
              _buildFacturationRow('Impayé :', formatCurrency.format(impaye)),
              pw.SizedBox(height: 8),
              pw.Container(
                decoration: pw.BoxDecoration(
                  color: totalPayBg,
                  border: pw.Border.all(color: primaryColor, width: 0.5),
                ),
                padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text('TOTAL À PAYER :', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
                    pw.Text('${formatCurrency.format(totalAPayer)} FCFA', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 12)),
                  ]
                )
              )
            ]
          )
        ),
      ]
    );
  }
  
  pw.Widget _buildFacturationRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label, style: const pw.TextStyle(fontSize: 10)),
          pw.Text(value, style: const pw.TextStyle(fontSize: 10)),
        ]
      )
    );
  }

  pw.Widget _buildDueDate(String dateLimiteStr) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Row(
          children: [
            pw.Text('DATE LIMITE DE PAIEMENT : ', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
            pw.Container(
              color: dateLimiteColor,
              padding: const pw.EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              child: pw.Text(dateLimiteStr, style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10, color: PdfColors.white)),
            ),
          ]
        ),
        pw.SizedBox(height: 5),
        pw.Text('*En cas de retard, une pénalité de 10% du montant total sera ajoutée à votre facture.', 
          style: const pw.TextStyle(color: subtleTextColor, fontSize: 8),
        ),
      ]
    );
  }

  pw.Widget _buildPaymentInfo() {
    return pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Modes de paiement :', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              pw.SizedBox(height: 5),
              _buildPaymentListItem('Espèces (à la caisse du siège d\'ivoire construction)'),
              _buildPaymentListItem('Moov Money et Wave : +225 01 41 590 003'),
              _buildPaymentListItem('Orange Money : +225 07 47 133 967'),
              pw.SizedBox(height: 5),
              pw.Text('*Après paiement, prière d\'envoyer le reçu via \nWhatsApp au numéro d\'envoi ', style: const pw.TextStyle(fontSize: 8, color: subtleTextColor)),
            ]
          )
        ),
        pw.SizedBox(width: 20),
        pw.Expanded(
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Text('Services en ligne', style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 10)),
              pw.SizedBox(height: 5),
              _buildPaymentListItem('Visitez la plateforme : www.ivoireeauplus.com'),
              _buildPaymentListItem('Accédez à votre espace client'),
              _buildPaymentListItem('Consultez vos factures'),
              _buildPaymentListItem('Suivez l\'historique de votre consommation'),
              _buildPaymentListItem('Téléchargez l\'application'),
            ]
          )
        )
      ]
    );
  }

  pw.Widget _buildPaymentListItem(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Text(text, style: const pw.TextStyle(fontSize: 9)),
    );
  }

  pw.Widget _buildFooter() {
    return pw.Column(
      children: [
        pw.Divider(color: footerDivider, thickness: 1),
        pw.SizedBox(height: 5),
        pw.Row(
          mainAxisAlignment: pw.MainAxisAlignment.center,
          children: [
            pw.Text('Merci de votre confiance – Ivoire Eau+, Votre eau à portée de main',
              style: const pw.TextStyle(fontSize: 9, color: subtleTextColor),
            ),
          ]
        ),
      ]
    );
  }
}