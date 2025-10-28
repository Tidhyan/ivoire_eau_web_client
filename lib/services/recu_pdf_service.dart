// lib/services/recu_pdf_service.dart

import 'package:flutter/services.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class RecuPdfService {
  // --- PALETTE DE COULEURS DU NOUVEAU DESIGN ---
  static const PdfColor primaryColor = PdfColor.fromInt(0xFF007EAA);
  static const PdfColor plusColor = PdfColor.fromInt(0xFFB2CB41);
  static const PdfColor successColor = PdfColor.fromInt(0xFF16A34A);
  static const PdfColor dangerColor = PdfColor.fromInt(0xFFDC2626);
  static const PdfColor lightGreyBg = PdfColor.fromInt(0xFFF1F5F9); // Gris clair pour les fonds de tableau
  static const PdfColor headerGreen = PdfColor.fromInt(0xFF8CC63F); // Vert de la courbe en en-tête
  static const PdfColor textColor = PdfColor.fromInt(0xFF334155);
  static const PdfColor subtleTextColor = PdfColor.fromInt(0xFF64748B);

  Future<Uint8List> genererRecuPdf(Map<String, dynamic> recuData) async {
    final pdf = pw.Document();

    // --- CHARGEMENT DES IMAGES DEPUIS LES ASSETS ---

    final ByteData logoData = await rootBundle.load('assets/images/logo.png');
    final pw.MemoryImage logoImage = pw.MemoryImage(logoData.buffer.asUint8List());

    final ByteData watermarkData = await rootBundle.load('assets/images/background_watermark.png');
    final pw.MemoryImage watermarkImage = pw.MemoryImage(watermarkData.buffer.asUint8List());

    // --- EXTRACTION DES DONNÉES DYNAMIQUES ---
    final String clientNom = recuData['clientNom'] ?? 'N/A';
    final String agentNom = recuData['agentNom'] ?? 'N/A';
    final String clientAdresse = recuData['clientAdresse'] ?? 'Non spécifiée';
    final String clientContact = recuData['clientContact'] ?? 'Non spécifié';

    final double montantPaye = (recuData['montantPaye'] ?? 0.0).toDouble();
    final DateTime datePaiement = (recuData['datePaiement'] as Timestamp).toDate();

    final int indexPrecedent = recuData['indexPrecedent'] ?? 0;
    final int indexActuel = recuData['indexActuel'] ?? 0;
    final int consommation = indexActuel - indexPrecedent;
    final double tarifUnitaire = (recuData['tarifUnitaire'] ?? 0.0).toDouble();
    final double montantTotalFacture = (recuData['montantTotal'] ?? 0.0).toDouble();
    final double resteAPayer = montantTotalFacture - montantPaye;

    final formatter = NumberFormat("#,##0", "fr_FR");

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(0), // Pas de marge pour contrôler les décorations
        build: (pw.Context context) {
          return pw.Stack(
            children: [
              // --- DÉCORATIONS DE FOND ---
              _buildBackgroundDecorations(),
              
              // --- FILIGRANE ---
              pw.Center(
                child: pw.Opacity(
                  opacity: 0.05,
                  child: pw.Image(watermarkImage, height: 300),
                ),
              ),

              // --- CONTENU PRINCIPAL ---
              pw.Padding(
                padding: const pw.EdgeInsets.fromLTRB(40, 40, 40, 20),
                child: pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    _buildHeader(logoImage, datePaiement, clientNom, clientAdresse, clientContact),
                    pw.SizedBox(height: 50),
                    pw.Text(
                      "Le présent document confirme l'encaissement du montant indiqué.",
                      style: const pw.TextStyle(fontSize: 9, color: subtleTextColor),
                    ),
                    pw.SizedBox(height: 20),
                    _buildConsumptionTable(formatter, indexPrecedent, indexActuel, consommation, tarifUnitaire, montantTotalFacture),
                    pw.SizedBox(height: 20),
                    _buildTotalsSection(formatter, montantTotalFacture, montantPaye, resteAPayer),
                    pw.Spacer(),
                    _buildConditionsGenerales(),
                    pw.SizedBox(height: 20),
                    pw.Center(
                      child: pw.Text(
                        "Merci de votre confiance – Ivoire Eau+, Votre eau à portée de main. Agent: $agentNom",
                        style: pw.TextStyle(fontSize: 8, color: subtleTextColor, fontStyle: pw.FontStyle.italic),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
    return pdf.save();
  }

  // --- WIDGETS DÉDIÉS POUR CHAQUE SECTION DU DESIGN ---

  pw.Widget _buildBackgroundDecorations() {
    return pw.Stack(
      children: [
        // Courbe verte en haut à gauche
        pw.Positioned(
          top: -100,
          left: -100,
          child: pw.Container(
            width: 300,
            height: 300,
            decoration: const pw.BoxDecoration(
              color: headerGreen,
              shape: pw.BoxShape.circle,
            ),
          ),
        ),
        // Cercle vert en haut à droite
        pw.Positioned(
          top: 30,
          right: -40,
          child: pw.Container(
            width: 80,
            height: 80,
            decoration: pw.BoxDecoration(
              shape: pw.BoxShape.circle,
              border: pw.Border.all(color: headerGreen, width: 10),
            ),
          ),
        ),
        // Points décoratifs en bas à droite
        pw.Positioned(
          bottom: 40,
          right: 40,
          child: pw.Column(
            children: [
              _buildDotRow(3),
              pw.SizedBox(height: 4),
              _buildDotRow(3),
              pw.SizedBox(height: 4),
              _buildDotRow(3),
            ],
          ),
        ),
      ],
    );
  }

  pw.Widget _buildDotRow(int count) {
    return pw.Row(
      children: List.generate(count, (index) => pw.Container(
        width: 4,
        height: 4,
        margin: const pw.EdgeInsets.symmetric(horizontal: 2),
        decoration: const pw.BoxDecoration(color: primaryColor, shape: pw.BoxShape.circle),
      )),
    );
  }

  pw.Widget _buildHeader(pw.MemoryImage logo, DateTime date, String nom, String adr, String contact) {
    return pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Column(
  crossAxisAlignment: pw.CrossAxisAlignment.start,
  children: [
    // La ligne du logo et du titre principal
    pw.Row(
      crossAxisAlignment: pw.CrossAxisAlignment.center, // Pour centrer verticalement la goutte et le texte
      children: [
        pw.Image(logo, width: 40),
        pw.SizedBox(width: 10),
        // On utilise un Column ici pour empiler le titre et le slogan
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start, // Aligne le slogan sous le titre
          children: [
            pw.RichText(
              text: pw.TextSpan(
                style: pw.TextStyle(fontSize: 26, fontWeight: pw.FontWeight.bold, color: textColor),
                children: [
                  const pw.TextSpan(text: 'IVOIRE EAU'),
                  pw.TextSpan(text: '+', style: pw.TextStyle(color: plusColor)),
                ],
              ),
            ),
            pw.SizedBox(height: 2), // Un peu d'espace entre le titre et le slogan
            pw.Text("Votre eau à portée de main", style: pw.TextStyle(fontSize: 10, color: subtleTextColor)),
          ],
        ),
      ],
    ),
  ],
),
        pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.end,
          children: [
            pw.Text(DateFormat('dd/MM/yy').format(date), style: const pw.TextStyle(fontSize: 10, color: subtleTextColor)),
            pw.SizedBox(height: 10),
            pw.Text("REÇU DE PAIEMENT", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold, color: primaryColor)),
            pw.SizedBox(height: 10),
            pw.Text("CLIENT: $nom", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 11)),
            pw.Text(contact, style: const pw.TextStyle(fontSize: 10, color: subtleTextColor)),
            pw.Text(adr, style: const pw.TextStyle(fontSize: 10, color: subtleTextColor)),
          ],
        ),
      ],
    );
  }

  pw.Widget _buildConsumptionTable(NumberFormat f, int idxP, int idxA, int conso, double tarif, double total) {
    return pw.Container(
      decoration: pw.BoxDecoration(
        border: pw.Border(top: pw.BorderSide(color: primaryColor), bottom: pw.BorderSide(color: PdfColors.grey400)),
      ),
      child: pw.Table(
        children: [
          pw.TableRow(
            children: [
              _buildHeaderCell('INDEX PRÉCÉDENT'),
              _buildHeaderCell('INDEX ACTUEL'),
              _buildHeaderCell('CONSOMMATION (m³)'),
              _buildHeaderCell('TARIF UNITAIRE (FCFA)'),
              _buildHeaderCell('MONTANT (FCFA)'),
            ]
          ),
          pw.TableRow(
            decoration: const pw.BoxDecoration(color: lightGreyBg),
            children: [
              _buildDataCell(idxP.toString()),
              _buildDataCell(idxA.toString()),
              _buildDataCell(conso.toString()),
              _buildDataCell(f.format(tarif)),
              _buildDataCell(f.format(total)),
            ]
          )
        ]
      ),
    );
  }
  
  pw.Widget _buildHeaderCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 8, color: primaryColor, fontWeight: pw.FontWeight.bold), textAlign: pw.TextAlign.center),
    );
  }

  pw.Widget _buildDataCell(String text) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 8),
      child: pw.Text(text, style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold, color: textColor), textAlign: pw.TextAlign.center),
    );
  }

  pw.Widget _buildTotalsSection(NumberFormat f, double total, double paye, double reste) {
  return pw.Row(
    mainAxisAlignment: pw.MainAxisAlignment.end,
    children: [
      pw.Container(
        width: 250,
        child: pw.Column(
          children: [
            _buildTotalRow('TOTAL', "${f.format(total)} FCFA", textColor), // Pas de fond
            _buildTotalRow('MONTANT PAYÉ', "${f.format(paye)} FCFA", successColor, backgroundColor: lightGreyBg), // Fond gris
            _buildTotalRow('RESTE À PAYER', "${f.format(reste)} FCFA", dangerColor), // Pas de fond
          ]
        ),
      ),
    ]
  );
}

  pw.Widget _buildTotalRow(String label, String value, PdfColor color, {PdfColor? backgroundColor}) {
  return pw.Container(
    decoration: backgroundColor != null ? pw.BoxDecoration(color: backgroundColor) : null,
    padding: const pw.EdgeInsets.symmetric(vertical: 4, horizontal: 8),
    child: pw.Row(
      mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
      children: [
        pw.Text(label, style: pw.TextStyle(fontSize: 10, color: primaryColor, fontWeight: pw.FontWeight.bold)),
        pw.Text(value, style: pw.TextStyle(fontSize: 10, color: color, fontWeight: pw.FontWeight.bold)),
      ],
    ),
  );
}

  pw.Widget _buildConditionsGenerales() {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.start,
      children: [
        pw.Divider(color: primaryColor),
        pw.SizedBox(height: 8),
        pw.Text("CONDITIONS GÉNÉRALES", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, color: primaryColor, fontSize: 12)),
        pw.SizedBox(height: 8),
        pw.Text(
          "Ce reçu atteste du paiement effectué par le client et tient lieu de preuve de règlement. En cas de réclamation, merci de la formuler par écrit dans un délai de 7 jours suivant la date d'émission du présent reçu.",
          style: const pw.TextStyle(fontSize: 9, color: subtleTextColor),
          textAlign: pw.TextAlign.justify,
        ),
      ],
    );
  }
}