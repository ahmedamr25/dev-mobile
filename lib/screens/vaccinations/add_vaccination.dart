import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/vaccinations.dart';
import '../../database/bebes.dart'; // Ajout de l'import pour les bébés

class AddVaccinationScreen extends StatefulWidget {
  final int? bebeId;
  final Map<String, dynamic>? initialData;

  const AddVaccinationScreen({
    Key? key,
    this.bebeId,
    this.initialData,
  }) : super(key: key);

  @override
  State<AddVaccinationScreen> createState() => _AddVaccinationScreenState();
}

class _AddVaccinationScreenState extends State<AddVaccinationScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _loadingBebes = false;
  List<Map<String, dynamic>> _bebes = [];
  int? _selectedBebeId;

  // Listes pour les dropdowns
  final List<String> _vaccinOptions = [
    'BCG',
    'DTPolio',
    'ROR',
    'Hépatite B',
    'Pneumocoque',
    'Méningocoque C',
    'Coqueluche',
    'Haemophilus influenzae b',
    'Papillomavirus',
    'Grippe',
    'Autre'
  ];

  final List<String> _typeOptions = ['Obligatoire', 'Recommandé'];
  final List<String> _statutOptions = ['Prévu', 'Fait', 'Manqué', 'Annulé'];

  // Contrôleurs
  late TextEditingController _nomController;
  late TextEditingController _lieuController;
  late TextEditingController _medecinController;
  late TextEditingController _numeroLotController;
  late TextEditingController _notesController;

  // Variables pour les dates
  DateTime? _datePrevue;
  DateTime? _dateAdministree;

  // Variables pour les dropdowns
  String? _selectedVaccin;
  String? _selectedType;
  String? _selectedStatut;
  bool _customVaccin = false;

  @override
  void initState() {
    super.initState();
    _nomController = TextEditingController();
    _lieuController = TextEditingController();
    _medecinController = TextEditingController();
    _numeroLotController = TextEditingController();
    _notesController = TextEditingController();

    // Initialiser avec le bébé passé en paramètre
    _selectedBebeId = widget.bebeId;

    _loadBebes();
    _initializeData();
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

      print("=== DEBUG BÉBÉS VACCINATION ===");
      print("Nombre de bébés: ${_bebes.length}");
      for (var bebe in _bebes) {
        print("Bébé ID: ${bebe['id']}, Nom: ${bebe['Nom']}");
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

  void _initializeData() {
    if (widget.initialData != null) {
      final data = widget.initialData!;

      // Pré-remplir les champs
      _nomController.text = data['Nom_vaccin']?.toString() ?? '';
      _lieuController.text = data['Lieu']?.toString() ?? '';
      _medecinController.text = data['Medecin']?.toString() ?? '';
      _numeroLotController.text = data['Numero_lot']?.toString() ?? '';
      _notesController.text = data['Notes']?.toString() ?? '';

      _selectedVaccin = data['Nom_vaccin']?.toString();
      _selectedType = data['Type']?.toString();
      _selectedStatut = data['Statut']?.toString();

      // Si c'est une édition, utiliser l'id_bebe existant
      if (data['id_bebe'] != null) {
        _selectedBebeId = data['id_bebe'] is int
            ? data['id_bebe'] as int
            : int.tryParse(data['id_bebe'].toString());
      }

      // Corriger la gestion des dates
      if (data['Date_prevue'] != null) {
        if (data['Date_prevue'] is DateTime) {
          _datePrevue = data['Date_prevue'];
        } else if (data['Date_prevue'] is String) {
          _datePrevue = DateTime.tryParse(data['Date_prevue'].toString());
        }
      }

      if (data['Date_administree'] != null) {
        if (data['Date_administree'] is DateTime) {
          _dateAdministree = data['Date_administree'];
        } else if (data['Date_administree'] is String) {
          _dateAdministree = DateTime.tryParse(data['Date_administree'].toString());
        }
      }

      // Vérifier si c'est un vaccin personnalisé
      _customVaccin = !_vaccinOptions.contains(_selectedVaccin);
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

  Future<void> _selectDate({bool isPrevue = true}) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: isPrevue ? (_datePrevue ?? DateTime.now()) : (_dateAdministree ?? DateTime.now()),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );

    if (picked != null && mounted) {
      setState(() {
        if (isPrevue) {
          _datePrevue = picked;
        } else {
          _dateAdministree = picked;
        }
      });
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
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

      if (_datePrevue == null) {
        _showMessage('Veuillez sélectionner une date prévue');
        return;
      }

      if (_selectedStatut == 'Fait' && _dateAdministree == null) {
        _showMessage('Veuillez sélectionner la date d\'administration pour un vaccin fait');
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        final nomVaccin = _nomController.text.trim();
        final type = _selectedType ?? 'Obligatoire';
        final statut = _selectedStatut ?? 'Prévu';

        if (widget.initialData != null) {
          // Mise à jour
          final result = await Vaccinations.updateVaccination(
            widget.initialData!['id'],
            nomVaccin,
            type,
            _datePrevue!,
            _dateAdministree,
            _lieuController.text.trim(),
            _medecinController.text.trim(),
            _numeroLotController.text.trim(),
            statut,
            _notesController.text.trim(),
            _selectedBebeId!, // Utiliser l'ID sélectionné
          );

          if (result['success'] == true) {
            if (mounted) Navigator.pop(context, true);
          } else {
            throw Exception(result['error'] ?? 'Échec de la mise à jour');
          }
        } else {
          // Création
          final result = await Vaccinations.createVaccination(
            nomVaccin,
            type,
            _datePrevue!,
            _dateAdministree,
            _lieuController.text.trim(),
            _medecinController.text.trim(),
            _numeroLotController.text.trim(),
            statut,
            _notesController.text.trim(),
            _selectedBebeId!, // Utiliser l'ID sélectionné
          );

          if (result['success'] == true) {
            if (mounted) Navigator.pop(context, true);
          } else {
            throw Exception(result['error'] ?? 'Échec de la création');
          }
        }
      } catch (e) {
        debugPrint('Erreur: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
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
              'Vous devez d\'abord ajouter un bébé avant de créer une vaccination.',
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

  Widget _buildDateField({
    required String label,
    required DateTime? date,
    required bool isRequired,
    required bool isPrevue,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label${isRequired ? ' *' : ''}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        InkWell(
          onTap: () => _selectDate(isPrevue: isPrevue),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(4),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    date != null
                        ? DateFormat('dd/MM/yyyy').format(date)
                        : 'Sélectionner',
                    style: TextStyle(
                      color: date != null ? Colors.black : Colors.grey,
                      fontSize: 16,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 8),
                const Icon(Icons.calendar_today, color: Colors.grey, size: 20),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDropdown({
    required String label,
    required List<String> options,
    required String? value,
    required ValueChanged<String?> onChanged,
    bool isRequired = false,
    String? hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label${isRequired ? ' *' : ''}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          decoration: InputDecoration(
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          hint: hint != null ? Text(hint) : null,
          isExpanded: true,
          items: options.map((String option) {
            return DropdownMenuItem<String>(
              value: option,
              child: Text(option),
            );
          }).toList(),
          onChanged: onChanged,
          validator: isRequired && value == null
              ? (value) => 'Veuillez sélectionner une valeur'
              : null,
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required TextEditingController controller,
    bool isRequired = false,
    String? hintText,
    int maxLines = 1,
    TextInputType keyboardType = TextInputType.text,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$label${isRequired ? ' *' : ''}',
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          maxLines: maxLines,
          keyboardType: keyboardType,
          decoration: InputDecoration(
            hintText: hintText,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(4),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 15),
          ),
          validator: isRequired
              ? (value) {
            if (value == null || value.isEmpty) {
              return 'Ce champ est requis';
            }
            return null;
          }
              : null,
        ),
      ],
    );
  }

  Future<void> _deleteVaccination() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cette vaccination ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      setState(() {
        _isLoading = true;
      });

      try {
        final result = await Vaccinations.deleteVaccination(widget.initialData!['id']);
        if (result['success'] == true) {
          if (mounted) Navigator.pop(context, true);
        } else {
          throw Exception(result['error'] ?? 'Erreur lors de la suppression');
        }
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${e.toString()}'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  bool get _canSave {
    return _selectedBebeId != null &&
        !_isLoading &&
        _nomController.text.trim().isNotEmpty &&
        _selectedType != null &&
        _selectedStatut != null &&
        _datePrevue != null &&
        _bebes.any((b) {
          final int id = b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
          return id == _selectedBebeId;
        }) &&
        !(_selectedStatut == 'Fait' && _dateAdministree == null);
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Modifier la vaccination' : 'Nouvelle vaccination'),
        actions: [
          if (isEdit)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _deleteVaccination,
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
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
                            'Vaccination pour ${_bebes.firstWhere((b) {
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

                // Nom du vaccin et Type en colonne sur petit écran
                if (screenWidth < 400) ...[
                  // Version verticale pour petits écrans
                  _buildDropdown(
                    label: 'Vaccin',
                    options: _vaccinOptions,
                    value: _customVaccin ? null : _selectedVaccin,
                    onChanged: (value) {
                      setState(() {
                        _selectedVaccin = value;
                        _customVaccin = value == 'Autre';
                        if (!_customVaccin && value != null) {
                          _nomController.text = value;
                        } else if (value == 'Autre') {
                          _nomController.clear();
                        }
                      });
                    },
                    isRequired: true,
                    hint: 'Sélectionner un vaccin',
                  ),
                  const SizedBox(height: 20),
                  _buildDropdown(
                    label: 'Type',
                    options: _typeOptions,
                    value: _selectedType,
                    onChanged: (value) {
                      setState(() {
                        _selectedType = value;
                      });
                    },
                    isRequired: true,
                    hint: 'Type',
                  ),
                ] else ...[
                  // Version horizontale pour écrans plus larges
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildDropdown(
                          label: 'Vaccin',
                          options: _vaccinOptions,
                          value: _customVaccin ? null : _selectedVaccin,
                          onChanged: (value) {
                            setState(() {
                              _selectedVaccin = value;
                              _customVaccin = value == 'Autre';
                              if (!_customVaccin && value != null) {
                                _nomController.text = value;
                              } else if (value == 'Autre') {
                                _nomController.clear();
                              }
                            });
                          },
                          isRequired: true,
                          hint: 'Sélectionner un vaccin',
                        ),
                      ),
                      const SizedBox(width: 10),
                      SizedBox(
                        width: screenWidth < 500 ? 120 : 150,
                        child: _buildDropdown(
                          label: 'Type',
                          options: _typeOptions,
                          value: _selectedType,
                          onChanged: (value) {
                            setState(() {
                              _selectedType = value;
                            });
                          },
                          isRequired: true,
                          hint: 'Type',
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                // Champ personnalisé pour le nom du vaccin
                if (_customVaccin)
                  Column(
                    children: [
                      _buildTextField(
                        label: 'Nom du vaccin',
                        controller: _nomController,
                        isRequired: true,
                        hintText: 'Entrer le nom du vaccin',
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),

                // Dates en colonne sur petit écran
                if (screenWidth < 400) ...[
                  _buildDateField(
                    label: 'Date prévue',
                    date: _datePrevue,
                    isRequired: true,
                    isPrevue: true,
                  ),
                  const SizedBox(height: 20),
                  _buildDateField(
                    label: 'Date administrée',
                    date: _dateAdministree,
                    isRequired: false,
                    isPrevue: false,
                  ),
                ] else ...[
                  // Version horizontale avec espacement adaptatif
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildDateField(
                          label: 'Date prévue',
                          date: _datePrevue,
                          isRequired: true,
                          isPrevue: true,
                        ),
                      ),
                      SizedBox(width: screenWidth < 500 ? 8 : 10),
                      Expanded(
                        child: _buildDateField(
                          label: 'Date administrée',
                          date: _dateAdministree,
                          isRequired: false,
                          isPrevue: false,
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                // Statut
                _buildDropdown(
                  label: 'Statut',
                  options: _statutOptions,
                  value: _selectedStatut,
                  onChanged: (value) {
                    setState(() {
                      _selectedStatut = value;
                      if (value == 'Fait' && _dateAdministree == null) {
                        _dateAdministree = DateTime.now();
                      } else if (value != 'Fait') {
                        _dateAdministree = null;
                      }
                    });
                  },
                  isRequired: true,
                  hint: 'Sélectionner un statut',
                ),
                const SizedBox(height: 20),

                // Lieu et Médecin en colonne sur petit écran
                if (screenWidth < 400) ...[
                  _buildTextField(
                    label: 'Lieu',
                    controller: _lieuController,
                    hintText: 'Ex: Centre de santé, Hôpital...',
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    label: 'Médecin',
                    controller: _medecinController,
                    hintText: 'Nom du médecin',
                  ),
                ] else ...[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'Lieu',
                          controller: _lieuController,
                          hintText: 'Ex: Centre de santé, Hôpital...',
                        ),
                      ),
                      SizedBox(width: screenWidth < 500 ? 8 : 10),
                      Expanded(
                        child: _buildTextField(
                          label: 'Médecin',
                          controller: _medecinController,
                          hintText: 'Nom du médecin',
                        ),
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 20),

                // Numéro de lot
                _buildTextField(
                  label: 'Numéro de lot',
                  controller: _numeroLotController,
                  hintText: 'Ex: A123B456',
                ),
                const SizedBox(height: 20),

                // Notes
                _buildTextField(
                  label: 'Notes',
                  controller: _notesController,
                  hintText: 'Observations, effets secondaires...',
                  maxLines: 3,
                ),
                const SizedBox(height: 30),

                // Boutons en colonne sur petit écran
                if (screenWidth < 400) ...[
                  ElevatedButton(
                    onPressed: _canSave ? _submitForm : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _canSave ? Colors.blue : Colors.grey,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                    child: Text(
                      isEdit ? 'Mettre à jour' : 'Enregistrer',
                      style: TextStyle(
                        color: _canSave ? Colors.white : Colors.black54,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      side: const BorderSide(color: Colors.grey),
                    ),
                    child: const Text(
                      'Annuler',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.grey,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ] else ...[
                  // Boutons horizontaux pour écrans plus larges
                  Row(
                    children: [
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _canSave ? _submitForm : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: _canSave ? Colors.blue : Colors.grey,
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          child: Text(
                            isEdit ? 'Mettre à jour' : 'Enregistrer',
                            style: TextStyle(
                              color: _canSave ? Colors.white : Colors.black54,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                      SizedBox(width: screenWidth < 500 ? 8 : 10),
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => Navigator.pop(context),
                          style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8),
                            ),
                            side: const BorderSide(color: Colors.grey),
                          ),
                          child: const Text(
                            'Annuler',
                            style: TextStyle(
                              fontSize: 16,
                              color: Colors.grey,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],

                // Info sur les champs obligatoires
                const Padding(
                  padding: EdgeInsets.only(top: 16.0),
                  child: Text(
                    '* Champs obligatoires',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey,
                      fontStyle: FontStyle.italic,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}