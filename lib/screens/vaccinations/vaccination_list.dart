import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'add_vaccination.dart';
import '../../database/vaccinations.dart';
import '../../database/bebes.dart';

class VaccinationListScreen extends StatefulWidget {
  @override
  State<VaccinationListScreen> createState() => _VaccinationListScreenState();
}

class _VaccinationListScreenState extends State<VaccinationListScreen> {
  List<Map<String, dynamic>> _vaccinations = [];
  List<Map<String, dynamic>> _filteredVaccinations = [];
  bool _isLoading = true;
  bool _loadingBebes = false;
  TextEditingController _searchController = TextEditingController();
  int _selectedFilter = 0; // 0: Tous, 1: Prévu, 2: Fait, 3: Manqué, 4: Annulé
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

      // Charger toutes les vaccinations
      final allVaccinations = await Vaccinations.getAllVaccinations();

      // Filtrer pour ne garder que les vaccinations des bébés de l'utilisateur
      final bebeIds = _bebes.map((b) {
        return b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
      }).toList();

      _vaccinations = allVaccinations.where((vacc) {
        final vaccBebeId = vacc['id_bebe'] is int ? vacc['id_bebe'] as int : int.tryParse(vacc['id_bebe'].toString());
        return vaccBebeId != null && bebeIds.contains(vaccBebeId);
      }).toList();

