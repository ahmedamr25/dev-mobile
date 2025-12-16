import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import './milestone_detail.dart';

class MilestoneListScreen extends StatefulWidget {
  @override
  State<MilestoneListScreen> createState() => _MilestoneListScreenState();
}

class _MilestoneListScreenState extends State<MilestoneListScreen> {
  List<Map<String, dynamic>> _milestones = [];
  bool _isLoading = true;
  int? _bebeId;
  TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Tous';
  int _selectedFilter = 0; // 0: Tous, 1: Atteints, 2: Non atteints

  final List<String> _categories = [
    'Tous',
    'Moteur',
    'Social',
    'Langage',
    'Cognitif'
  ];

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    _bebeId = args?['bebeId'];
    _loadMilestones();
  }

  Future<void> _loadMilestones() async {
    // Jalons prédéfinis (pour MVP - à remplacer par base de données)
    final predefinedMilestones = [
      {
        'id': 1,
        'name': 'Premier sourire social',
        'category': 'Social',
        'expected_age': 2,
        'description': 'Le bébé sourit en réponse à vos sourires et interactions',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 2,
        'name': 'Tenir la tête droite',
        'category': 'Moteur',
        'expected_age': 3,
        'description': 'Le bébé peut maintenir sa tête droite lorsqu\'il est porté',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 3,
        'name': 'Se retourner du dos au ventre',
        'category': 'Moteur',
        'expected_age': 5,
        'description': 'Le bébé peut se retourner spontanément',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 4,
        'name': 'S\'asseoir sans soutien',
        'category': 'Moteur',
        'expected_age': 7,
        'description': 'Le bébé peut rester assis seul pendant plusieurs secondes',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 5,
        'name': 'Dire "maman" ou "papa"',
        'category': 'Langage',
        'expected_age': 12,
        'description': 'Le bébé prononce ses premiers mots avec intention',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 6,
        'name': 'Marcher seul',
        'category': 'Moteur',
        'expected_age': 15,
        'description': 'Le bébé fait ses premiers pas sans aide',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 7,
        'name': 'Pointer du doigt',
        'category': 'Social',
        'expected_age': 12,
        'description': 'Le bébé pointe pour montrer son intérêt',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 8,
        'name': 'Faire "au revoir"',
        'category': 'Social',
        'expected_age': 10,
        'description': 'Le bébé imite le geste de dire au revoir',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 9,
        'name': 'Attraper un objet',
        'category': 'Moteur',
        'expected_age': 4,
        'description': 'Le bébé saisit volontairement des objets',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
      {
        'id': 10,
        'name': 'Babiller',
        'category': 'Langage',
        'expected_age': 6,
        'description': 'Le bébé produit des suites de syllabes (ba-ba, ma-ma)',
        'achieved': false,
        'date_achieved': null,
        'notes': '',
        'id_bebe': _bebeId,
      },
    ];

    await Future.delayed(Duration(milliseconds: 500));

    setState(() {
      _milestones = predefinedMilestones;
      _isLoading = false;
    });
  }

  void _applyFilters() {
    setState(() {});
  }

  List<Map<String, dynamic>> _getFilteredMilestones() {
    List<Map<String, dynamic>> filtered = List.from(_milestones);

    // Filtre par catégorie
    if (_selectedCategory != 'Tous') {
      filtered = filtered.where((m) => m['category'] == _selectedCategory).toList();
    }

    // Filtre par statut
    if (_selectedFilter == 1) {
      filtered = filtered.where((m) => m['achieved'] == true).toList();
    } else if (_selectedFilter == 2) {
      filtered = filtered.where((m) => m['achieved'] == false).toList();
    }

    // Filtre par recherche
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((m) {
        final name = m['name']?.toString().toLowerCase() ?? '';
        final category = m['category']?.toString().toLowerCase() ?? '';
        final description = m['description']?.toString().toLowerCase() ?? '';
        final notes = m['notes']?.toString().toLowerCase() ?? '';
        return name.contains(query) ||
            category.contains(query) ||
            description.contains(query) ||
            notes.contains(query);
      }).toList();
    }

    // Trier par âge attendu puis par nom
    filtered.sort((a, b) {
      final ageCompare = (a['expected_age'] as int).compareTo(b['expected_age'] as int);
      if (ageCompare != 0) return ageCompare;
      return (a['name'] as String).compareTo(b['name'] as String);
    });

    return filtered;
  }

  void _toggleMilestone(int id) {
    setState(() {
      final index = _milestones.indexWhere((m) => m['id'] == id);
      if (index != -1) {
        _milestones[index]['achieved'] = !_milestones[index]['achieved'];
        if (_milestones[index]['achieved']) {
          _milestones[index]['date_achieved'] = DateTime.now().toIso8601String();
        } else {
          _milestones[index]['date_achieved'] = null;
        }
      }
    });

    final milestone = _milestones.firstWhere((m) => m['id'] == id);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(milestone['achieved']
            ? '${milestone['name']} marqué comme atteint'
            : '${milestone['name']} marqué comme non atteint'),
        backgroundColor: milestone['achieved'] ? Colors.green : Colors.orange,
      ),
    );
  }

  void _showMilestoneDetail(Map<String, dynamic> milestone) async {
    final updatedMilestone = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => MilestoneDetailScreen(
        milestone: milestone,
        onUpdate: (updated) {
          // Mettre à jour localement
          final index = _milestones.indexWhere((m) => m['id'] == milestone['id']);
          if (index != -1) {
            setState(() {
              _milestones[index] = updated;
            });
          }
        },
      ),
    );

    if (updatedMilestone != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Jalon "${updatedMilestone['name']}" mis à jour'),
          backgroundColor: Colors.green,
        ),
      );
    }
  }

  Widget _buildStatsCard() {
    final total = _milestones.length;
    final achieved = _milestones.where((m) => m['achieved'] == true).length;
    final pending = total - achieved;
    final percentage = total > 0 ? ((achieved / total) * 100).toInt() : 0;

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatItem('Total', '$total', Icons.flag),
                _buildStatItem('Atteints', '$achieved', Icons.check_circle, Colors.green),
                _buildStatItem('En attente', '$pending', Icons.schedule, Colors.orange),
              ],
            ),
            SizedBox(height: 8),
            LinearProgressIndicator(
              value: total > 0 ? achieved / total : 0,
              backgroundColor: Colors.grey[200],
              color: Colors.green,
              minHeight: 8,
            ),
            SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Progression',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  '$percentage%',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    color: Colors.green,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String label, String value, IconData icon, [Color? color]) {
    return Column(
      children: [
        Icon(icon, color: color ?? Colors.blue, size: 20),
        SizedBox(height: 2),
        Text(
          value,
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: TextStyle(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildCategoryChip(String category, bool isSelected) {
    return Padding(
      padding: const EdgeInsets.only(right: 4.0),
      child: FilterChip(
        label: Text(category),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            _selectedCategory = selected ? category : 'Tous';
            _applyFilters();
          });
        },
        backgroundColor: Colors.grey[100],
        selectedColor: _getCategoryColor(category).withOpacity(0.2),
        labelStyle: TextStyle(
          color: isSelected ? _getCategoryColor(category) : Colors.grey[700],
        ),
        checkmarkColor: _getCategoryColor(category),
      ),
    );
  }

  Widget _buildStatusChip(String label, int filterIndex, IconData icon, Color color) {
    return Padding(
      padding: const EdgeInsets.only(right: 4.0),
      child: FilterChip(
        label: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16),
            SizedBox(width: 4),
            Text(label),
          ],
        ),
        selected: _selectedFilter == filterIndex,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = selected ? filterIndex : 0;
            _applyFilters();
          });
        },
        backgroundColor: Colors.grey[100],
        selectedColor: color.withOpacity(0.2),
        labelStyle: TextStyle(
          color: _selectedFilter == filterIndex ? color : Colors.grey[700],
        ),
        checkmarkColor: color,
      ),
    );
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

  IconData _getCategoryIcon(String category) {
    switch (category) {
      case 'Moteur': return Icons.directions_run;
      case 'Social': return Icons.people;
      case 'Langage': return Icons.chat;
      case 'Cognitif': return Icons.psychology;
      default: return Icons.flag;
    }
  }

  Widget _buildMilestoneCard(Map<String, dynamic> milestone) {
    final isAchieved = milestone['achieved'] == true;
    final dateAchieved = milestone['date_achieved'];
    final category = milestone['category'];
    final categoryColor = _getCategoryColor(category);

    DateTime? achievedDate;
    if (dateAchieved != null && dateAchieved is String) {
      achievedDate = DateTime.tryParse(dateAchieved);
    }

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () => _showMilestoneDetail(milestone),
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              // Statut
              Container(
                width: 50,
                child: Column(
                  children: [
                    Icon(
                      isAchieved ? Icons.check_circle : Icons.flag,
                      color: isAchieved ? Colors.green : categoryColor,
                      size: 24,
                    ),
                    SizedBox(height: 4),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: isAchieved ? Colors.green.withOpacity(0.1) : categoryColor.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        isAchieved ? 'Oui' : 'Non',
                        style: TextStyle(
                          color: isAchieved ? Colors.green : categoryColor,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: 12),

              // Détails
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            milestone['name'] ?? 'Jalon',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              decoration: isAchieved ? TextDecoration.lineThrough : null,
                            ),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        IconButton(
                          icon: Icon(Icons.edit, size: 18),
                          color: Colors.grey,
                          onPressed: () => _showMilestoneDetail(milestone),
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),

                    // Catégorie et âge
                    Row(
                      children: [
                        Icon(_getCategoryIcon(category), size: 14, color: categoryColor),
                        SizedBox(width: 4),
                        Text(
                          category,
                          style: TextStyle(fontSize: 12, color: categoryColor),
                        ),
                        SizedBox(width: 8),
                        Icon(Icons.calendar_month, size: 14, color: Colors.grey),
                        SizedBox(width: 4),
                        Text(
                          '${milestone['expected_age']} mois',
                          style: TextStyle(fontSize: 12, color: Colors.grey),
                        ),
                      ],
                    ),

                    // Description
                    if (milestone['description'] != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Text(
                          milestone['description'],
                          style: TextStyle(fontSize: 12, color: Colors.grey[600]),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),

                    // Date d'atteinte
                    if (isAchieved && achievedDate != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Row(
                          children: [
                            Icon(Icons.calendar_today, size: 12, color: Colors.green),
                            SizedBox(width: 4),
                            Text(
                              'Atteint le ${DateFormat('dd/MM/yyyy').format(achievedDate)}',
                              style: TextStyle(fontSize: 11, color: Colors.green),
                            ),
                          ],
                        ),
                      ),

                    // Notes
                    if (milestone['notes'] != null && (milestone['notes'] as String).isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 4.0),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.note, size: 12, color: Colors.grey),
                            SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                milestone['notes'],
                                style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filteredMilestones = _getFilteredMilestones();

    return Scaffold(
      appBar: AppBar(
        title: Text('Jalons de développement'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _loadMilestones,
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: Column(
        children: [
          // Recherche et filtres
          Card(
            margin: EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Rechercher un jalon...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    ),
                    onChanged: (value) => _applyFilters(),
                  ),
                  SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildStatusChip('Tous', 0, Icons.all_inclusive, Colors.blue),
                        _buildStatusChip('Atteints', 1, Icons.check, Colors.green),
                        _buildStatusChip('Non atteints', 2, Icons.pending, Colors.orange),
                      ],
                    ),
                  ),
                  SizedBox(height: 4),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: _categories.map((category) {
                        return _buildCategoryChip(category, _selectedCategory == category);
                      }).toList(),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Statistiques
          if (!_isLoading && _milestones.isNotEmpty)
            _buildStatsCard(),

          // Liste ou état vide
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _milestones.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.flag,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucun jalon disponible',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Les jalons seront bientôt disponibles',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : filteredMilestones.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off,
                    size: 60,
                    color: Colors.grey[300],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucun résultat',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                  if (_searchController.text.isNotEmpty ||
                      _selectedFilter > 0 ||
                      _selectedCategory != 'Tous')
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: TextButton(
                        onPressed: () {
                          _searchController.clear();
                          _selectedFilter = 0;
                          _selectedCategory = 'Tous';
                          _applyFilters();
                        },
                        child: Text('Réinitialiser les filtres'),
                      ),
                    ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadMilestones,
              child: ListView.builder(
                itemCount: filteredMilestones.length,
                itemBuilder: (context, index) {
                  return _buildMilestoneCard(filteredMilestones[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}