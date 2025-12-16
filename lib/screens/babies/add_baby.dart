import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:intl/intl.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../database/bebes.dart';
import '../../services/session_manager.dart';


class Addbaby extends StatefulWidget {
  @override
  _AddbabyState createState() => _AddbabyState();
}

class _AddbabyState extends State<Addbaby> {
  // Contrôleurs pour les champs de texte
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _birthDateController = TextEditingController();
  final TextEditingController _poidsController = TextEditingController();
  final TextEditingController _tailleController = TextEditingController();
  final TextEditingController _perimetreController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  // Variables pour les dropdowns
  String? _selectedSexe;
  String? _selectedGroupeSanguin;

  // Variable pour la photo
  File? _photoFile;
  final ImagePicker _picker = ImagePicker();

  // États
  bool _isLoading = false;
  DateTime? _selectedDate;
  final SessionManager _sessionManager = SessionManager();

  // Style de décoration commun pour tous les champs
  final InputDecoration decorationTextField = InputDecoration(
    filled: true,
    fillColor: Colors.grey[100],
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(10),
      borderSide: BorderSide.none,
    ),
    contentPadding: EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  );

  // Liste des groupes sanguins
  final List<String> groupesSanguins = [
    'A+', 'A-', 'B+', 'B-', 'AB+', 'AB-', 'O+', 'O-'
  ];

  @override
  void initState() {
    super.initState();
    _checkUserSession();
  }

  Future<void> _checkUserSession() async {
    final userSession = await _sessionManager.getUserSession();
    if (userSession == null) {
      Navigator.pushReplacementNamed(context, "/");
    }
  }

  @override
  void dispose() {
    // Nettoyer les contrôleurs
    _nomController.dispose();
    _birthDateController.dispose();
    _poidsController.dispose();
    _tailleController.dispose();
    _perimetreController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  // Fonction pour choisir une photo
  Future<void> _pickImage(ImageSource source) async {
    try {
      final XFile? pickedFile = await _picker.pickImage(source: source);
      if (pickedFile != null) {
        setState(() {
          _photoFile = File(pickedFile.path);
        });
      }
    } catch (e) {
      print('Erreur lors de la sélection de l\'image: $e');
      _showMessage('Erreur lors de la sélection de l\'image');
    }
  }

  // Afficher le dialogue de choix de photo
  void _showImagePickerDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Choisir une photo'),
          content: SingleChildScrollView(
            child: ListBody(
              children: <Widget>[
                ListTile(
                  leading: Icon(Icons.camera_alt),
                  title: Text('Prendre une photo'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.camera);
                  },
                ),
                ListTile(
                  leading: Icon(Icons.photo_library),
                  title: Text('Choisir depuis la galerie'),
                  onTap: () {
                    Navigator.pop(context);
                    _pickImage(ImageSource.gallery);
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Sauvegarder la photo localement et retourner le chemin
  Future<String?> _saveImageToLocal() async {
    if (_photoFile == null) return null;

    try {
      final appDir = await getApplicationDocumentsDirectory();
      final imagesDir = Directory(p.join(appDir.path, 'baby_images'));
      if (!imagesDir.existsSync()) {
        imagesDir.createSync(recursive: true);
      }

      final fileName = 'baby_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final savedPath = p.join(imagesDir.path, fileName);

      await _photoFile!.copy(savedPath);
      return savedPath;
    } catch (e) {
      print('Erreur lors de la sauvegarde de l\'image: $e');
      return _photoFile!.path; // Retourner le chemin original en cas d'erreur
    }
  }

  // Fonction pour enregistrer les données dans la base de données
  Future<void> _enregistrerDonnees() async {
    // Récupérer les valeurs
    final nom = _nomController.text.trim();
    final sexe = _selectedSexe;
    final poidsText = _poidsController.text.trim();
    final tailleText = _tailleController.text.trim();
    final perimetreText = _perimetreController.text.trim();
    final groupeSanguin = _selectedGroupeSanguin;
    final notes = _notesController.text.trim();

    // Validation
    if (nom.isEmpty) {
      _showMessage('Veuillez entrer le nom du bébé');
      return;
    }

    if (sexe == null) {
      _showMessage('Veuillez sélectionner le sexe');
      return;
    }

    if (_selectedDate == null) {
      _showMessage('Veuillez sélectionner la date de naissance');
      return;
    }

    // Convertir les valeurs numériques
    double? poids;
    if (poidsText.isNotEmpty) {
      poids = double.tryParse(poidsText.replaceAll(',', '.'));
      if (poids == null) {
        _showMessage('Poids invalide');
        return;
      }
    }

    double? taille;
    if (tailleText.isNotEmpty) {
      taille = double.tryParse(tailleText.replaceAll(',', '.'));
      if (taille == null) {
        _showMessage('Taille invalide');
        return;
      }
    }

    double? perimetre;
    if (perimetreText.isNotEmpty) {
      perimetre = double.tryParse(perimetreText.replaceAll(',', '.'));
      if (perimetre == null) {
        _showMessage('Périmètre crânien invalide');
        return;
      }
    }

    setState(() {
      _isLoading = true;
    });

    try {
      // Récupérer l'utilisateur connecté
      final userSession = await _sessionManager.getUserSession();
      if (userSession == null) {
        _showMessage('Session utilisateur non trouvée');
        Navigator.pushReplacementNamed(context, "/");
        return;
      }

      // Sauvegarder la photo
      final photoPath = await _saveImageToLocal();

      // Créer le bébé dans la base de données
      final result = await Bebes.createBebe(
        nom,
        sexe,
        _selectedDate!,
        poids ?? 0.0,
        taille ?? 0.0,
        perimetre ?? 0.0,
        groupeSanguin ?? '',
        photoPath ?? '',
        notes,
        userSession['id'],
      );

      if (result['success'] != false && result['id'] != null) {
        _showMessage('Bébé enregistré avec succès!', isError: false);

        // Attendre un peu avant de retourner au dashboard
        await Future.delayed(Duration(seconds: 1));

        Navigator.pushReplacementNamed(context, "/dashboard");
      } else {
        _showMessage('Erreur lors de l\'enregistrement: ${result['error']}');
      }
    } catch (e) {
      _showMessage('Erreur: $e');
      print('Erreur lors de l\'enregistrement: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Ajouter un bébé'),
        backgroundColor: Colors.blue[800],
        elevation: 0,
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Photo du bébé
            Center(
              child: Column(
                children: [
                  GestureDetector(
                    onTap: _showImagePickerDialog,
                    child: Stack(
                      children: [
                        Container(
                          width: 150,
                          height: 150,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.blue, width: 3),
                            color: Colors.grey[200],
                          ),
                          child: _photoFile != null
                              ? ClipOval(
                            child: Image.file(
                              _photoFile!,
                              width: 150,
                              height: 150,
                              fit: BoxFit.cover,
                            ),
                          )
                              : Icon(
                            Icons.child_care,
                            size: 80,
                            color: Colors.blue[300],
                          ),
                        ),
                        Positioned(
                          bottom: 0,
                          right: 0,
                          child: Container(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: Colors.blue[800],
                              border: Border.all(color: Colors.white, width: 3),
                            ),
                            padding: EdgeInsets.all(8),
                            child: Icon(
                              _photoFile != null ? Icons.edit : Icons.add_a_photo,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    _photoFile != null ? 'Photo ajoutée' : 'Appuyez pour ajouter une photo',
                    style: TextStyle(
                      color: Colors.grey[600],
                      fontSize: 14,
                    ),
                  ),
                  SizedBox(height: 10),
                  Text(
                    '(Optionnel)',
                    style: TextStyle(
                      color: Colors.grey[400],
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),

            SizedBox(height: 30),

            // Champ Nom
            _buildLabel('Nom complet'),
            SizedBox(height: 8),
            TextField(
              controller: _nomController,
              keyboardType: TextInputType.text,
              decoration: decorationTextField.copyWith(
                hintText: "Entrez le nom du bébé",
                prefixIcon: Icon(Icons.person_outline),
              ),
            ),

            SizedBox(height: 20),

            // Champ Sexe (Dropdown)
            _buildLabel('Sexe'),
            SizedBox(height: 8),
            DropdownButtonFormField<String>(
              decoration: decorationTextField.copyWith(
                hintText: "Sélectionnez le sexe",
                prefixIcon: Icon(Icons.transgender),
              ),
              value: _selectedSexe,
              items: ['Garçon', 'Fille', 'Autre']
                  .map((sexe) => DropdownMenuItem(
                value: sexe,
                child: Text(sexe),
              ))
                  .toList(),
              onChanged: (value) {
                setState(() {
                  _selectedSexe = value;
                });
              },
            ),

            SizedBox(height: 20),

            // Champ Date de naissance avec date picker
            _buildLabel('Date de naissance'),
            SizedBox(height: 8),
            TextFormField(
              readOnly: true,
              controller: _birthDateController,
              decoration: decorationTextField.copyWith(
                hintText: "Sélectionnez une date",
                prefixIcon: Icon(Icons.cake),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.calendar_today, color: Colors.blue),
                  onPressed: () async {
                    final DateTime? picked = await showDatePicker(
                      context: context,
                      initialDate: DateTime.now(),
                      firstDate: DateTime(DateTime.now().year - 10),
                      lastDate: DateTime.now(),
                      builder: (context, child) {
                        return Theme(
                          data: Theme.of(context).copyWith(
                            colorScheme: ColorScheme.light(
                              primary: Colors.blue[800]!,
                              onPrimary: Colors.white,
                              onSurface: Colors.black,
                            ),
                            textButtonTheme: TextButtonThemeData(
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.blue[800],
                              ),
                            ),
                          ),
                          child: child!,
                        );
                      },
                    );
                    if (picked != null) {
                      setState(() {
                        _selectedDate = picked;
                        _birthDateController.text = DateFormat('dd/MM/yyyy').format(picked);
                      });
                    }
                  },
                ),
              ),
            ),

            SizedBox(height: 20),

            // Champ Poids naissance
            _buildLabel('Poids à la naissance (kg)'),
            SizedBox(height: 8),
            TextField(
              controller: _poidsController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: decorationTextField.copyWith(
                hintText: "Ex: 3.2",
                prefixIcon: Icon(Icons.monitor_weight),
                suffixText: "kg",
              ),
            ),

            SizedBox(height: 20),

            // Champ Taille naissance
            _buildLabel('Taille à la naissance (cm)'),
            SizedBox(height: 8),
            TextField(
              controller: _tailleController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: decorationTextField.copyWith(
                hintText: "Ex: 50.5",
                prefixIcon: Icon(Icons.straighten),
                suffixText: "cm",
              ),
            ),

            SizedBox(height: 20),

            // Champ Périmètre crânien
            _buildLabel('Périmètre crânien (cm)'),
            SizedBox(height: 8),
            TextField(
              controller: _perimetreController,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              decoration: decorationTextField.copyWith(
                hintText: "Ex: 35.0",
                prefixIcon: Icon(Icons.accessibility_new),
                suffixText: "cm",
              ),
            ),

            SizedBox(height: 20),

            // Champ Groupe sanguin (Dropdown)
            _buildLabel('Groupe sanguin'),
            SizedBox(height: 8),
            DropdownButtonFormField<String>(
              decoration: decorationTextField.copyWith(
                hintText: "Sélectionnez le groupe sanguin",
                prefixIcon: Icon(Icons.bloodtype),
              ),
              value: _selectedGroupeSanguin,
              items: [
                DropdownMenuItem(
                  value: null,
                  child: Text('Non spécifié', style: TextStyle(color: Colors.grey)),
                ),
                ...groupesSanguins.map((groupe) => DropdownMenuItem(
                  value: groupe,
                  child: Text(groupe),
                )),
              ],
              onChanged: (value) {
                setState(() {
                  _selectedGroupeSanguin = value;
                });
              },
            ),

            SizedBox(height: 20),

            // Champ Notes (multiligne)
            _buildLabel('Notes supplémentaires'),
            SizedBox(height: 8),
            TextField(
              controller: _notesController,
              keyboardType: TextInputType.multiline,
              maxLines: 4,
              decoration: decorationTextField.copyWith(
                hintText: "Ajoutez des notes supplémentaires...",
                prefixIcon: Icon(Icons.note_add),
                alignLabelWithHint: true,
              ),
            ),

            SizedBox(height: 40),

            // Boutons
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                // Bouton Annuler
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 10),
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[300],
                        padding: EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Annuler',
                        style: TextStyle(fontSize: 16, color: Colors.black),
                      ),
                    ),
                  ),
                ),

                // Bouton d'enregistrement
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: ElevatedButton(
                      onPressed: _enregistrerDonnees,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue[800],
                        padding: EdgeInsets.symmetric(vertical: 15),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      child: Text(
                        'Enregistrer',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 16,
        fontWeight: FontWeight.w600,
        color: Colors.blue[800],
      ),
    );
  }

  // Fonction pour afficher des messages
  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}