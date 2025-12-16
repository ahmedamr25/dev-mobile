import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/rendez_vous.dart';
import '../../database/bebes.dart';

class AddAppointmentScreen extends StatefulWidget {
  final int? bebeId;

  const AddAppointmentScreen({Key? key, this.bebeId}) : super(key: key);

  @override
  _AddAppointmentScreenState createState() => _AddAppointmentScreenState();
}

class _AddAppointmentScreenState extends State<AddAppointmentScreen> {
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _heureController = TextEditingController();
  final TextEditingController _medecinController = TextEditingController();
  final TextEditingController _specialiteController = TextEditingController();
  final TextEditingController _lieuController = TextEditingController();
  final TextEditingController _motifController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime? _selectedDate;
  TimeOfDay? _selectedTime;
  bool _isLoading = false;
  int? _selectedBebeId;
  List<Map<String, dynamic>> _bebes = [];
  bool _loadingBebes = false;

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _selectedTime = TimeOfDay.now();
    _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);

    // Si un bébé est spécifié, l'utiliser
    _selectedBebeId = widget.bebeId;

    _loadBebes();
  }

  Future<int> _getCurrentUserId() async {
    // À REMPLACER par votre logique d'authentification
    // Pour l'instant, retourner un ID utilisateur par défaut
    return 1;
  }

  Future<void> _loadBebes() async {
    setState(() => _loadingBebes = true);
    try {
      final idUser = await _getCurrentUserId();
      _bebes = await Bebes.getBebesByUser(idUser);

      // DEBUG
      print("=== DEBUG BÉBÉS ===");
      print("Nombre de bébés: ${_bebes.length}");
      for (var bebe in _bebes) {
        print("Bébé ID: ${bebe['id']}, Nom: ${bebe['Nom']}, Type ID: ${bebe['id'].runtimeType}");
      }

      // Si on a reçu un bebeId mais qu'il n'existe pas dans la liste, le réinitialiser
      if (_selectedBebeId != null) {
        final exists = _bebes.any((b) {
          final int id = b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
          return id == _selectedBebeId;
        });

        if (!exists && _bebes.isNotEmpty) {
          // Si le bébé spécifié n'existe pas, prendre le premier bébé
          final firstBebe = _bebes.first;
          _selectedBebeId = firstBebe['id'] is int
              ? firstBebe['id'] as int
              : int.tryParse(firstBebe['id'].toString()) ?? 0;
        } else if (!exists) {
          _selectedBebeId = null;
        }
      }

      // Si aucun bébé n'est sélectionné et qu'on a des bébés, prendre le premier
      if (_selectedBebeId == null && _bebes.isNotEmpty) {
        final firstBebe = _bebes.first;
        _selectedBebeId = firstBebe['id'] is int
            ? firstBebe['id'] as int
            : int.tryParse(firstBebe['id'].toString()) ?? 0;
      }
    } catch (e) {
      print("Erreur chargement bébés: $e");
      _showMessage('Erreur lors du chargement des bébés');
    } finally {
      setState(() => _loadingBebes = false);
    }
  }

  Future<void> _selectDate() async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  Future<void> _selectTime() async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _selectedTime ?? TimeOfDay.now(),
    );
    if (picked != null) {
      setState(() {
        _selectedTime = picked;
        _heureController.text = picked.format(context);
      });
    }
  }

  Future<void> _saveRendezVous() async {
    print("=== ENREGISTREMENT RENDEZ-VOUS ===");
    print("Bébé ID: $_selectedBebeId");
    print("Médecin: ${_medecinController.text}");

    // Validation
    if (_selectedBebeId == null) {
      _showMessage('Veuillez sélectionner un bébé');
      return;
    }

    // Valider que le bébé sélectionné existe bien
    final bebeExists = _bebes.any((b) {
      final int id = b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
      return id == _selectedBebeId;
    });

    if (!bebeExists) {
      _showMessage('Le bébé sélectionné n\'existe plus. Veuillez en sélectionner un autre.');
      return;
    }

    if (_medecinController.text.trim().isEmpty) {
      _showMessage('Veuillez entrer le nom du médecin');
      return;
    }
    if (_selectedDate == null || _selectedTime == null) {
      _showMessage('Veuillez sélectionner une date et une heure');
      return;
    }

    setState(() => _isLoading = true);
    try {
      final medecin = _medecinController.text.trim();
      final specialite = _specialiteController.text.trim().isNotEmpty
          ? _specialiteController.text.trim()
          : 'Généraliste';
      final lieu = _lieuController.text.trim().isNotEmpty ? _lieuController.text.trim() : null;
      final motif = _motifController.text.trim().isNotEmpty ? _motifController.text.trim() : null;
      final notes = _notesController.text.trim().isNotEmpty ? _notesController.text.trim() : null;

      print("Données à enregistrer:");
      print("- Date: $_selectedDate");
      print("- Heure: ${_heureController.text}");
      print("- Médecin: $medecin");
      print("- Spécialité: $specialite");
      print("- Lieu: $lieu");
      print("- Motif: $motif");
      print("- Notes: $notes");
      print("- Bébé ID: $_selectedBebeId");

      final result = await RendezVous.createRendezVous(
        _selectedDate!,
        _heureController.text,
        medecin,
        specialite,
        lieu,
        motif,
        notes,
        _selectedBebeId!,
      );

      print("Résultat création: $result");

      if (result['id'] != null) {
        _showMessage('Rendez-vous enregistré avec succès!', isError: false);
        if (mounted) Navigator.pop(context, true);
      } else {
        _showMessage('Erreur lors de l\'enregistrement');
      }
    } catch (e, stackTrace) {
      print("=== ERREUR SQL ===");
      print("Exception: $e");
      print("Stack trace: $stackTrace");

      String errorMessage = 'Erreur lors de l\'enregistrement';
      if (e.toString().contains('FOREIGN KEY constraint failed')) {
        errorMessage = 'Erreur: Le bébé sélectionné n\'existe pas dans la base de données.';
      } else if (e.toString().contains('NOT NULL constraint failed')) {
        errorMessage = 'Erreur: Certains champs obligatoires sont manquants.';
      }

      _showMessage(errorMessage);
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String message, {bool isError = true}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  Widget _buildBebeSelector() {
    if (_loadingBebes) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 16),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    if (_bebes.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 16),
        child: Column(
          children: [
            const Text(
              'Aucun bébé disponible',
              style: TextStyle(color: Colors.red, fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            const Text(
              'Vous devez d\'abord ajouter un bébé avant de créer un rendez-vous.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pushNamed(context, '/add-baby').then((value) {
                  if (value == true) _loadBebes();
                });
              },
              icon: const Icon(Icons.add_circle_outline),
              label: const Text('Ajouter un bébé'),
              style: ElevatedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        const Text(
          'Bébé *',
          style: TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey, width: 1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<int>(
              value: _selectedBebeId,
              isExpanded: true,
              hint: const Text('Sélectionnez un bébé'),
              items: _bebes.map((bebe) {
                // Convertir l'ID en int de manière sécurisée
                final int id = bebe['id'] is int
                    ? bebe['id'] as int
                    : int.tryParse(bebe['id'].toString()) ?? 0;

                final nom = bebe['Nom'] as String? ?? 'Bébé sans nom';
                final dateNaissance = bebe['Date_naissance'] as String?;
                final sexe = bebe['Sexe'] as String?;
                String subtitle = '';

                if (dateNaissance != null) {
                  try {
                    final date = DateTime.parse(dateNaissance);
                    final now = DateTime.now();
                    final ageInMonths = ((now.year - date.year) * 12 + now.month - date.month).clamp(0, 999);
                    final sexeIcon = sexe == 'M' ? '♂' : (sexe == 'F' ? '♀' : '');
                    subtitle = '$sexeIcon • $ageInMonths mois';
                  } catch (e) {
                    subtitle = dateNaissance;
                  }
                }

                return DropdownMenuItem<int>(
                  value: id,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        nom,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                );
              }).toList(),
              onChanged: (int? newValue) {
                if (newValue != null) {
                  print("Bébé changé: $newValue");
                  setState(() => _selectedBebeId = newValue);
                }
              },
            ),
          ),
        ),
        if (_selectedBebeId == null && _bebes.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 4),
            child: Text(
              'Veuillez sélectionner un bébé',
              style: TextStyle(color: Colors.red, fontSize: 12),
            ),
          ),
      ],
    );
  }

  bool get _canSave {
    return _selectedBebeId != null &&
        !_isLoading &&
        _medecinController.text.trim().isNotEmpty &&
        _selectedDate != null &&
        _selectedTime != null &&
        _bebes.any((b) {
          final int id = b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
          return id == _selectedBebeId;
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouveau rendez-vous'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Message d'information
            if (_bebes.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 10),
                decoration: BoxDecoration(
                  color: Colors.blue[50],
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.blue[100]!),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info, color: Colors.blue, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        _bebes.length == 1
                            ? 'Rendez-vous pour ${_bebes.first['Nom']}'
                            : 'Sélectionnez un bébé pour ce rendez-vous',
                        style: const TextStyle(
                          color: Colors.blue,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Sélection du bébé
            _buildBebeSelector(),

            const SizedBox(height: 16),

            // Date
            _buildFormField(
              label: 'Date',
              controller: _dateController,
              icon: Icons.calendar_today,
              readOnly: true,
              onTap: _selectDate,
            ),

            // Heure
            _buildFormField(
              label: 'Heure',
              controller: _heureController,
              icon: Icons.access_time,
              readOnly: true,
              onTap: _selectTime,
            ),

            // Médecin
            _buildFormField(
              label: 'Médecin *',
              controller: _medecinController,
              icon: Icons.person,
              hintText: 'Nom du médecin',
            ),

            // Spécialité
            _buildFormField(
              label: 'Spécialité',
              controller: _specialiteController,
              icon: Icons.medical_services,
              hintText: 'Pédiatre, Généraliste, Vaccination...',
            ),

            // Lieu
            _buildFormField(
              label: 'Lieu',
              controller: _lieuController,
              icon: Icons.location_on,
              hintText: 'Adresse ou cabinet',
            ),

            // Motif
            _buildFormField(
              label: 'Motif',
              controller: _motifController,
              icon: Icons.description,
              hintText: 'Vaccination, Consultation, Contrôle...',
              maxLines: 3,
            ),

            // Notes
            _buildFormField(
              label: 'Notes',
              controller: _notesController,
              icon: Icons.note,
              hintText: 'Observations supplémentaires',
              maxLines: 4,
            ),

            const SizedBox(height: 30),

            // Boutons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      if (mounted) Navigator.pop(context);
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 15),
                      side: BorderSide(color: Colors.grey.shade300),
                    ),
                    child: const Text('Annuler', style: TextStyle(color: Colors.black)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    onPressed: _canSave ? _saveRendezVous : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _canSave ? Colors.blue : Colors.grey,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                    )
                        : Text(
                      'Enregistrer',
                      style: TextStyle(color: _canSave ? Colors.white : Colors.black54),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFormField({
    required String label,
    required TextEditingController controller,
    required IconData icon,
    bool readOnly = false,
    VoidCallback? onTap,
    String hintText = '',
    int maxLines = 1,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 16),
        Text(
          label,
          style: const TextStyle(
            fontWeight: FontWeight.w500,
            color: Colors.black,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          readOnly: readOnly,
          onTap: onTap,
          maxLines: maxLines,
          onChanged: (_) => setState(() {}), // Pour mettre à jour l'état du bouton Enregistrer
          decoration: InputDecoration(
            hintText: hintText,
            prefixIcon: Icon(icon),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),
      ],
    );
  }
}