      _applyFilter();
    } catch (e) {
      print('Erreur lors du chargement: $e');
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors du chargement des vaccinations'),
          backgroundColor: Colors.red,
        ),
      );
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

  void _applyFilter() {
    List<Map<String, dynamic>> filtered;

    switch (_selectedFilter) {
      case 1: // Prévu
        filtered = _vaccinations.where((v) => v['Statut'] == 'Prévu').toList();
        break;
      case 2: // Fait
        filtered = _vaccinations.where((v) => v['Statut'] == 'Fait').toList();
        break;
      case 3: // Manqué
        filtered = _vaccinations.where((v) => v['Statut'] == 'Manqué').toList();
        break;
      case 4: // Annulé
        filtered = _vaccinations.where((v) => v['Statut'] == 'Annulé').toList();
        break;
      default: // Tous
        filtered = List.from(_vaccinations);
    }

    // Appliquer la recherche
    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((v) {
        final nom = v['Nom_vaccin']?.toString().toLowerCase() ?? '';
        final medecin = v['Medecin']?.toString().toLowerCase() ?? '';
        final lieu = v['Lieu']?.toString().toLowerCase() ?? '';
        final type = v['Type']?.toString().toLowerCase() ?? '';
        final bebeId = v['id_bebe'] is int ? v['id_bebe'] as int : int.tryParse(v['id_bebe'].toString()) ?? 0;
        final bebeNom = _getBebeNom(bebeId).toLowerCase();

        return nom.contains(query) ||
            medecin.contains(query) ||
            lieu.contains(query) ||
            type.contains(query) ||
            bebeNom.contains(query);
      }).toList();
    }

    // Trier par date prévue (plus proche en premier pour les "Prévu")
    filtered.sort((a, b) {
      if (a['Statut'] == 'Prévu' && b['Statut'] == 'Prévu') {
        return DateTime.parse(a['Date_prevue']).compareTo(DateTime.parse(b['Date_prevue']));
      } else if (a['Statut'] == 'Prévu') {
        return -1;
      } else if (b['Statut'] == 'Prévu') {
        return 1;
      }
      return DateTime.parse(b['Date_prevue']).compareTo(DateTime.parse(a['Date_prevue']));
    });

    setState(() {
      _filteredVaccinations = filtered;
    });
  }

  Color _getStatusColor(String? status) {
    switch (status) {
      case 'Fait': return Colors.green;
      case 'Prévu': return Colors.orange;
      case 'Manqué': return Colors.red;
      case 'Annulé': return Colors.grey;
      default: return Colors.grey;
    }
  }

  IconData _getStatusIcon(String? status) {
    switch (status) {
      case 'Fait': return Icons.check_circle;
      case 'Prévu': return Icons.calendar_today;
      case 'Manqué': return Icons.error_outline;
      case 'Annulé': return Icons.cancel;
      default: return Icons.help_outline;
    }
  }

  Future<void> _deleteVaccination(int id, int bebeId) async {
    final confirm = await showDialog(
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
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
            ),
          ),
        ],
      ),
    );

    if (confirm == true) {
      final result = await Vaccinations.deleteVaccination(id);
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Vaccination supprimée avec succès'),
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

  void _updateStatus(int id, String newStatus) async {
    try {
      final result = await Vaccinations.updateVaccinationStatus(
        id,
        newStatus,
        dateAdministree: newStatus == 'Fait' ? DateTime.now() : null,
      );

      if (result['rows_affected'] != null && result['rows_affected'] > 0) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Statut mis à jour avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        _loadData();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur lors de la mise à jour: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Widget _buildStatCard() {
    final total = _vaccinations.length;
    final fait = _vaccinations.where((v) => v['Statut'] == 'Fait').length;
    final prevu = _vaccinations.where((v) => v['Statut'] == 'Prévu').length;
    final manque = _vaccinations.where((v) => v['Statut'] == 'Manqué').length;
    final annule = _vaccinations.where((v) => v['Statut'] == 'Annulé').length;
    final pourcentage = total > 0 ? ((fait / total) * 100).toStringAsFixed(0) : '0';

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(12.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(bottom: 8.0),
              child: Text(
                'Vaccinations',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _buildStatItem('Total', '$total', Icons.vaccines),
                _buildStatItem('Faits', '$fait', Icons.check_circle, Colors.green),
                _buildStatItem('Prévus', '$prevu', Icons.calendar_today, Colors.orange),
                _buildStatItem('Manqués', '$manque', Icons.error_outline, Colors.red),
                _buildStatItem('Annulés', '$annule', Icons.cancel, Colors.grey),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: total > 0 ? fait / total : 0,
              backgroundColor: Colors.grey[200],
              color: Colors.green,
              minHeight: 8,
            ),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Progression',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
                Text(
                  '$pourcentage%',
                  style: const TextStyle(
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

  Widget _buildVaccinationCard(Map<String, dynamic> vaccin) {
    final datePrevueStr = vaccin['Date_prevue'];
    final dateAdministreeStr = vaccin['Date_administree'];
    final status = vaccin['Statut'];
    final datePrevue = datePrevueStr != null ? DateTime.parse(datePrevueStr) : null;
    final dateAdministree = dateAdministreeStr != null ? DateTime.parse(dateAdministreeStr) : null;
    final isRetard = status == 'Prévu' && datePrevue != null && datePrevue.isBefore(DateTime.now());
    final bebeId = vaccin['id_bebe'] is int ? vaccin['id_bebe'] as int : int.tryParse(vaccin['id_bebe'].toString()) ?? 0;
    final bebeNom = _getBebeNom(bebeId);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: _getStatusColor(status).withOpacity(0.1),
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // En-tête avec bébé et statut
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: _getStatusColor(status).withOpacity(0.05),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.blue.shade50,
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
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: _getStatusColor(status).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(_getStatusIcon(status), size: 12, color: _getStatusColor(status)),
                      const SizedBox(width: 4),
                      Text(
                        status ?? '?',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                          color: _getStatusColor(status),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isRetard)
                  Container(
                    margin: const EdgeInsets.only(left: 8),
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.red.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Text(
                      'RETARD',
                      style: TextStyle(
                        color: Colors.red,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
              ],
            ),
          ),

          // Contenu de la vaccination
          InkWell(
            onTap: () {
              Navigator.pushNamed(
                context,
                '/editvaccination',
                arguments: {'vaccination': vaccin},
              ).then((_) => _loadData());
            },
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Row(
                children: [
                  // Icône de statut
                  Container(
                    width: 40,
                    child: Icon(
                      _getStatusIcon(status),
                      color: _getStatusColor(status),
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 12),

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
                                vaccin['Nom_vaccin'] ?? 'Vaccin inconnu',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (vaccin['Type'] != null)
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.blue.withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  vaccin['Type'],
                                  style: const TextStyle(
                                    fontSize: 10,
                                    color: Colors.blue,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 4),

                        if (datePrevue != null)
                          Row(
                            children: [
                              const Icon(Icons.calendar_today, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                'Prévu: ${DateFormat('dd/MM/yyyy').format(datePrevue)}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),

                        if (dateAdministree != null)
                          Row(
                            children: [
                              const Icon(Icons.check_circle, size: 12, color: Colors.green),
                              const SizedBox(width: 4),
                              Text(
                                'Administré: ${DateFormat('dd/MM/yyyy').format(dateAdministree)}',
                                style: const TextStyle(fontSize: 12, color: Colors.green),
                              ),
                            ],
                          ),

                        if (vaccin['Medecin'] != null && vaccin['Medecin'].toString().isNotEmpty)
                          Row(
                            children: [
                              const Icon(Icons.person, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                'Dr. ${vaccin['Medecin']}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),

                        if (vaccin['Lieu'] != null && vaccin['Lieu'].toString().isNotEmpty)
                          Row(
                            children: [
                              const Icon(Icons.location_on, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  vaccin['Lieu'],
                                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),

                        if (vaccin['Numero_lot'] != null && vaccin['Numero_lot'].toString().isNotEmpty)
                          Row(
                            children: [
                              const Icon(Icons.tag, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Text(
                                'Lot: ${vaccin['Numero_lot']}',
                                style: const TextStyle(fontSize: 12, color: Colors.grey),
                              ),
                            ],
                          ),

                        if (vaccin['Notes'] != null && vaccin['Notes'].toString().isNotEmpty)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Icon(Icons.note, size: 12, color: Colors.grey),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  vaccin['Notes'],
                                  style: const TextStyle(
                                    fontSize: 11,
                                    color: Colors.grey,
                                    fontStyle: FontStyle.italic,
                                  ),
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
                        Navigator.pushNamed(
                          context,
                          '/editvaccination',
                          arguments: {'vaccination': vaccin},
                        ).then((_) => _loadData());
                      } else if (value == 'delete') {
                        _deleteVaccination(vaccin['id'], bebeId);
                      } else if (value == 'fait') {
                        _updateStatus(vaccin['id'], 'Fait');
                      } else if (value == 'manque') {
                        _updateStatus(vaccin['id'], 'Manqué');
                      } else if (value == 'annule') {
                        _updateStatus(vaccin['id'], 'Annulé');
                      }
                    },
                    itemBuilder: (context) {
                      final status = vaccin['Statut'];
                      final items = <PopupMenuEntry<String>>[
                        if (status == 'Prévu')
                          PopupMenuItem(
                            value: 'fait',
                            child: Row(
                              children: [
                                const Icon(Icons.check, color: Colors.green, size: 20),
                                const SizedBox(width: 8),
                                const Text('Marquer comme fait'),
                              ],
                            ),
                          ),
                        if (status == 'Prévu')
                          PopupMenuItem(
                            value: 'manque',
                            child: Row(
                              children: [
                                const Icon(Icons.error, color: Colors.red, size: 20),
                                const SizedBox(width: 8),
                                const Text('Marquer comme manqué'),
                              ],
                            ),
                          ),
                        if (status != 'Annulé')
                          PopupMenuItem(
                            value: 'annule',
                            child: Row(
                              children: [
                                const Icon(Icons.cancel, color: Colors.grey, size: 20),
                                const SizedBox(width: 8),
                                const Text('Annuler'),
                              ],
                            ),
                          ),
                        const PopupMenuDivider(),
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              const Icon(Icons.edit, color: Colors.blue, size: 20),
                              const SizedBox(width: 8),
                              const Text('Modifier'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              const Icon(Icons.delete, color: Colors.red, size: 20),
                              const SizedBox(width: 8),
                              const Text('Supprimer'),
                            ],
                          ),
                        ),
                      ];
                      return items;
                    },
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Vaccinations'),
      ),
      body: Column(
        children: [
          // Filtres
          Card(
            margin: const EdgeInsets.all(12),
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: InputDecoration(
                      hintText: 'Rechercher un vaccin, médecin, lieu, bébé...',
                      prefixIcon: const Icon(Icons.search),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                    ),
                    onChanged: (value) => _applyFilter(),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('Tous', 0),
                        _buildFilterChip('Prévu', 1),
                        _buildFilterChip('Fait', 2),
                        _buildFilterChip('Manqué', 3),
                        _buildFilterChip('Annulé', 4),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Statistiques
          if (!_isLoading && _vaccinations.isNotEmpty)
            _buildStatCard(),

          // Indicateur de résultats
          if (_filteredVaccinations.isNotEmpty)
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
                          '${_filteredVaccinations.length} vaccination(s)',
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
                  if (_bebes.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        children: [
                          const Icon(Icons.child_care, size: 12, color: Colors.green),
                          const SizedBox(width: 4),
                          Text(
                            '${_bebes.length} bébé(s)',
                            style: const TextStyle(
                              fontSize: 12,
                              color: Colors.green,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),

          // Liste ou état vide
          Expanded(
            child: _isLoading || _loadingBebes
                ? const Center(child: CircularProgressIndicator())
                : _vaccinations.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.vaccines,
                    size: 80,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Aucune vaccination enregistrée',
                    style: TextStyle(
                      fontSize: 18,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Ajoutez votre première vaccination',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
                : _filteredVaccinations.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.search_off,
                    size: 60,
                    color: Colors.grey[300],
                  ),
                  const SizedBox(height: 16),
                  const Text(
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
                          _applyFilter();
                        },
                        child: const Text('Réinitialiser les filtres'),
                      ),
                    ),
                ],
              ),
            )
                : RefreshIndicator(
              onRefresh: _loadData,
              child: ListView.builder(
                itemCount: _filteredVaccinations.length,
                itemBuilder: (context, index) {
                  return _buildVaccinationCard(_filteredVaccinations[index]);
                },
              ),
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(
            context,
            '/addvaccination',
          ).then((_) => _loadData());
        },
        child: const Icon(Icons.add),
        tooltip: 'Ajouter une vaccination',
      ),
    );
  }

  Widget _buildFilterChip(String label, int index) {
    return Padding(
      padding: const EdgeInsets.only(right: 4.0),
      child: FilterChip(
        label: Text(label),
        selected: _selectedFilter == index,
        onSelected: (selected) {
          setState(() {
            _selectedFilter = selected ? index : 0;
            _applyFilter();
          });
        },
        backgroundColor: Colors.grey[100],
        selectedColor: Colors.blue[100],
        labelStyle: TextStyle(
          color: _selectedFilter == index ? Colors.blue : Colors.grey[700],
        ),
        checkmarkColor: Colors.blue,
      ),
    );
  }
}