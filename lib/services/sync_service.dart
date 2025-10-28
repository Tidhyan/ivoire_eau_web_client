import 'package:cloud_firestore/cloud_firestore.dart';
import 'database_helper.dart';

class SyncService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final DatabaseHelper _dbHelper = DatabaseHelper.instance;

  // Pousse les relevés faits hors ligne vers le serveur Firestore
  Future<void> _syncOfflineRelevesToServer() async {
    print("Vérification des relevés hors ligne à synchroniser...");
    final unsyncedReleves = await _dbHelper.getUnsyncedReleves();

    if (unsyncedReleves.isEmpty) {
      print("Aucun relevé hors ligne à synchroniser.");
      return;
    }

    print("Synchronisation de ${unsyncedReleves.length} relevé(s) vers Firestore...");
    for (var releve in unsyncedReleves) {
      try {
        await _firestore.collection('compteurs').doc(releve['id']).update({
          'nouvelIndex': releve['nouvelIndex'],
          'ancienIndex': releve['ancienIndex'],
          // On parse la date stockée en texte pour la remettre en format Timestamp
          'dateDernierReleve': DateTime.parse(releve['dateDernierReleve']),
        });

        // Si la mise à jour réussit, on remet le drapeau à 0 localement
        await _dbHelper.resetSyncFlag(releve['id']);
        print("Relevé pour compteur ${releve['id']} synchronisé.");

      } catch (e) {
        print("Erreur de synchronisation pour le compteur ${releve['id']}: $e");
      }
    }
  }

  // Méthode principale qui orchestre la synchronisation
  Future<void> syncData() async {
    print("Début du cycle de synchronisation...");
    try {
      // ÉTAPE 1: D'ABORD, pousser les changements locaux vers le serveur
      await _syncOfflineRelevesToServer();

      // ÉTAPE 2: ENSUITE, tirer les dernières données du serveur vers le local
      print("Tirage des données depuis Firestore...");
      // Synchroniser les clients
      final clientsSnapshot = await _firestore.collection('clients').get();
      for (var doc in clientsSnapshot.docs) {
        Map<String, dynamic> clientData = doc.data();
        clientData['id'] = doc.id; 
        
        // Convertit le Timestamp en String avant de sauvegarder localement
        if (clientData['dateCreation'] is Timestamp) {
          clientData['dateCreation'] = (clientData['dateCreation'] as Timestamp).toDate().toIso8601String();
        }
        
        await _dbHelper.upsertClient(clientData);
      }
      print("${clientsSnapshot.docs.length} clients synchronisés localement.");

      // Synchroniser les compteurs
      final compteursSnapshot = await _firestore.collection('compteurs').get();
      for (var doc in compteursSnapshot.docs) {
        Map<String, dynamic> compteurData = doc.data();
        compteurData['id'] = doc.id;

        // Convertit le Timestamp en String avant de sauvegarder localement
        if (compteurData['dateDernierReleve'] is Timestamp) {
          compteurData['dateDernierReleve'] = (compteurData['dateDernierReleve'] as Timestamp).toDate().toIso8601String();
        }

        await _dbHelper.upsertCompteur(compteurData);
      }
      print("${compteursSnapshot.docs.length} compteurs synchronisés localement.");

      print("Cycle de synchronisation terminé avec succès !");

    } catch (e) {
      print("Erreur durant le cycle de synchronisation: $e");
    }
  }
}