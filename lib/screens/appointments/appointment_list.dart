import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/rendez_vous.dart';
import '../../database/bebes.dart'; // Ajout de l'import pour les bébés

class AppointmentListScreen extends StatefulWidget {
  @override
  State<AppointmentListScreen> createState() => _AppointmentListScreenState();
}

class _AppointmentListScreenState extends State<AppointmentListScreen> {
  List<Map<String, dynamic>> _rdvs = [];
  List<Map<String, dynamic>> _filteredRdvs = [];
  bool _isLoading = true;
  TextEditingController _searchController = TextEditingController();
  int _selectedFilter = 0; // 0: Tous, 1: À venir, 2: Passés
  List<Map<String, dynamic>> _bebes = [];
  Map<int, String> _bebeNoms = {}; // Cache des noms des bébés
  bool _loadingBebes = false;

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

      // Charger tous les rendez-vous
      final allRdvs = await RendezVous.getAllRendezVous();

      // Filtrer pour ne garder que les rendez-vous des bébés de l'utilisateur
      final bebeIds = _bebes.map((b) {
        return b['id'] is int ? b['id'] as int : int.tryParse(b['id'].toString()) ?? 0;
      }).toList();

      _rdvs = allRdvs.where((rdv) {
        final rdvBebeId = rdv['id_bebe'] is int ? rdv['id_bebe'] as int : int.tryParse(rdv['id_bebe'].toString());
        return rdvBebeId != null && bebeIds.contains(rdvBebeId);
      }).toList();

