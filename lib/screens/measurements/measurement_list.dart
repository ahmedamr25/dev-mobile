import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/mesures.dart';
import '../../database/bebes.dart'; // Ajout de l'import pour les bébés

class MeasurementListScreen extends StatefulWidget {
  @override
  State<MeasurementListScreen> createState() => _MeasurementListScreenState();
}

class _MeasurementListScreenState extends State<MeasurementListScreen> {
  List<Map<String, dynamic>> _mesures = [];
  List<Map<String, dynamic>> _filteredMesures = [];
  bool _isLoading = true;
  bool _loadingBebes = false;
  String _errorMessage = '';
  TextEditingController _searchController = TextEditingController();
  List<Map<String, dynamic>> _bebes = [];
  Map<int, String> _bebeNoms = {}; // Cache des noms des bébés

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<int> _getCurrentUserId() async {
    // À REMPLACER par votre logique d'authentification
    return 1;
  }

  Future<void> _loadData() async {
    setState(() {
      _isLoading = true;
      _loadingBebes = true;
      _errorMessage = '';
    });

    try {
      // Charger les bébés
      final idUser = await _getCurrentUserId();
      _bebes = await Bebes.getBebesByUser(idUser);

      // Créer un cache des noms des bébés
      for (var bebe in _bebes) {
        final int id = bebe['id'] is int ? bebe['id'] as int : int.tryParse(bebe['id'].toString()) ?? 0;
        _bebeNoms[id] = bebe['Nom'] as String? ?? 'Bébé sans nom';
      }

      // Charger toutes les mesures
      final allMesures = await Mesures.getAllMesures();

      // Filtrer pour ne garder que les mesures des bébés de l'utilisateur
      final bebeIds = _bebes.map((b) {
        return b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
      }).toList();

      _mesures = allMesures.where((mesure) {
        final mesureBebeId = mesure['id_bebe'] is int ? mesure['id_bebe'] as int : int.tryParse(mesure['id_bebe'].toString());
        return mesureBebeId != null && bebeIds.contains(mesureBebeId);
      }).toList();

      // Trier par date décroissante (plus récent en premier)
      _mesures.sort((a, b) {
        final dateA = DateTime.parse(a['Date']);
        final dateB = DateTime.parse(b['Date']);
        return dateB.compareTo(dateA);
      });

      _filterMesures('');
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur: $e';
      });
      print('Erreur lors du chargement: $e');
    } finally {
      setState(() {
        _isLoading = false;
        _loadingBebes = false;
      });
    }
  }

  // Fonction pour obtenir le nom du bébé
  String _getBebeNom(int bebeId) {
    return _bebeNoms[bebeId] ?? 'Bébé inconnu';
  }

  void _filterMesures(String query) {
    if (query.isEmpty) {
      setState(() {
        _filteredMesures = _mesures;
      });
      return;
    }

    final filtered = _mesures.where((mesure) {
      final date = mesure['Date']?.toString().toLowerCase() ?? '';
      final notes = mesure['Notes']?.toString().toLowerCase() ?? '';
      final mesurePar = mesure['Mesure_par']?.toString().toLowerCase() ?? '';
      final bebeId = mesure['id_bebe'] is int ? mesure['id_bebe'] as int : int.tryParse(mesure['id_bebe'].toString()) ?? 0;
      final bebeNom = _getBebeNom(bebeId).toLowerCase();

      return date.contains(query.toLowerCase()) ||
          notes.contains(query.toLowerCase()) ||
          mesurePar.contains(query.toLowerCase()) ||
          bebeNom.contains(query.toLowerCase());
    }).toList();

    setState(() {
      _filteredMesures = filtered;
    });
  }

  Future<void> _deleteMesure(int id, int bebeId) async {
    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text('Êtes-vous sûr de vouloir supprimer cette mesure ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await Mesures.deleteMesure(id);
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Mesure supprimée avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        _loadData();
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

  void _navigateToAdd() {
    Navigator.pushNamed(
      context,
      '/addmeasurement',
    ).then((_) => _loadData());
  }

  void _navigateToEdit(Map<String, dynamic> mesure) {
    Navigator.pushNamed(
      context,
      '/editmeasurement',
      arguments: {'mesure': mesure},
    ).then((_) => _loadData());
  }

  void _navigateToChart() {
    if (_bebes.isNotEmpty) {
      showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Choisir un bébé'),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: _bebes.length,
              itemBuilder: (context, index) {
                final bebe = _bebes[index];
                final int id = bebe['id'] is int ? bebe['id'] as int : int.tryParse(bebe['id'].toString()) ?? 0;
                return ListTile(
                  leading: const Icon(Icons.child_care),
                  title: Text(bebe['Nom'] ?? 'Bébé sans nom'),
                  onTap: () {
                    Navigator.pop(context);
                    Navigator.pushNamed(
                      context,
                      '/measurementchart',
                      arguments: {'bebeId': id},
                    );
                  },
                );
              },
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Annuler'),
            ),
          ],
        ),
      );
    }
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'N/A';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (e) {
      return dateString;
    }
  }

  Widget _buildStatCard() {
    if (_mesures.isEmpty) return Container();

    final total = _mesures.length;
    final latestMesure = _mesures.isNotEmpty ? _mesures.first : null;
    final poidsMoyen = _mesures.isNotEmpty
        ? _mesures.map((m) => m['Poids'] ?? 0.0).reduce((a, b) => a + b) / _mesures.length
        : 0.0;
    final tailleMoyenne = _mesures.isNotEmpty
        ? _mesures.map((m) => m['Taille'] ?? 0.0).reduce((a, b) => a + b) / _mesures.length
        : 0.0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Statistiques des mesures',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatItem(
                  icon: Icons.line_weight,
                  value: '$total',
                  label: 'Mesures',
                ),
                _buildStatItem(
                  icon: Icons.scale,
                  value: '${poidsMoyen.toStringAsFixed(2)}',
                  label: 'Poids moyen',
                ),
                _buildStatItem(
                  icon: Icons.straighten,
                  value: '${tailleMoyenne.toStringAsFixed(1)}',
                  label: 'Taille moyenne',
                ),
                _buildStatItem(
                  icon: Icons.child_care,
                  value: '${_bebes.length}',
                  label: 'Bébés',
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (latestMesure != null)
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.info, size: 16, color: Colors.blue),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Dernière mesure: ${_formatDate(latestMesure['Date']?.toString())}',
                        style: const TextStyle(
                          fontSize: 12,
                          color: Colors.blue,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mesures'),
        actions: [
          IconButton(
            icon: const Icon(Icons.bar_chart),
            onPressed: _navigateToChart,
            tooltip: 'Graphiques',
          ),
        ],
      ),
      body: _isLoading || _loadingBebes
          ? const Center(child: CircularProgressIndicator())
          : Column(
        children: [
          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher par date, bébé, notes...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
              onChanged: _filterMesures,
            ),
          ),

          // Statistiques
          if (_mesures.isNotEmpty) _buildStatCard(),

          // Indicateur de résultats
          if (_filteredMesures.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16.0),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.blue[50],
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.info, size: 12, color: Colors.blue),
                        const SizedBox(width: 4),
                        Text(
                          '${_filteredMesures.length} mesure(s)',
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.blue,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const Spacer(),
                  if (_searchController.text.isNotEmpty)
                    TextButton(
                      onPressed: () {
                        _searchController.clear();
                        _filterMesures('');
                      },
                      child: const Text(
                        'Effacer la recherche',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                ],
              ),
            ),

          // Liste
          Expanded(
            child: _filteredMesures.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.line_weight, size: 60, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    _mesures.isEmpty
                        ? 'Aucune mesure enregistrée'
                        : 'Aucun résultat pour votre recherche',
                    style: const TextStyle(fontSize: 18, color: Colors.grey),
                  ),
                  if (_searchController.text.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: TextButton(
                        onPressed: () {
                          _searchController.clear();
                          _filterMesures('');
                        },
                        child: const Text('Effacer la recherche'),
                      ),
                    ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView.builder(
                itemCount: _filteredMesures.length,
                itemBuilder: (context, index) {
                  final mesure = _filteredMesures[index];
                  return _buildMesureCard(mesure);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAdd,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildStatItem({required IconData icon, required String value, required String label}) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue, size: 20),
        const SizedBox(height: 2),
        Text(
          value,
          style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold),
        ),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }

  Widget _buildMesureCard(Map<String, dynamic> mesure) {
    final bebeId = mesure['id_bebe'] is int ? mesure['id_bebe'] as int : int.tryParse(mesure['id_bebe'].toString()) ?? 0;
    final bebeNom = _getBebeNom(bebeId);
    final hasPoids = mesure['Poids'] != null && (mesure['Poids'] as num) > 0;
    final hasTaille = mesure['Taille'] != null && (mesure['Taille'] as num) > 0;
    final hasPerimetre = mesure['Perimetre_cranien'] != null && (mesure['Perimetre_cranien'] as num) > 0;

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        side: BorderSide(color: Colors.grey.shade200, width: 1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // En-tête avec bébé et date
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.blue.shade50,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.blue.shade100),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.child_care, size: 12, color: Colors.blue),
                      const SizedBox(width: 4),
                      Text(
                        bebeNom,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: Colors.blue.shade800,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Text(
                  _formatDate(mesure['Date']?.toString()),
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.blue,
                  ),
                ),
              ],
            ),
          ),

          // Contenu de la mesure
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade100,
              child: const Icon(Icons.scale, color: Colors.blue),
            ),
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (mesure['Mesure_par'] != null && (mesure['Mesure_par'] as String).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 4.0),
                    child: Text(
                      'Mesuré par: ${mesure['Mesure_par']}',
                      style: const TextStyle(fontSize: 12, color: Colors.grey),
                    ),
                  ),
              ],
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                if (hasPoids)
                  Row(
                    children: [
                      const Icon(Icons.monitor_weight, size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        'Poids: ${mesure['Poids']?.toStringAsFixed(2) ?? 'N/A'} kg',
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                if (hasTaille)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      children: [
                        const Icon(Icons.straighten, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          'Taille: ${mesure['Taille']?.toStringAsFixed(1) ?? 'N/A'} cm',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                if (hasPerimetre)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      children: [
                        const Icon(Icons.accessibility_new, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          'Périmètre: ${mesure['Perimetre_cranien']?.toStringAsFixed(1) ?? 'N/A'} cm',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                if (mesure['Notes'] != null && (mesure['Notes'] as String).isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Notes:',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          mesure['Notes'],
                          style: const TextStyle(fontSize: 12, color: Colors.grey),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
              ],
            ),
            trailing: PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'edit') {
                  _navigateToEdit(mesure);
                } else if (value == 'delete') {
                  _deleteMesure(mesure['id'], bebeId);
                }
              },
              itemBuilder: (context) => [
                const PopupMenuItem(
                  value: 'edit',
                  child: Row(
                    children: [
                      Icon(Icons.edit, size: 20, color: Colors.blue),
                      SizedBox(width: 8),
                      Text('Modifier'),
                    ],
                  ),
                ),
                const PopupMenuItem(
                  value: 'delete',
                  child: Row(
                    children: [
                      Icon(Icons.delete, size: 20, color: Colors.red),
                      SizedBox(width: 8),
                      Text('Supprimer'),
                    ],
                  ),
                ),
              ],
            ),
            onTap: () => _navigateToEdit(mesure),
          ),
        ],
      ),
    );
  }
}