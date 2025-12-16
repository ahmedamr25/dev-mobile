import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'add_feeding.dart';
import '../../database/alimentations.dart';
import '../../database/bebes.dart';

class FeedingLogListScreen extends StatefulWidget {
  @override
  State<FeedingLogListScreen> createState() => _FeedingLogListScreenState();
}

class _FeedingLogListScreenState extends State<FeedingLogListScreen> {
  List<Map<String, dynamic>> _feedings = [];
  List<Map<String, dynamic>> _filteredFeedings = [];
  Map<String, dynamic>? _bebe;
  bool _isLoading = true;
  TextEditingController _searchController = TextEditingController();
  int _selectedFilter = 0; // 0: Tous, 1: Aujourd'hui, 2: Par type, 3: Par réaction
  String? _selectedTypeFilter;
  String? _selectedReactionFilter;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    final bebeId = args?['bebeId'];
    _loadBebeAndFeedings(bebeId);
  }

  Future<void> _loadBebeAndFeedings(int? bebeId) async {
    if (bebeId == null) return;

    setState(() => _isLoading = true);
    try {
      // Charger les informations du bébé
      final bebeResult = await Bebes.getBebe(bebeId);
      if (bebeResult != null) {
        _bebe = bebeResult['bebe'];
      }

      // Charger les alimentations selon votre classe
      final feedings = await Alimentations.getAlimentationsByBebe(bebeId);
      setState(() {
        _feedings = feedings;
        _applyFilter();
        _isLoading = false;
      });
    } catch (e) {
      print('Erreur lors du chargement: $e');
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors du chargement des alimentations'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _applyFilter() {
    List<Map<String, dynamic>> filtered = List.from(_feedings);

    // Appliquer le filtre principal
    switch (_selectedFilter) {
      case 1: // Aujourd'hui
        final today = DateTime.now().toIso8601String().split('T')[0];
        filtered = filtered.where((f) {
          final dateStr = f['Date'] as String?;
          if (dateStr == null) return false;
          final date = DateTime.tryParse(dateStr);
          if (date == null) return false;
          return date.toIso8601String().split('T')[0] == today;
        }).toList();
        break;
      case 2: // Par type
        if (_selectedTypeFilter != null) {
          filtered = filtered.where((f) => f['Type'] == _selectedTypeFilter).toList();
        }
        break;
      case 3: // Par réaction
        if (_selectedReactionFilter != null) {
          filtered = filtered.where((f) => f['Reaction'] == _selectedReactionFilter).toList();
        }
        break;
    }

    // Appliquer la recherche
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((f) {
        final type = f['Type']?.toString().toLowerCase() ?? '';
        final aliment = f['Nom_aliment']?.toString().toLowerCase() ?? '';
        final reaction = f['Reaction']?.toString().toLowerCase() ?? '';
        final notes = f['Notes']?.toString().toLowerCase() ?? '';
        return type.contains(query) ||
            aliment.contains(query) ||
            reaction.contains(query) ||
            notes.contains(query);
      }).toList();
    }

    // Trier par date et heure (plus récent en premier)
    filtered.sort((a, b) {
      try {
        final dateAStr = a['Date'] as String?;
        final dateBStr = b['Date'] as String?;
        final heureA = a['Heure'] as String? ?? '';
        final heureB = b['Heure'] as String? ?? '';

        if (dateAStr == null || dateBStr == null) return 0;

        final dateA = DateTime.parse(dateAStr);
        final dateB = DateTime.parse(dateBStr);

        if (dateA.isAtSameMomentAs(dateB)) {
          // Même date, comparer les heures
          return _compareTime(heureB, heureA);
        }
        return dateB.compareTo(dateA);
      } catch (e) {
        return 0;
      }
    });

    setState(() => _filteredFeedings = filtered);
  }

  int _compareTime(String time1, String time2) {
    try {
      final parts1 = time1.split(':');
      final parts2 = time2.split(':');
      if (parts1.length < 2 || parts2.length < 2) return 0;

      final hour1 = int.tryParse(parts1[0]) ?? 0;
      final minute1 = int.tryParse(parts1[1]) ?? 0;
      final hour2 = int.tryParse(parts2[0]) ?? 0;
      final minute2 = int.tryParse(parts2[1]) ?? 0;

      if (hour1 != hour2) return hour2.compareTo(hour1);
      return minute2.compareTo(minute1);
    } catch (e) {
      return 0;
    }
  }

  Future<void> _deleteFeeding(int id) async {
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
            child: Text('Supprimer', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await Alimentations.deleteAlimentation(id);
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Alimentation supprimée avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        _loadBebeAndFeedings(_bebe?['id']);
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur: ${result['error']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Color _getReactionColor(String? reaction) {
    switch (reaction) {
      case 'Bonne': return Colors.green;
      case 'Neutre': return Colors.blue;
      case 'Refusé': return Colors.orange;
      case 'Allergique': return Colors.red;
      default: return Colors.grey;
    }
  }

  IconData _getTypeIcon(String? type) {
    switch (type) {
      case 'Lait maternel': return Icons.water_drop;
      case 'Artificiel': return Icons.local_drink;
      case 'Solide': return Icons.restaurant;
      case 'Mixte': return Icons.blender;
      default: return Icons.restaurant_menu;
    }
  }

  Widget _buildStatsCard() {
    final total = _feedings.length;
    final today = DateTime.now().toIso8601String().split('T')[0];
    final todayCount = _feedings.where((f) {
      final dateStr = f['Date'] as String?;
      if (dateStr == null) return false;
      final date = DateTime.tryParse(dateStr);
      if (date == null) return false;
      return date.toIso8601String().split('T')[0] == today;
    }).length;

    final laitCount = _feedings.where((f) => f['Type']?.contains('Lait') == true).length;
    final solideCount = _feedings.where((f) => f['Type'] == 'Solide').length;

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_bebe != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Text(
                  'Alimentations de ${_bebe!['Nom']}',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatItem('Total', '$total', Icons.restaurant),
                _buildStatItem('Aujourd\'hui', '$todayCount', Icons.today),
                _buildStatItem('Lait', '$laitCount', Icons.water_drop, Colors.blue),
                _buildStatItem('Solide', '$solideCount', Icons.restaurant, Colors.orange),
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

  Widget _buildFeedingCard(Map<String, dynamic> feeding) {
    final dateStr = feeding['Date'] as String?;
    final heure = feeding['Heure'] as String?;
    final reaction = feeding['Reaction'] as String?;
    final type = feeding['Type'] as String?;

    DateTime? date;
    if (dateStr != null) {
      date = DateTime.tryParse(dateStr);
    }

    final isToday = date != null &&
        date.day == DateTime.now().day &&
        date.month == DateTime.now().month &&
        date.year == DateTime.now().year;

    return Card(
      margin: EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      child: InkWell(
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddFeedingScreen(
                bebeId: _bebe?['id'],
                initialData: feeding,
              ),
              fullscreenDialog: true,
            ),
          ).then((_) => _loadBebeAndFeedings(_bebe?['id']));
        },
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            children: [
              // Icône et badge
              Container(
                width: 50,
                child: Column(
                  children: [
                    Icon(
                      _getTypeIcon(type),
                      color: _getReactionColor(reaction),
                      size: 24,
                    ),
                    SizedBox(height: 4),
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _getReactionColor(reaction).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        reaction ?? '?',
                        style: TextStyle(
                          color: _getReactionColor(reaction),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    if (isToday)
                      Container(
                        margin: EdgeInsets.only(top: 4),
                        padding: EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                        decoration: BoxDecoration(
                          color: Colors.blue.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          'AUJ',
                          style: TextStyle(
                            color: Colors.blue,
                            fontSize: 8,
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
                            type ?? 'Alimentation',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Text(
                          heure ?? '',
                          style: TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                    SizedBox(height: 4),

                    // Date
                    if (date != null && !isToday)
                      Row(
                        children: [
                          Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                          SizedBox(width: 4),
                          Text(
                            DateFormat('dd/MM/yyyy').format(date),
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),

                    // Aliment
                    if (feeding['Nom_aliment'] != null && (feeding['Nom_aliment'] as String).isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.fastfood, size: 12, color: Colors.grey),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              feeding['Nom_aliment'].toString(),
                              style: TextStyle(fontSize: 12, color: Colors.grey),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),

                    // Quantité
                    if (feeding['Quantite'] != null && (feeding['Quantite'] as String).isNotEmpty)
                      Row(
                        children: [
                          Icon(Icons.scale, size: 12, color: Colors.grey),
                          SizedBox(width: 4),
                          Text(
                            '${feeding['Quantite']} ml',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),

                    // Notes
                    if (feeding['Notes'] != null && (feeding['Notes'] as String).isNotEmpty)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.note, size: 12, color: Colors.grey),
                          SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              feeding['Notes'].toString(),
                              style: TextStyle(fontSize: 11, color: Colors.grey, fontStyle: FontStyle.italic),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                  ],
                ),
              ),

              // Menu contextuel
              PopupMenuButton<String>(
                onSelected: (value) {
                  if (value == 'edit') {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => AddFeedingScreen(
                          bebeId: _bebe?['id'],
                          initialData: feeding,
                        ),
                        fullscreenDialog: true,
                      ),
                    ).then((_) => _loadBebeAndFeedings(_bebe?['id']));
                  } else if (value == 'delete') {
                    _deleteFeeding(feeding['id']);
                  }
                },
                itemBuilder: (context) => [
                  PopupMenuItem(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(Icons.edit, color: Colors.blue, size: 20),
                        SizedBox(width: 8),
                        Text('Modifier'),
                      ],
                    ),
                  ),
                  PopupMenuItem(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(Icons.delete, color: Colors.red, size: 20),
                        SizedBox(width: 8),
                        Text('Supprimer'),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Alimentations'),
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: () => _loadBebeAndFeedings(_bebe?['id']),
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filtres et recherche
          Card(
            margin: EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Rechercher par type, aliment, réaction...',
                      prefixIcon: Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    ),
                    onChanged: (value) => _applyFilter(),
                  ),
                  SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('Tous', 0),
                        _buildFilterChip('Aujourd\'hui', 1),
                        _buildFilterChip('Lait maternel', 2, typeFilter: 'Lait maternel'),
                        _buildFilterChip('Artificiel', 2, typeFilter: 'Artificiel'),
                        _buildFilterChip('Solide', 2, typeFilter: 'Solide'),
                        _buildFilterChip('Bonne', 3, reactionFilter: 'Bonne'),
                        _buildFilterChip('Refusé', 3, reactionFilter: 'Refusé'),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Statistiques
          if (!_isLoading && _feedings.isNotEmpty)
            _buildStatsCard(),

          // Liste ou état vide
          Expanded(
            child: _isLoading
                ? Center(child: CircularProgressIndicator())
                : _feedings.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.restaurant,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucune alimentation enregistrée',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Ajoutez votre première alimentation',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : _filteredFeedings.isEmpty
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
                  if (_searchController.text.isNotEmpty || _selectedFilter > 0)
                    Padding(
                      padding: const EdgeInsets.only(top: 8.0),
                      child: TextButton(
                        onPressed: () {
                          _searchController.clear();
                          _selectedFilter = 0;
                          _selectedTypeFilter = null;
                          _selectedReactionFilter = null;
                          _applyFilter();
                        },
                        child: Text('Réinitialiser les filtres'),
                      ),
                    ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: () => _loadBebeAndFeedings(_bebe?['id']),
              child: ListView.builder(
                itemCount: _filteredFeedings.length,
                itemBuilder: (context, index) {
                  return _buildFeedingCard(_filteredFeedings[index]);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => AddFeedingScreen(bebeId: _bebe?['id']),
              fullscreenDialog: true,
            ),
          ).then((_) => _loadBebeAndFeedings(_bebe?['id']));
        },
        child: Icon(Icons.add),
        tooltip: 'Ajouter une alimentation',
      ),
    );
  }

  Widget _buildFilterChip(String label, int filterType, {String? typeFilter, String? reactionFilter}) {
    final isSelected = _selectedFilter == filterType &&
        ((filterType == 2 && _selectedTypeFilter == typeFilter) ||
            (filterType == 3 && _selectedReactionFilter == reactionFilter) ||
            (filterType == 1 && label == 'Aujourd\'hui') ||
            (filterType == 0 && label == 'Tous'));

    return Padding(
      padding: const EdgeInsets.only(right: 4.0),
      child: FilterChip(
        label: Text(label),
        selected: isSelected,
        onSelected: (selected) {
          setState(() {
            if (selected) {
              _selectedFilter = filterType;
              _selectedTypeFilter = typeFilter;
              _selectedReactionFilter = reactionFilter;
            } else {
              _selectedFilter = 0;
              _selectedTypeFilter = null;
              _selectedReactionFilter = null;
            }
            _applyFilter();
          });
        },
        backgroundColor: Colors.grey[100],
        selectedColor: Colors.blue[100],
        labelStyle: TextStyle(
          color: isSelected ? Colors.blue : Colors.grey[700],
        ),
        checkmarkColor: Colors.blue,
      ),
    );
  }
}