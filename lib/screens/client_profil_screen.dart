// lib/screens/client/client_profil_screen.dart

import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';

// --- PALETTE DE COULEURS ---
const Color primaryColor = Color(0xFF007EAA);
const Color backgroundColor = Color(0xFFF8F9FA);
const Color textColor = Color(0xFF1E293B);
const Color subtleTextColor = Color(0xFF64748B);
const Color successColor = Color(0xFF16A34A);
const Color dangerColor = Color(0xFFDC2626);
const Color borderColor = Color(0xFFE2E8F0);

class ClientProfilScreen extends StatefulWidget {
  const ClientProfilScreen({super.key});

  @override
  State<ClientProfilScreen> createState() => _ClientProfilScreenState();
}

class _ClientProfilScreenState extends State<ClientProfilScreen> {
  final String? userId = FirebaseAuth.instance.currentUser?.uid;
  bool _isEditing = false;
  bool _isLoading = false;

  final _nomController = TextEditingController();
  final _prenomController = TextEditingController();
  final _telephoneController = TextEditingController();
  
  late Future<Map<String, DocumentSnapshot>> _profileDataFuture;
  String? _clientDocId; // Pour stocker l'ID du document client

  @override
  void initState() {
    super.initState();
    _profileDataFuture = _loadProfileData();
  }

  Future<Map<String, DocumentSnapshot>> _loadProfileData() async {
    if (userId == null) throw Exception("Utilisateur non connecté.");

    // CORRECTION : On cherche le client en se basant sur le champ 'authUid'
    final clientQuery = await FirebaseFirestore.instance
        .collection('clients')
        .where('authUid', isEqualTo: userId)
        .limit(1)
        .get();

    if (clientQuery.docs.isEmpty) throw Exception("Profil client introuvable. Assurez-vous que le champ 'authUid' est correct dans la base de données.");
    
    final clientDoc = clientQuery.docs.first;
    _clientDocId = clientDoc.id;

    final userDoc = await FirebaseFirestore.instance.collection('users').doc(userId).get();
    if (!userDoc.exists) throw Exception("Profil utilisateur introuvable.");

    // On pré-remplit les controllers une seule fois
    final clientData = clientDoc.data();
    _prenomController.text = clientData['prenom'] ?? '';
    _nomController.text = clientData['nom'] ?? '';
    _telephoneController.text = clientData['telephone'] ?? '';
    
    return {'client': clientDoc, 'user': userDoc};
  }

