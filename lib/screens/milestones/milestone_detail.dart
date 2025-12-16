import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class MilestoneDetailScreen extends StatefulWidget {
  final Map<String, dynamic> milestone;
  final Function(Map<String, dynamic>) onUpdate;

  const MilestoneDetailScreen({
    Key? key,
    required this.milestone,
    required this.onUpdate,
  }) : super(key: key);

  @override
  State<MilestoneDetailScreen> createState() => _MilestoneDetailScreenState();
}

class _MilestoneDetailScreenState extends State<MilestoneDetailScreen> {
  final _formKey = GlobalKey<FormState>();
  late Map<String, dynamic> _milestone;
  DateTime? _selectedDate;
  TextEditingController _notesController = TextEditingController();
  bool _isAchieved = false;

  @override
  void initState() {
    super.initState();
    _milestone = Map<String, dynamic>.from(widget.milestone);
    _isAchieved = _milestone['achieved'] == true;

    // Initialiser la date si déjà atteint
    if (_isAchieved && _milestone['date_achieved'] != null) {
      try {
        if (_milestone['date_achieved'] is String) {
          _selectedDate = DateTime.parse(_milestone['date_achieved']);
        }
      } catch (e) {
        _selectedDate = DateTime.now();
      }
    }

    _notesController.text = _milestone['notes']?.toString() ?? '';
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
      });
    }
  }

  void _saveChanges() {
    if (_isAchieved && _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Veuillez sélectionner une date pour marquer ce jalon comme atteint'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Mettre à jour le jalon
    _milestone['achieved'] = _isAchieved;

    if (_isAchieved) {
      _milestone['date_achieved'] = _selectedDate?.toIso8601String();
    } else {
      _milestone['date_achieved'] = null;
    }

    _milestone['notes'] = _notesController.text.trim();

    widget.onUpdate(_milestone);
    Navigator.pop(context, _milestone);
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Moteur': return Colors.blue;
      case 'Social': return Colors.purple;
      case 'Langage': return Colors.orange;
      case 'Cognitif': return Colors.red;
      default: return Colors.grey;
    }
  }

  Widget _buildCategoryChip() {
    return Chip(
      label: Text(
        _milestone['category'] ?? 'Non catégorisé',
        style: TextStyle(color: Colors.white),
      ),
      backgroundColor: _getCategoryColor(_milestone['category']),
    );
  }

  Widget _buildDateField() {
    return InkWell(
      onTap: () => _selectDate(context),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: 'Date d\'atteinte *',
          border: OutlineInputBorder(),
          suffixIcon: Icon(Icons.calendar_today),
          errorText: _isAchieved && _selectedDate == null ? 'Ce champ est requis' : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _selectedDate != null
                  ? DateFormat('dd/MM/yyyy').format(_selectedDate!)
                  : 'Sélectionner une date',
              style: TextStyle(
                color: _selectedDate != null ? Colors.black : Colors.grey,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, [Color? color]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: color ?? Colors.grey),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.black87,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Row(
        children: [
          Icon(
            _isAchieved ? Icons.check_circle : Icons.flag,
            color: _isAchieved ? Colors.green : _getCategoryColor(_milestone['category']),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Text(
              _milestone['name'] ?? 'Jalon',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
          ),
        ],
      ),
      content: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Catégorie
              _buildCategoryChip(),
              SizedBox(height: 16),

              // Informations principales
              _buildInfoRow(
                Icons.calendar_month,
                'Âge attendu',
                '${_milestone['expected_age']} mois',
                Colors.blue,
              ),

              // Description
              if (_milestone['description'] != null && _milestone['description'].toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Description:',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: Colors.grey[600],
                        ),
                      ),
                      SizedBox(height: 4),
                      Container(
                        padding: EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.grey[50],
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          _milestone['description'].toString(),
                          style: TextStyle(fontSize: 14),
                        ),
                      ),
                    ],
                  ),
                ),

              // Statut
              SwitchListTile(
                title: Text(
                  'Marquer comme atteint',
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: _isAchieved ? Colors.green : Colors.grey[700],
                  ),
                ),
                subtitle: Text(
                  _isAchieved ? 'Ce jalon a été atteint' : 'Ce jalon n\'a pas encore été atteint',
                  style: TextStyle(fontSize: 12),
                ),
                value: _isAchieved,
                onChanged: (value) {
                  setState(() {
                    _isAchieved = value;
                    if (_isAchieved && _selectedDate == null) {
                      _selectedDate = DateTime.now();
                    }
                  });
                },
                activeColor: Colors.green,
                dense: true,
              ),

              // Date (visible seulement si atteint)
              if (_isAchieved) ...[
                SizedBox(height: 16),
                _buildDateField(),
                SizedBox(height: 16),
              ],

              // Notes
              TextFormField(
                controller: _notesController,
                decoration: InputDecoration(
                  labelText: 'Notes personnelles',
                  border: OutlineInputBorder(),
                  hintText: 'Ajoutez vos observations, souvenirs, photos...',
                  alignLabelWithHint: true,
                ),
                maxLines: 4,
                minLines: 2,
              ),
              SizedBox(height: 8),

              // Indicateur de champ requis
              if (_isAchieved)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8.0),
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
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: _saveChanges,
          child: Text('Enregistrer'),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue,
            foregroundColor: Colors.white,
          ),
        ),
      ],
      actionsPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
    );
  }
}