import 'package:flutter/foundation.dart' hide debugPrint;
import 'package:flutter/material.dart' hide debugPrint;
import '../../database/bebes.dart';
import '../../database/users.dart';
import '../../services/session_manager.dart';

class Dashboard extends StatefulWidget {
  const Dashboard({Key? key}) : super(key: key);

  @override
  State<Dashboard> createState() => _DashboardState();
}

class _DashboardState extends State<Dashboard> {
  final SessionManager _sessionManager = SessionManager();
  Map<String, dynamic>? _currentUser;
  List<Map<String, dynamic>> _bebes = [];
  Map<String, dynamic>? _userStats;
  bool _isLoading = true;
  String _errorMessage = '';
  String _userName = 'Utilisateur';
  String _userEmail = 'Chargement...';

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final userSession = await _sessionManager.getUserSession();

      if (userSession == null) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          Navigator.pushReplacementNamed(context, "/login");
        });
        return;
      }

      setState(() {
        _currentUser = userSession;
        _userName = userSession['Nom_complet'] ?? 'Utilisateur';
        _userEmail = userSession['Email'] ?? 'Chargement...';
      });

      final bebesList = await Bebes.getBebesByUser(userSession['id']);

      try {
        final stats = await Users.getUserStats(userSession['id']);
        setState(() {
          _userStats = stats;
        });
      } catch (e) {
        debugPrint('Erreur stats: $e');
        _userStats = {
          'nb_bebes': bebesList.length,
          'nb_vaccins_a_venir': 0,
          'nb_rdv_a_venir': 0,
        };
      }

      setState(() {
        _bebes = bebesList;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Erreur dans _loadUserData: $e');
      setState(() {
        _errorMessage = 'Erreur lors du chargement: ${e.toString()}';
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshData() async {
    await _loadUserData();
  }

  Future<void> _logout() async {
    await _sessionManager.clearSession();
    Navigator.pushReplacementNamed(context, "/");
  }

  String _calculateAge(DateTime? birthDate) {
    if (birthDate == null) return 'Date inconnue';
    final now = DateTime.now();
    final difference = now.difference(birthDate);

    if (difference.inDays < 30) {
      return '${difference.inDays} jours';
    } else if (difference.inDays < 365) {
      final months = (difference.inDays / 30).floor();
      return '$months mois';
    } else {
      final years = (difference.inDays / 365).floor();
      final remainingMonths = ((difference.inDays % 365) / 30).floor();
      return '$years an${years > 1 ? 's' : ''}${remainingMonths > 0 ? ' $remainingMonths mois' : ''}';
    }
  }

  String? _getBebePhoto(Map<String, dynamic> bebe) {
    final photo = bebe['Photo'];
    if (photo is String && photo.isNotEmpty) {
      return photo;
    }
    return null;
  }

  Future<void> _showDeleteDialog(Map<String, dynamic> bebe) async {
    return showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Text('Supprimer ${bebe['Nom'] ?? 'le bébé'}'),
          content: const Text('Êtes-vous sûr de vouloir supprimer ce bébé ? Cette action est irréversible.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Annuler'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
              onPressed: () async {
                Navigator.of(context).pop();
                await _deleteBebe(bebe['id']);
              },
              child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
            ),
          ],
        );
      },
    );
  }

  Future<void> _deleteBebe(int id) async {
    try {
      final result = await Bebes.deleteBebe(id);

      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Bébé supprimé avec succès'),
            backgroundColor: Colors.green,
          ),
        );
        await _refreshData();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur lors de la suppression: ${result['error']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Erreur: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _navigateToEditBebe(Map<String, dynamic> bebe) {
    Navigator.pushNamed(
      context,
      "/addbaby",
      arguments: {'bebe': bebe, 'isEdit': true},
    ).then((_) => _refreshData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildDrawer(),
      appBar: AppBar(
        title: const Text("Suivi Bébé"),
        centerTitle: true,
        actions: [
          IconButton(
            onPressed: _refreshData,
            icon: const Icon(Icons.refresh, size: 22),
            tooltip: 'Rafraîchir',
          ),
          if (_currentUser != null)
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert),
              onSelected: (value) {
                if (value == 'profile') {
                  Navigator.pushNamed(
                    context,
                    "/profile",
                    arguments: {'userId': _currentUser?['id']},
                  );
                } else if (value == 'settings') {
                  Navigator.pushNamed(context, "/settings");
                } else if (value == 'logout') {
                  _logout();
                }
              },
              itemBuilder: (BuildContext context) {
                return [
                  PopupMenuItem<String>(
                    value: 'profile',
                    child: Row(
                      children: const [
                        Icon(Icons.person, color: Colors.blue),
                        SizedBox(width: 8),
                        Text('Mon profil'),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'settings',
                    child: Row(
                      children: const [
                        Icon(Icons.settings, color: Colors.blue),
                        SizedBox(width: 8),
                        Text('Paramètres'),
                      ],
                    ),
                  ),
                  PopupMenuItem<String>(
                    value: 'logout',
                    child: Row(
                      children: const [
                        Icon(Icons.exit_to_app, color: Colors.red),
                        SizedBox(width: 8),
                        Text('Déconnexion', style: TextStyle(color: Colors.red)),
                      ],
                    ),
                  ),
                ];
              },
            ),
        ],
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          Navigator.pushNamed(context, "/addbaby");
        },
        backgroundColor: Colors.blue,
        child: const Icon(Icons.add, color: Colors.white),
        tooltip: 'Ajouter un bébé',
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.endFloat,
    );
  }
  Widget _buildDrawer() {
    return Drawer(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Top part with scrollable content
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  UserAccountsDrawerHeader(
                    decoration: const BoxDecoration(
                      image: DecorationImage(
                        image: AssetImage("assets/images/drawer.jpg"),
                        fit: BoxFit.cover,
                      ),
                    ),
                    accountName: Text(
                      _userName,
                      style: const TextStyle(
                        color: Color.fromARGB(255, 255, 255, 255),
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    accountEmail: Text(
                      _userEmail,
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.9),
                      ),
                    ),
                    currentAccountPicture: CircleAvatar(
                      backgroundColor: Colors.white,
                      child: Icon(
                        Icons.person,
                        color: Colors.blue,
                        size: 40,
                      ),
                    ),
                  ),

                  // Menu items
                  _buildDrawerItem(
                    title: "Accueil",
                    icon: Icons.home,
                    onTap: () {
                      Navigator.pop(context);
                      _refreshData();
                    },
                  ),

                  // Bébés
                  if (_bebes.isNotEmpty) ...[
                    _buildDrawerItem(
                      title: "Mes bébés",
                      icon: Icons.child_care,
                      onTap: () {
                        Navigator.pop(context);
                        _refreshData();
                      },
                    ),
                  ],

                  // Mesures
                  _buildDrawerItem(
                    title: "Liste des mesures",
                    icon: Icons.format_list_bulleted,
                    onTap: () {
                      Navigator.pop(context);
                      if (_bebes.isNotEmpty) {
                        Navigator.pushNamed(
                          context,
                          "/measurements",
                          arguments: {'bebeId': _bebes.first['id']},
                        );
                      } else {
                        _showNoBebeAlert(context);
                      }
                    },
                  ),

                  _buildDrawerItem(
                    title: "Graphique des mesures",
                    icon: Icons.line_axis,
                    onTap: () {
                      Navigator.pop(context);
                      if (_bebes.isNotEmpty) {
                        Navigator.pushNamed(
                          context,
                          "/measurements",
                          arguments: {'bebeId': _bebes.first['id']},
                        );
                      } else {
                        _showNoBebeAlert(context);
                      }
                    },
                  ),

                  // Vaccinations
                  _buildDrawerItem(
                    title: "Vaccinations",
                    icon: Icons.vaccines,
                    onTap: () {
                      Navigator.pop(context);
                      if (_bebes.isNotEmpty) {
                        Navigator.pushNamed(
                          context,
                          "/vaccinations",
                          arguments: {'bebeId': _bebes.first['id']},
                        );
                      } else {
                        _showNoBebeAlert(context);
                      }
                    },
                  ),

                  // Rendez-vous
                  _buildDrawerItem(
                    title: "Rendez-vous",
                    icon: Icons.access_time_filled,
                    onTap: () {
                      Navigator.pop(context);
                      if (_bebes.isNotEmpty) {
                        Navigator.pushNamed(
                          context,
                          "/appointments",
                          arguments: {'bebeId': _bebes.first['id']},
                        );
                      } else {
                        _showNoBebeAlert(context);
                      }
                    },
                  ),

                  // Jalons (Milestones)
                  _buildDrawerItem(
                    title: "Jalons",
                    icon: Icons.baby_changing_station,
                    onTap: () {
                      Navigator.pop(context);
                      if (_bebes.isNotEmpty) {
                        Navigator.pushNamed(
                          context,
                          "/milestones",
                          arguments: {'bebeId': _bebes.first['id']},
                        );
                      } else {
                        _showNoBebeAlert(context);
                      }
                    },
                  ),

                  // Alimentation
                  _buildDrawerItem(
                    title: "Alimentation",
                    icon: Icons.food_bank,
                    onTap: () {
                      Navigator.pop(context);
                      if (_bebes.isNotEmpty) {
                        Navigator.pushNamed(
                          context,
                          "/feeding",
                          arguments: {'bebeId': _bebes.first['id']},
                        );
                      } else {
                        _showNoBebeAlert(context);
                      }
                    },
                  ),

                  const Divider(),

                  // Paramètres
                  _buildDrawerItem(
                    title: "Mon profil",
                    icon: Icons.person_outline,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(
                        context,
                        "/settings/profile",
                        arguments: {'userId': _currentUser?['id']},
                      );
                    },
                  ),

                  _buildDrawerItem(
                    title: "Paramètres",
                    icon: Icons.settings,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, "/settings");
                    },
                  ),

                  _buildDrawerItem(
                    title: "Aide",
                    icon: Icons.help_outline,
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.pushNamed(context, "/settings/help");
                    },
                  ),

                  const Divider(),

                  // Déconnexion
                  _buildDrawerItem(
                    title: "Déconnexion",
                    icon: Icons.exit_to_app,
                    color: Colors.red,
                    onTap: _logout,
                  ),
                ],
              ),
            ),
          ),

          // Bottom version info
          Container(
            padding: const EdgeInsets.all(16),
            child: const Text(
              'Suivi Bébé v1.0.0',
              style: TextStyle(
                color: Colors.grey,
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDrawerItem({
    required String title,
    required IconData icon,
    required VoidCallback onTap,
    Color color = Colors.blue,
  }) {
    return ListTile(
      title: Text(title, style: color == Colors.red ? TextStyle(color: color) : null),
      leading: Icon(icon, color: color),
      onTap: onTap,
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('Chargement de vos bébés...'),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 50, color: Colors.red),
            const SizedBox(height: 20),
            const Text(
              'Erreur de chargement',
              style: TextStyle(fontSize: 18, color: Colors.red),
            ),
            const SizedBox(height: 10),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: const TextStyle(color: Colors.grey),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              onPressed: _refreshData,
              child: const Text('Réessayer'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: _logout,
              child: const Text('Se reconnecter'),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refreshData,
      child: SingleChildScrollView(
        child: Column(
          children: [
            // En-tête avec statistiques
            _buildHeaderStats(),

            // Liste des bébés
            if (_bebes.isEmpty)
              _buildEmptyState()
            else
              _buildBebesList(),



          ],
        ),
      ),
    );
  }

  Widget _buildHeaderStats() {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 20, 20, 20),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.blue.shade100,
        boxShadow: [
          BoxShadow(
            color: Colors.blue.shade100.withOpacity(0.3),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      height: 180,
      width: double.infinity,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircleAvatar(
            radius: 40,
            backgroundColor: Colors.white,
            child: Icon(
              Icons.child_care,
              size: 50,
              color: Colors.blue,
            ),
          ),
          const SizedBox(height: 15),
          Text(
            "Nombre d'enfants : ${_bebes.length}",
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade800,
            ),
          ),
          if (_userStats != null)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                "${_userStats?['nb_vaccins_a_venir'] ?? 0} vaccinations à venir",
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.blue.shade600,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.white,
        border: Border.all(color: Colors.blue.shade100, width: 2),
      ),
      child: Column(
        children: [
          Icon(
            Icons.child_care_outlined,
            size: 80,
            color: Colors.blue.shade200,
          ),
          const SizedBox(height: 20),
          Text(
            'Aucun bébé enregistré',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.blue.shade800,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Commencez par ajouter votre premier bébé pour suivre sa croissance',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              Navigator.pushNamed(context, "/addbaby");
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.blue,
              padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 12),
            ),
            child: const Text(
              'Ajouter un bébé',
              style: TextStyle(fontSize: 16),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBebesList() {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: _bebes.map((bebe) {
          final birthDate = bebe['Date_naissance'] != null
              ? DateTime.tryParse(bebe['Date_naissance'].toString())
              : null;
          final age = _calculateAge(birthDate);
          final photo = _getBebePhoto(bebe);

          return Container(
            margin: const EdgeInsets.only(left: 20, right: 10, bottom: 20),
            child: Stack(
              children: [
                // Carte du bébé
                InkWell(
                  onTap: () {
                    Navigator.pushNamed(
                      context,
                      "/babydetail",
                      arguments: {'bebeId': bebe['id']},
                    );
                  },
                  child: Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: Container(
                      width: 300,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(15),
                        color: Colors.white,
                        border: Border.all(color: Colors.blue.shade100, width: 2),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Photo du bébé
                          Center(
                            child: Container(
                              width: 200,
                              height: 120,
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(10),
                                color: Colors.blue.shade50,
                                image: photo != null
                                    ? DecorationImage(
                                  image: NetworkImage(photo),
                                  fit: BoxFit.cover,
                                )
                                    : null,
                              ),
                              child: photo == null
                                  ? Icon(
                                bebe['Sexe'] == 'Garçon'
                                    ? Icons.boy
                                    : bebe['Sexe'] == 'Fille'
                                    ? Icons.girl
                                    : Icons.child_care,
                                size: 60,
                                color: Colors.blue.shade300,
                              )
                                  : null,
                            ),
                          ),
                          const SizedBox(height: 15),

                          // Nom du bébé
                          Text(
                            bebe['Nom'] ?? 'Sans nom',
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade800,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Informations détaillées
                          Row(
                            children: [
                              Icon(Icons.cake, size: 18, color: Colors.blue.shade600),
                              const SizedBox(width: 8),
                              Text(
                                'Âge: $age',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          Row(
                            children: [
                              Icon(Icons.line_weight, size: 18, color: Colors.blue.shade600),
                              const SizedBox(width: 8),
                              Text(
                                'Naissance: ${bebe['Poids_naissance']?.toStringAsFixed(2) ?? 'N/A'} kg',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),

                          Row(
                            children: [
                              Icon(Icons.height, size: 18, color: Colors.blue.shade600),
                              const SizedBox(width: 8),
                              Text(
                                'Taille: ${bebe['Taille_naissance']?.toStringAsFixed(1) ?? 'N/A'} cm',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: Colors.grey.shade700,
                                ),
                              ),
                            ],
                          ),

                          // Bouton Voir détails
                          const SizedBox(height: 15),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () {
                                Navigator.pushNamed(
                                  context,
                                  "/babydetail",
                                  arguments: {'bebeId': bebe['id']},
                                );
                              },
                              icon: const Icon(Icons.arrow_forward, size: 16),
                              label: const Text('Voir détails'),
                              style: TextButton.styleFrom(
                                foregroundColor: Colors.blue,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

                // Boutons d'édition et suppression en haut à droite
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black12,
                          blurRadius: 4,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        // Bouton d'édition
                        IconButton(
                          icon: Icon(Icons.edit, size: 20, color: Colors.blue),
                          onPressed: () => _navigateToEditBebe(bebe),
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                        ),
                        // Bouton de suppression
                        IconButton(
                          icon: Icon(Icons.delete, size: 20, color: Colors.red),
                          onPressed: () => _showDeleteDialog(bebe),
                          padding: EdgeInsets.zero,
                          constraints: BoxConstraints(),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          );
        }).toList(),
      ),
    );
  }



  Widget _buildQuickStat({required IconData icon, required String value, required String label}) {
    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: Colors.white,
            boxShadow: [
              BoxShadow(
                color: Colors.blue.shade100.withOpacity(0.3),
                blurRadius: 5,
                spreadRadius: 1,
              ),
            ],
          ),
          child: Icon(icon, color: Colors.blue, size: 24),
        ),
        const SizedBox(height: 8),
        Text(
          value,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Colors.blue.shade800,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey.shade600,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }

  void _showNoBebeAlert(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Aucun bébé'),
        content: const Text('Veuillez d\'abord ajouter un bébé pour accéder à cette fonctionnalité.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              Navigator.pushNamed(context, "/addbaby");
            },
            child: const Text('Ajouter un bébé'),
          ),
        ],
      ),
    );
  }
}