  Future<void> _pickAndUploadImage() async {
    if (userId == null || _clientDocId == null) return;
    setState(() { _isLoading = true; });

    try {
      final imagePicker = ImagePicker();
      final XFile? pickedFile = await imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 70);
      if (pickedFile == null) {
        if (mounted) setState(() { _isLoading = false; });
        return;
      }

      File imageFile = File(pickedFile.path);
      
      final storageRef = FirebaseStorage.instance.ref().child('photos_profil').child('$userId.jpg');
      await storageRef.putFile(imageFile);
      final String downloadUrl = await storageRef.getDownloadURL();

      WriteBatch batch = FirebaseFirestore.instance.batch();
      
      DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(userId);
      batch.update(userRef, {'photoUrl': downloadUrl});
      
      DocumentReference clientRef = FirebaseFirestore.instance.collection('clients').doc(_clientDocId!);
      batch.update(clientRef, {'photoUrl': downloadUrl});
      
      await batch.commit();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Photo de profil mise à jour !"), backgroundColor: successColor));
        setState(() { _profileDataFuture = _loadProfileData(); });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur: ${e.toString()}"), backgroundColor: dangerColor));
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  Future<void> _saveProfile() async {
    if (userId == null || _clientDocId == null) return;
    setState(() { _isLoading = true; });

    try {
      WriteBatch batch = FirebaseFirestore.instance.batch();
      
      DocumentReference clientRef = FirebaseFirestore.instance.collection('clients').doc(_clientDocId!);
      batch.update(clientRef, {
        'nom': _nomController.text.trim(),
        'prenom': _prenomController.text.trim(),
        'telephone': _telephoneController.text.trim(),
      });
      
      DocumentReference userRef = FirebaseFirestore.instance.collection('users').doc(userId);
      batch.update(userRef, {
        'nom': _nomController.text.trim(),
        'prenom': _prenomController.text.trim(),
        'telephone': _telephoneController.text.trim(),
      });

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profil mis à jour !"), backgroundColor: successColor));
        setState(() { 
          _isEditing = false;
          _profileDataFuture = _loadProfileData();
        });
      }
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Erreur: ${e.toString()}"), backgroundColor: dangerColor));
    } finally {
      if (mounted) setState(() { _isLoading = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: backgroundColor,
      appBar: AppBar(
        title: const Text('Mon Profil', style: TextStyle(color: textColor, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: textColor),
        actions: [
          IconButton(
            icon: Icon(_isEditing ? Icons.close : Icons.edit),
            onPressed: () => setState(() => _isEditing = !_isEditing),
          ),
        ],
      ),
      body: FutureBuilder<Map<String, DocumentSnapshot>>(
        future: _profileDataFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator(color: primaryColor));
          }
          if (snapshot.hasError) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Text("Erreur: ${snapshot.error.toString().replaceFirst("Exception: ", "")}", textAlign: TextAlign.center, style: const TextStyle(color: dangerColor)),
              ),
            );
          }
          if (!snapshot.hasData) {
            return const Center(child: Text("Impossible de charger le profil."));
          }

          final clientData = snapshot.data!['client']!.data() as Map<String, dynamic>;
          final userData = snapshot.data!['user']!.data() as Map<String, dynamic>;
          
          final photoUrl = userData['photoUrl']; // On lit la photo depuis 'users'
          final dateCreation = (userData['createdAt'] as Timestamp?)?.toDate();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Center(
                child: Stack(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: primaryColor.withOpacity(0.1),
                      backgroundImage: photoUrl != null ? NetworkImage(photoUrl) : null,
                      child: photoUrl == null ? Icon(Icons.person, size: 60, color: primaryColor.withOpacity(0.5)) : null,
                    ),
                    Positioned(
                      bottom: 0, right: 0,
                      child: GestureDetector(
                        onTap: _pickAndUploadImage,
                        child: CircleAvatar(
                          radius: 20,
                          backgroundColor: primaryColor,
                          child: _isLoading
                              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                              : const Icon(Icons.camera_alt, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Center(
                child: Text(
                  '${clientData['prenom']} ${clientData['nom']}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold, color: textColor),
                ),
              ),
              const SizedBox(height: 24),
              Card(
                elevation: 0,
                color: Colors.white,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: borderColor)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 300),
                    child: _isEditing ? _buildEditView() : _buildInfoView(clientData, userData, dateCreation),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildInfoView(Map<String, dynamic> clientData, Map<String, dynamic> userData, DateTime? dateCreation) {
    return Column(
      key: const ValueKey('infoView'),
      children: [
        _buildProfileInfoRow(Icons.person, "Nom Complet", '${clientData['prenom']} ${clientData['nom']}'),
        const Divider(),
        _buildProfileInfoRow(Icons.email, "Email", userData['email'] ?? 'N/A'),
        const Divider(),
        _buildProfileInfoRow(Icons.phone, "Téléphone", clientData['telephone'] ?? 'N/A'),
        const Divider(),
        _buildProfileInfoRow(Icons.speed, "Numéro de Compteur", clientData['numCompteur'] ?? 'N/A'),
        if (dateCreation != null) ...[
          const Divider(),
          _buildProfileInfoRow(Icons.calendar_today, "Client depuis le", DateFormat('d MMMM yyyy', 'fr_FR').format(dateCreation)),
        ]
      ],
    );
  }

  Widget _buildEditView() {
    return Column(
      key: const ValueKey('editView'),
      children: [
        TextFormField(controller: _prenomController, decoration: _inputDecoration("Prénom")),
        const SizedBox(height: 16),
        TextFormField(controller: _nomController, decoration: _inputDecoration("Nom")),
        const SizedBox(height: 16),
        TextFormField(controller: _telephoneController, decoration: _inputDecoration("Téléphone"), keyboardType: TextInputType.phone),
        const SizedBox(height: 24),
        _isLoading
          ? const CircularProgressIndicator(color: primaryColor)
          : SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _saveProfile,
                style: ElevatedButton.styleFrom(backgroundColor: primaryColor, foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(vertical: 16)),
                child: const Text("Enregistrer"),
              ),
            ),
      ],
    );
  }

  Widget _buildProfileInfoRow(IconData icon, String label, String value) {
    return ListTile(
      leading: Icon(icon, color: primaryColor),
      title: Text(label, style: const TextStyle(color: subtleTextColor)),
      subtitle: Text(value, style: const TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16)),
    );
  }

  InputDecoration _inputDecoration(String label) {
    return InputDecoration(
      labelText: label,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
    );
  }
}