      _applyFilter();
    } catch (e) {
      print("Erreur chargement données: $e");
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

  // Fonction pour déterminer le statut d'un rendez-vous
  String _getStatus(Map<String, dynamic> rdv) {
    final dateStr = rdv['Date'] as String?;
    final heureStr = rdv['Heure'] as String?;

    if (dateStr == null) return 'Inconnu';

    try {
      final date = DateTime.parse(dateStr);
      final now = DateTime.now();

      // Si la date est passée
      if (date.isBefore(DateTime(now.year, now.month, now.day))) {
        return 'Passé';
      }

      // Si c'est aujourd'hui, vérifier l'heure
      if (date.year == now.year && date.month == now.month && date.day == now.day) {
        if (heureStr != null) {
          final heureParts = heureStr.split(':');
          if (heureParts.length >= 2) {
            final rdvHeure = int.tryParse(heureParts[0]) ?? 0;
            final rdvMinute = int.tryParse(heureParts[1]) ?? 0;
            final rdvTime = TimeOfDay(hour: rdvHeure, minute: rdvMinute);
            final nowTime = TimeOfDay.fromDateTime(now);

            if (rdvTime.hour < nowTime.hour ||
                (rdvTime.hour == nowTime.hour && rdvTime.minute < nowTime.minute)) {
              return 'Passé';
            }
          }
        }
      }

      return 'À venir';
    } catch (e) {
      return 'Inconnu';
    }
  }

  // Fonction pour obtenir la couleur du statut
  Color _getStatusColor(String status) {
    switch (status) {
      case 'À venir':
        return Colors.green;
      case 'Passé':
        return Colors.grey;
      default:
        return Colors.orange;
    }
  }

  // Fonction pour obtenir l'icône du statut
  IconData _getStatusIcon(String status) {
    switch (status) {
      case 'À venir':
        return Icons.event_available;
      case 'Passé':
        return Icons.event_note;
      default:
        return Icons.event;
    }
  }

  void _applyFilter() {
    List<Map<String, dynamic>> filtered = List.from(_rdvs);

    if (_selectedFilter == 1) { // À venir seulement
      filtered = _rdvs.where((rdv) => _getStatus(rdv) == 'À venir').toList();
    } else if (_selectedFilter == 2) { // Passés seulement
      filtered = _rdvs.where((rdv) => _getStatus(rdv) == 'Passé').toList();
    }

    // Trier: À venir en premier (par date), puis passés
    filtered.sort((a, b) {
      final statusA = _getStatus(a);
      final statusB = _getStatus(b);

      // Si un est à venir et l'autre passé, mettre à venir en premier
      if (statusA == 'À venir' && statusB == 'Passé') return -1;
      if (statusA == 'Passé' && statusB == 'À venir') return 1;

      // Même statut, trier par date
      final dateA = DateTime.parse(a['Date']);
      final dateB = DateTime.parse(b['Date']);

      if (statusA == 'À venir') {
        // Pour les à venir: tri croissant (le plus proche en premier)
        return dateA.compareTo(dateB);
      } else {
        // Pour les passés: tri décroissant (le plus récent en premier)
        return dateB.compareTo(dateA);
      }
    });

    if (_searchController.text.isNotEmpty) {
      final query = _searchController.text.toLowerCase();
      filtered = filtered.where((rdv) {
        final medecin = rdv['Nom_medecin']?.toString().toLowerCase() ?? '';
        final motif = rdv['Motif']?.toString().toLowerCase() ?? '';
        final lieu = rdv['Lieu']?.toString().toLowerCase() ?? '';
        final specialite = rdv['Specialite']?.toString().toLowerCase() ?? '';
        final bebeId = rdv['id_bebe'] is int ? rdv['id_bebe'] as int : int.tryParse(rdv['id_bebe'].toString()) ?? 0;
        final bebeNom = _getBebeNom(bebeId).toLowerCase();

        return medecin.contains(query) ||
            motif.contains(query) ||
            lieu.contains(query) ||
            specialite.contains(query) ||
            bebeNom.contains(query);
      }).toList();
    }

    setState(() => _filteredRdvs = filtered);
  }

  Future<void> _deleteRendezVous(int id, int bebeId) async {
    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer'),
        content: const Text('Supprimer ce rendez-vous ?'),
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
      final result = await RendezVous.deleteRendezVous(id);
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rendez-vous supprimé')),
        );
        _loadData();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur: ${result['error']}')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rendez-vous'),
      ),
      body: Column(
        children: [
          // Filtres
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    decoration: const InputDecoration(
                      hintText: 'Rechercher...',
                      prefixIcon: Icon(Icons.search),
                    ),
                    onChanged: (value) => _applyFilter(),
                  ),
                  const SizedBox(height: 12),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _buildFilterChip('Tous', 0),
                        const SizedBox(width: 8),
                        _buildFilterChip('À venir', 1),
                        const SizedBox(width: 8),
                        _buildFilterChip('Passés', 2),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Indicateur de statut
          if (_filteredRdvs.isNotEmpty)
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
                        const Icon(Icons.info, size: 16, color: Colors.blue),
                        const SizedBox(width: 4),
                        Text(
                          '${_filteredRdvs.length} rendez-vous',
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
                  Row(
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.green,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'À venir',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                      const SizedBox(width: 12),
                      Row(
                        children: [
                          Container(
                            width: 12,
                            height: 12,
                            decoration: const BoxDecoration(
                              color: Colors.grey,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 4),
                          const Text(
                            'Passé',
                            style: TextStyle(fontSize: 12, color: Colors.grey),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

          // Liste
          Expanded(
            child: _isLoading || _loadingBebes
                ? const Center(child: CircularProgressIndicator())
                : _filteredRdvs.isEmpty
                ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.event, size: 60, color: Colors.grey),
                  const SizedBox(height: 16),
                  Text(
                    _selectedFilter == 0
                        ? 'Aucun rendez-vous'
                        : _selectedFilter == 1
                        ? 'Aucun rendez-vous à venir'
                        : 'Aucun rendez-vous passé',
                    style: const TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                  if (_selectedFilter != 0 && _rdvs.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: TextButton(
                        onPressed: () {
                          setState(() {
                            _selectedFilter = 0;
                            _applyFilter();
                          });
                        },
                        child: const Text('Voir tous les rendez-vous'),
                      ),
                    ),
                ],
              ),
            )
                : ListView.builder(
              itemCount: _filteredRdvs.length,
              itemBuilder: (context, index) {
                final rdv = _filteredRdvs[index];
                return _buildRdvCard(rdv);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(
            context,
            '/addappointment',
          ).then((_) => _loadData());
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildFilterChip(String label, int value) {
    return ChoiceChip(
      label: Text(label),
      selected: _selectedFilter == value,
      onSelected: (selected) {
        setState(() {
          _selectedFilter = selected ? value : 0;
          _applyFilter();
        });
      },
      selectedColor: Colors.blue,
      labelStyle: TextStyle(
        color: _selectedFilter == value ? Colors.white : Colors.black,
      ),
    );
  }

  Widget _buildRdvCard(Map<String, dynamic> rdv) {
    final date = DateTime.parse(rdv['Date']);
    final status = _getStatus(rdv);
    final statusColor = _getStatusColor(status);
    final statusIcon = _getStatusIcon(status);
    final bebeId = rdv['id_bebe'] is int ? rdv['id_bebe'] as int : int.tryParse(rdv['id_bebe'].toString()) ?? 0;
    final bebeNom = _getBebeNom(bebeId);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      shape: RoundedRectangleBorder(
        side: BorderSide(
          color: status == 'À venir' ? Colors.green.shade100 : Colors.grey.shade200,
          width: 1,
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          // En-tête avec statut et bébé
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: status == 'À venir'
                  ? Colors.green.shade50
                  : Colors.grey.shade100,
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(12),
                topRight: Radius.circular(12),
              ),
            ),
            child: Row(
              children: [
                Icon(statusIcon, size: 16, color: statusColor),
                const SizedBox(width: 8),
                Text(
                  status,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: statusColor,
                    fontSize: 14,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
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
              ],
            ),
          ),

          // Contenu du rendez-vous
          ListTile(
            contentPadding: const EdgeInsets.all(16),
            leading: CircleAvatar(
              backgroundColor: status == 'À venir'
                  ? Colors.green.shade100
                  : Colors.grey.shade200,
              child: Icon(
                statusIcon,
                color: statusColor,
              ),
            ),
            title: Text(
              rdv['Nom_medecin'] ?? 'Rendez-vous médical',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(
                      DateFormat('dd/MM/yyyy').format(date),
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Row(
                  children: [
                    const Icon(Icons.access_time, size: 16, color: Colors.grey),
                    const SizedBox(width: 8),
                    Text(
                      '${rdv['Heure']}',
                      style: const TextStyle(fontSize: 14),
                    ),
                  ],
                ),
                if (rdv['Specialite'] != null && rdv['Specialite'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      children: [
                        const Icon(Icons.medical_services, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Text(
                          '${rdv['Specialite']}',
                          style: const TextStyle(fontSize: 14),
                        ),
                      ],
                    ),
                  ),
                if (rdv['Lieu'] != null && rdv['Lieu'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 4.0),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.location_on, size: 16, color: Colors.grey),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            '${rdv['Lieu']}',
                            style: const TextStyle(fontSize: 14),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (rdv['Motif'] != null && rdv['Motif'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Motif:',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${rdv['Motif']}',
                          style: const TextStyle(fontSize: 14),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                if (rdv['Notes'] != null && rdv['Notes'].toString().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Notes:',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey[600],
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${rdv['Notes']}',
                          style: const TextStyle(fontSize: 13, color: Colors.grey),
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
                  Navigator.pushNamed(
                    context,
                    '/editappointment',
                    arguments: {'rendezVous': rdv},
                  ).then((_) => _loadData());
                } else if (value == 'delete') {
                  _deleteRendezVous(rdv['id'], bebeId);
                }
              },
              itemBuilder: (context) => [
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
              ],
            ),
          ),
        ],
      ),
    );
  }
}