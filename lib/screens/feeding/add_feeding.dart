import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/alimentations.dart';

class AddFeedingScreen extends StatefulWidget {
  final int? bebeId;
  final Map<String, dynamic>? initialData;

  const AddFeedingScreen({
    Key? key,
    this.bebeId,
    this.initialData,
  }) : super(key: key);

  @override
  State<AddFeedingScreen> createState() => _AddFeedingScreenState();
}

class _AddFeedingScreenState extends State<AddFeedingScreen> {
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;

  // Listes pour les dropdowns (adaptées à votre classe)
  final List<String> _typeOptions = [
    'Lait maternel',
    'Artificiel',
    'Solide',
    'Mixte'
  ];

  final List<String> _reactionOptions = [
    'Bonne',
    'Neutre',
    'Refusé',
    'Allergique'
  ];

  // Contrôleurs
  TextEditingController _nomAlimentController = TextEditingController();
  TextEditingController _quantiteController = TextEditingController();
  TextEditingController _notesController = TextEditingController();
  TextEditingController _dateController = TextEditingController();
  TextEditingController _heureController = TextEditingController();

  // Variables pour les dropdowns
  String? _selectedType;
  String? _selectedReaction;
  DateTime? _selectedDate;

  @override
  void initState() {
    super.initState();
    _initializeData();
  }

  void _initializeData() {
    if (widget.initialData != null) {
      final data = widget.initialData!;

      // Pré-remplir les champs
      _nomAlimentController.text = data['Nom_aliment']?.toString() ?? '';
      _quantiteController.text = data['Quantite']?.toString() ?? '';
      _notesController.text = data['Notes']?.toString() ?? '';

      _selectedType = data['Type']?.toString();
      _selectedReaction = data['Reaction']?.toString();

      // Gérer la date
      final dateStr = data['Date']?.toString();
      if (dateStr != null) {
        final date = DateTime.tryParse(dateStr);
        if (date != null) {
          _selectedDate = date;
          _dateController.text = DateFormat('yyyy-MM-dd').format(date);
        }
      }

      // Gérer l'heure
      final heure = data['Heure']?.toString();
      if (heure != null) {
        _heureController.text = heure;
      }
    } else {
      // Valeurs par défaut pour une nouvelle alimentation
      _selectedDate = DateTime.now();
      _dateController.text = DateFormat('yyyy-MM-dd').format(_selectedDate!);
      _heureController.text = DateFormat('HH:mm').format(DateTime.now());
      _selectedType = 'Lait maternel';
      _selectedReaction = 'Bonne';
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate ?? DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: Locale('fr', 'FR'),
    );

    if (picked != null) {
      setState(() {
        _selectedDate = picked;
        _dateController.text = DateFormat('yyyy-MM-dd').format(picked);
      });
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.now(),
    );

    if (picked != null) {
      setState(() {
        _heureController.text = '${picked.hour.toString().padLeft(2, '0')}:${picked.minute.toString().padLeft(2, '0')}';
      });
    }
  }

