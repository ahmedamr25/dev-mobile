import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/mesures.dart';
import '../../database/bebes.dart'; // Ajout de l'import pour les bébés

class AddMeasurementScreen extends StatefulWidget {
  final int? bebeId;

  const AddMeasurementScreen({Key? key, this.bebeId}) : super(key: key);

  @override
  _AddMeasurementScreenState createState() => _AddMeasurementScreenState();
}

class _AddMeasurementScreenState extends State<AddMeasurementScreen> {
  final TextEditingController _dateController = TextEditingController();
  final TextEditingController _poidsController = TextEditingController();
  final TextEditingController _tailleController = TextEditingController();
  final TextEditingController _perimetreController = TextEditingController();
  final TextEditingController _mesureParController = TextEditingController();
  final TextEditingController _notesController = TextEditingController();

  DateTime? _selectedDate;
  bool _isLoading = false;
  bool _loadingBebes = false;
  int? _selectedBebeId;
  List<Map<String, dynamic>> _bebes = [];

  @override
  void initState() {
    super.initState();
    _selectedDate = DateTime.now();
    _dateController.text = DateFormat('dd/MM/yyyy').format(_selectedDate!);
    _selectedBebeId = widget.bebeId;
    _loadBebes();
  }

  Future<int> _getCurrentUserId() async {
    // À REMPLACER par votre logique d'authentification
    return 1;
  }

  Future<void> _loadBebes() async {
    setState(() => _loadingBebes = true);
    try {
      final idUser = await _getCurrentUserId();
      _bebes = await Bebes.getBebesByUser(idUser);

      print("=== DEBUG BÉBÉS MESURES ===");
      print("Nombre de bébés: ${_bebes.length}");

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
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
    );
    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('dd/MM/yyyy').format(picked);
      });
    }
  }

  Future<void> _saveMesure() async {
    // Validation du bébé sélectionné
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

    if (_poidsController.text.isEmpty && _tailleController.text.isEmpty) {
      _showMessage('Veuillez entrer au moins le poids ou la taille');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final poids = double.tryParse(_poidsController.text.replaceAll(',', '.'));
      final taille = double.tryParse(_tailleController.text.replaceAll(',', '.'));
      final perimetre = double.tryParse(_perimetreController.text.replaceAll(',', '.'));

      final result = await Mesures.createMesure(
        poids ?? 0.0,
        taille ?? 0.0,
        perimetre ?? 0.0,
        _mesureParController.text,
        _notesController.text,
        _selectedBebeId!, // Utiliser l'ID sélectionné
        Date: _selectedDate,
      );

      if (result['id'] != null) {
        _showMessage('Mesure enregistrée avec succès!', isError: false);
        Navigator.pop(context, true);
      } else {
        _showMessage('Erreur lors de l\'enregistrement');
      }
    } catch (e) {
      _showMessage('Erreur: $e');
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showMessage(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: Duration(seconds: 3),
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
              'Vous devez d\'abord ajouter un bébé avant de créer une mesure.',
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
        (_poidsController.text.isNotEmpty || _tailleController.text.isNotEmpty) &&
        _bebes.any((b) {
          final int id = b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
          return id == _selectedBebeId;
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouvelle mesure'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Message d'information
            if (_bebes.isNotEmpty && _selectedBebeId != null)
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
                    const Icon(Icons.child_care, color: Colors.blue, size: 20),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'Mesure pour ${_bebes.firstWhere((b) {
                          final int id = b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
                          return id == _selectedBebeId;
                        }, orElse: () => _bebes.first)['Nom']}',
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

            // Date
            _buildFormField(
              label: 'Date',
              controller: _dateController,
              icon: Icons.date_range,
              readOnly: true,
              onTap: _selectDate,
            ),

            // Poids
            _buildFormField(
              label: 'Poids (kg)',
              controller: _poidsController,
              icon: Icons.monitor_weight,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              hintText: 'Ex: 4.2',
            ),

            // Taille
            _buildFormField(
              label: 'Taille (cm)',
              controller: _tailleController,
              icon: Icons.straighten,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              hintText: 'Ex: 55.5',
            ),

            // Périmètre crânien
            _buildFormField(
              label: 'Périmètre crânien (cm)',
              controller: _perimetreController,
              icon: Icons.accessibility_new,
              keyboardType: TextInputType.numberWithOptions(decimal: true),
              hintText: 'Ex: 36.0',
            ),

            // Mesuré par
            _buildFormField(
              label: 'Mesuré par',
              controller: _mesureParController,
              icon: Icons.person,
              hintText: 'Ex: Dr. Dupont, Papa, etc.',
            ),

            // Notes
            _buildFormField(
              label: 'Notes',
              controller: _notesController,
              icon: Icons.note,
              maxLines: 4,
            ),

            const SizedBox(height: 30),

            // Boutons
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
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
                    onPressed: _canSave ? _saveMesure : null,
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
    TextInputType? keyboardType,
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
          keyboardType: keyboardType,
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