  Future<void> _submitForm() async {
    if (_formKey.currentState!.validate()) {
      // Validation des champs requis
      if (_selectedType == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veuillez sélectionner le type d\'alimentation'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_selectedReaction == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veuillez sélectionner la réaction'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_selectedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veuillez sélectionner une date'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      if (_heureController.text.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Veuillez saisir l\'heure'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() {
        _isLoading = true;
      });

      try {
        // Convertir la quantité si elle existe
        final quantiteStr = _quantiteController.text.trim();
        final quantite = quantiteStr.isNotEmpty ? quantiteStr : null;

        if (widget.initialData != null) {
          // Mise à jour - utiliser votre méthode updateAlimentation
          final result = await Alimentations.updateAlimentation(
            widget.initialData!['id'],
            _selectedDate!,
            _heureController.text,
            _selectedType!,
            _nomAlimentController.text.isNotEmpty ? _nomAlimentController.text : null,
            quantite,
            _selectedReaction!,
            _notesController.text.isNotEmpty ? _notesController.text : null,
            widget.bebeId ?? widget.initialData!['id_bebe'],
          );

          if (result['rows_affected'] != null && result['rows_affected'] > 0) {
            Navigator.pop(context, true);
          }
        } else {
          // Création - utiliser votre méthode createAlimentation
          final result = await Alimentations.createAlimentation(
            _selectedDate!,
            _heureController.text,
            _selectedType!,
            _nomAlimentController.text.isNotEmpty ? _nomAlimentController.text : null,
            quantite,
            _selectedReaction!,
            _notesController.text.isNotEmpty ? _notesController.text : null,
            widget.bebeId!,
          );

          if (result['id'] != null) {
            Navigator.pop(context, true);
          }
        }
      } catch (e) {
        print('Erreur: $e');
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: $e'),
            backgroundColor: Colors.red,
          ),
        );
      } finally {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Widget _buildDateTimeField() {
    return Row(
      children: [
        Expanded(
          child: InkWell(
            onTap: () => _selectDate(context),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Date *',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.calendar_today),
              ),
              child: Text(
                _dateController.text.isNotEmpty
                    ? DateFormat('dd/MM/yyyy').format(DateTime.parse(_dateController.text))
                    : 'Sélectionner une date',
                style: TextStyle(
                  color: _dateController.text.isNotEmpty ? Colors.black : Colors.grey,
                ),
              ),
            ),
          ),
        ),
        SizedBox(width: 10),
        Expanded(
          child: InkWell(
            onTap: () => _selectTime(context),
            child: InputDecorator(
              decoration: InputDecoration(
                labelText: 'Heure *',
                border: OutlineInputBorder(),
                suffixIcon: Icon(Icons.access_time),
              ),
              child: Text(
                _heureController.text.isNotEmpty
                    ? _heureController.text
                    : 'Sélectionner l\'heure',
                style: TextStyle(
                  color: _heureController.text.isNotEmpty ? Colors.black : Colors.grey,
                ),
              ),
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
    return DropdownButtonFormField<String>(
      value: value,
      decoration: InputDecoration(
        labelText: label + (isRequired ? ' *' : ''),
        border: OutlineInputBorder(),
      ),
      hint: hint != null ? Text(hint) : null,
      items: options.map((String option) {
        return DropdownMenuItem<String>(
          value: option,
          child: Text(option),
        );
      }).toList(),
      onChanged: onChanged,
      validator: isRequired && value == null
          ? (value) => 'Ce champ est requis'
          : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final isEdit = widget.initialData != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEdit ? 'Modifier l\'alimentation' : 'Nouvelle alimentation'),
        actions: [
          if (isEdit)
            IconButton(
              icon: Icon(Icons.delete),
              onPressed: () async {
                final confirm = await showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text('Confirmer la suppression'),
                    content: Text('Êtes-vous sûr de vouloir supprimer cette alimentation ?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context, false),
                        child: Text('Annuler'),
                      ),
                      ElevatedButton(
                        onPressed: () => Navigator.pop(context, true),
                        child: Text('Supprimer'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                        ),
                      ),
                    ],
                  ),
                );

                if (confirm == true) {
                  final result = await Alimentations.deleteAlimentation(widget.initialData!['id']);
                  if (result['success'] == true) {
                    Navigator.pop(context, true);
                  }
                }
              },
            ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : Form(
        key: _formKey,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Date et heure
                _buildDateTimeField(),
                SizedBox(height: 16),

                // Type et réaction
                Row(
                  children: [
                    Expanded(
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
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: _buildDropdown(
                        label: 'Réaction',
                        options: _reactionOptions,
                        value: _selectedReaction,
                        onChanged: (value) {
                          setState(() {
                            _selectedReaction = value;
                          });
                        },
                        isRequired: true,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 16),

                // Nom de l'aliment
                TextFormField(
                  controller: _nomAlimentController,
                  decoration: InputDecoration(
                    labelText: 'Nom de l\'aliment',
                    border: OutlineInputBorder(),
                    hintText: _selectedType == 'Lait maternel'
                        ? 'Allaitement direct'
                        : _selectedType == 'Artificiel'
                        ? 'Ex: Préparation infantile'
                        : _selectedType == 'Solide'
                        ? 'Ex: Purée de carotte'
                        : 'Ex: Aliments variés',
                  ),
                ),
                SizedBox(height: 16),

                // Quantité
                TextFormField(
                  controller: _quantiteController,
                  decoration: InputDecoration(
                    labelText: 'Quantité (ml/g)',
                    border: OutlineInputBorder(),
                    hintText: _selectedType == 'Lait maternel'
                        ? 'Durée en minutes (ex: 20)'
                        : 'Quantité en ml ou g',
                  ),
                  keyboardType: TextInputType.number,
                ),
                SizedBox(height: 16),

                // Notes
                TextFormField(
                  controller: _notesController,
                  decoration: InputDecoration(
                    labelText: 'Notes',
                    border: OutlineInputBorder(),
                    hintText: 'Observations, comportement, remarques...',
                  ),
                  maxLines: 3,
                  minLines: 2,
                ),
                SizedBox(height: 24),

                // Boutons
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _submitForm,
                        child: Text(
                          isEdit ? 'Mettre à jour' : 'Enregistrer',
                          style: TextStyle(color: Colors.white),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blue,
                          padding: EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                    SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Annuler'),
                        style: OutlinedButton.styleFrom(
                          padding: EdgeInsets.symmetric(vertical: 16),
                        ),
                      ),
                    ),
                  ],
                ),

                // Info sur les champs obligatoires
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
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