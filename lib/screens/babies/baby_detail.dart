import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../database/bebes.dart';
import '../../database/mesures.dart';
import '../../database/vaccinations.dart';
import '../../database/rendez_vous.dart';

class Babydetailscreen extends StatefulWidget {
  const Babydetailscreen({super.key});

  @override
  State<Babydetailscreen> createState() => _BabydetailscreenState();
}

class _BabydetailscreenState extends State<Babydetailscreen> {
  // Données
  Map<String, dynamic>? _bebe;
  Map<String, dynamic>? _derniereMesure;
  Map<String, dynamic>? _prochainVaccin;
  Map<String, dynamic>? _prochainRdv;
  bool _isLoading = true;
  String _errorMessage = '';
  int? _bebeId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
    if (args != null && args['bebeId'] != null) {
      _bebeId = args['bebeId'] as int;
      _loadBabyData();
    } else {
      setState(() {
        _errorMessage = 'Aucun bébé sélectionné';
        _isLoading = false;
      });
    }
  }

  Future<void> _loadBabyData() async {
    if (_bebeId == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      // Charger les données du bébé
      final bebeResult = await Bebes.getBebe(_bebeId!);
      if (bebeResult == null) {
        setState(() {
          _errorMessage = 'Bébé non trouvé';
          _isLoading = false;
        });
        return;
      }

      final bebe = bebeResult['bebe'] as Map<String, dynamic>;

      // Charger la dernière mesure
      final mesures = await Mesures.getLatestMesuresByBebe(_bebeId!, limit: 1);
      final derniereMesure = mesures.isNotEmpty ? mesures.first : null;

      // Charger le prochain vaccin
      final vaccins = await Vaccinations.getVaccinationsAVenir(_bebeId!);
      final prochainVaccin = vaccins.isNotEmpty ? vaccins.first : null;

      // Charger le prochain rendez-vous
      final rdvs = await RendezVous.getRendezVousAVenir(_bebeId!);
      final prochainRdv = rdvs.isNotEmpty ? rdvs.first : null;

      setState(() {
        _bebe = bebe;
        _derniereMesure = derniereMesure;
        _prochainVaccin = prochainVaccin;
        _prochainRdv = prochainRdv;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur lors du chargement: $e';
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshData() async {
    await _loadBabyData();
  }

  String _formatDate(String? dateString) {
    if (dateString == null) return 'Non spécifié';
    try {
      final date = DateTime.parse(dateString);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (e) {
      return dateString;
    }
  }

  String _formatDateTime(String? dateString, String? timeString) {
    if (dateString == null) return 'Non spécifié';
    try {
      final date = DateTime.parse(dateString);
      String formatted = DateFormat('dd/MM/yyyy').format(date);
      if (timeString != null && timeString.isNotEmpty) {
        formatted += ' à $timeString';
      }
      return formatted;
    } catch (e) {
      return dateString;
    }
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

  void _navigateToMesures() {
    Navigator.pushNamed(
      context,
      "/Mesure",
      arguments: {'bebeId': _bebeId},
    );
  }

  void _navigateToVaccinations() {
    Navigator.pushNamed(
      context,
      "/vaccination",
      arguments: {'bebeId': _bebeId},
    );
  }

  void _navigateToRendezVous() {
    Navigator.pushNamed(
      context,
      "/appointement",
      arguments: {'bebeId': _bebeId},
    );
  }

  void _navigateToAddMesure() {
    Navigator.pushNamed(
      context,
      "/add_mesure",
      arguments: {'bebeId': _bebeId},
    ).then((_) => _refreshData());
  }

  void _navigateToAddVaccination() {
    Navigator.pushNamed(
      context,
      "/add_vaccination",
      arguments: {'bebeId': _bebeId},
    ).then((_) => _refreshData());
  }

  void _navigateToAddRendezVous() {
    Navigator.pushNamed(
      context,
      "/add_rendez_vous",
      arguments: {'bebeId': _bebeId},
    ).then((_) => _refreshData());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_bebe?['Nom'] ?? 'Détails du bébé'),
        backgroundColor: Colors.blue[800],
        actions: [
          IconButton(
            icon: Icon(Icons.refresh),
            onPressed: _refreshData,
            tooltip: 'Rafraîchir',
          ),
        ],
      ),
      body: _isLoading
          ? Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.error_outline, size: 50, color: Colors.red),
            SizedBox(height: 20),
            Text(
              'Erreur',
              style: TextStyle(fontSize: 18, color: Colors.red),
            ),
            SizedBox(height: 10),
            Text(
              _errorMessage,
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _refreshData,
              child: Text('Réessayer'),
            ),
          ],
        ),
      )
          : RefreshIndicator(
        onRefresh: _refreshData,
        child: SingleChildScrollView(
          child: Column(
            children: [
              // En-tête avec photo et infos du bébé
              Container(
                margin: EdgeInsets.all(20),
                padding: EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(15),
                  color: Colors.blue.shade50,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.blue.shade100.withOpacity(0.3),
                      blurRadius: 10,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // Photo du bébé
                    Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: Colors.white,
                        border: Border.all(color: Colors.blue, width: 3),
                        image: _bebe?['Photo'] != null && (_bebe?['Photo'] as String).isNotEmpty
                            ? DecorationImage(
                          image: NetworkImage(_bebe!['Photo']),
                          fit: BoxFit.cover,
                        )
                            : null,
                      ),
                      child: _bebe?['Photo'] == null || (_bebe?['Photo'] as String).isEmpty
                          ? Icon(
                        _bebe?['Sexe'] == 'Garçon'
                            ? Icons.boy
                            : _bebe?['Sexe'] == 'Fille'
                            ? Icons.girl
                            : Icons.child_care,
                        size: 60,
                        color: Colors.blue,
                      )
                          : null,
                    ),
                    SizedBox(height: 16),

                    // Nom et informations
                    Text(
                      _bebe?['Nom'] ?? 'Sans nom',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue[800],
                      ),
                    ),
                    SizedBox(height: 8),

                    if (_bebe?['Date_naissance'] != null)
                      Text(
                        'Âge: ${_calculateAge(DateTime.tryParse(_bebe!['Date_naissance'].toString()))}',
                        style: TextStyle(
                          fontSize: 16,
                          color: Colors.grey[700],
                        ),
                      ),

                    SizedBox(height: 16),

                    // Statistiques rapides
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildInfoItem(
                          icon: Icons.monitor_weight,
                          label: 'Poids naissance',
                          value: '${_bebe?['Poids_naissance']?.toStringAsFixed(2) ?? 'N/A'} kg',
                        ),
                        _buildInfoItem(
                          icon: Icons.straighten,
                          label: 'Taille naissance',
                          value: '${_bebe?['Taille_naissance']?.toStringAsFixed(1) ?? 'N/A'} cm',
                        ),
                        _buildInfoItem(
                          icon: Icons.bloodtype,
                          label: 'Groupe sanguin',
                          value: _bebe?['Groupe_sanguin'] ?? 'N/A',
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // Dernière mesure
              _buildSection(
                title: 'Dernière mesure',
                data: _derniereMesure,
                emptyMessage: 'Aucune mesure enregistrée',
                onTap: _navigateToMesures,
                onAdd: _navigateToAddMesure,
                items: [
                  if (_derniereMesure != null) ...[
                    _buildInfoRow(
                      icon: Icons.date_range,
                      label: 'Date',
                      value: _formatDate(_derniereMesure!['Date']?.toString()),
                    ),
                    _buildInfoRow(
                      icon: Icons.monitor_weight,
                      label: 'Poids',
                      value: '${_derniereMesure!['Poids']?.toStringAsFixed(2) ?? 'N/A'} kg',
                    ),
                    _buildInfoRow(
                      icon: Icons.straighten,
                      label: 'Taille',
                      value: '${_derniereMesure!['Taille']?.toStringAsFixed(1) ?? 'N/A'} cm',
                    ),
                    if (_derniereMesure!['Perimetre_cranien'] != null)
                      _buildInfoRow(
                        icon: Icons.accessibility_new,
                        label: 'Périmètre crânien',
                        value: '${_derniereMesure!['Perimetre_cranien']?.toStringAsFixed(1)} cm',
                      ),
                  ],
                ],
              ),

              // Prochain vaccin
              _buildSection(
                title: 'Prochain vaccin',
                data: _prochainVaccin,
                emptyMessage: 'Aucun vaccin à venir',
                onTap: _navigateToVaccinations,
                onAdd: _navigateToAddVaccination,
                items: [
                  if (_prochainVaccin != null) ...[
                    _buildInfoRow(
                      icon: Icons.vaccines,
                      label: 'Nom',
                      value: _prochainVaccin!['Nom_vaccin'] ?? 'N/A',
                    ),
                    _buildInfoRow(
                      icon: Icons.date_range,
                      label: 'Date prévue',
                      value: _formatDate(_prochainVaccin!['Date_prevue']?.toString()),
                    ),
                    _buildInfoRow(
                      icon: Icons.medical_services,
                      label: 'Type',
                      value: _prochainVaccin!['Type'] ?? 'N/A',
                    ),
                    _buildInfoRow(
                      icon: Icons.flag,
                      label: 'Statut',
                      value: _prochainVaccin!['Statut'] ?? 'N/A',
                    ),
                  ],
                ],
              ),

              // Prochain rendez-vous
              _buildSection(
                title: 'Prochain rendez-vous',
                data: _prochainRdv,
                emptyMessage: 'Aucun rendez-vous à venir',
                onTap: _navigateToRendezVous,
                onAdd: _navigateToAddRendezVous,
                items: [
                  if (_prochainRdv != null) ...[
                    _buildInfoRow(
                      icon: Icons.person,
                      label: 'Médecin',
                      value: _prochainRdv!['Nom_medecin'] ?? 'Non spécifié',
                    ),
                    _buildInfoRow(
                      icon: Icons.date_range,
                      label: 'Date',
                      value: _formatDateTime(
                        _prochainRdv!['Date']?.toString(),
                        _prochainRdv!['Heure']?.toString(),
                      ),
                    ),
                    _buildInfoRow(
                      icon: Icons.local_hospital,
                      label: 'Spécialité',
                      value: _prochainRdv!['Specialite'] ?? 'Non spécifié',
                    ),
                    if (_prochainRdv!['Motif'] != null && _prochainRdv!['Motif'].toString().isNotEmpty)
                      _buildInfoRow(
                        icon: Icons.note,
                        label: 'Motif',
                        value: _prochainRdv!['Motif'].toString(),
                      ),
                  ],
                ],
              ),

              // Notes du bébé
              if (_bebe?['Notes'] != null && (_bebe?['Notes'] as String).isNotEmpty)
                Container(
                  margin: EdgeInsets.all(20),
                  padding: EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(15),
                    color: Colors.blue.shade50,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Notes',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue[800],
                            ),
                          ),
                          Icon(Icons.note, color: Colors.blue),
                        ],
                      ),
                      SizedBox(height: 12),
                      Text(
                        _bebe!['Notes'],
                        style: TextStyle(fontSize: 16, color: Colors.grey[700]),
                      ),
                    ],
                  ),
                ),

              // Boutons d'action rapide
              Container(
                margin: EdgeInsets.all(20),
                child: GridView.count(
                  shrinkWrap: true,
                  physics: NeverScrollableScrollPhysics(),
                  crossAxisCount: 3,
                  childAspectRatio: 1.0,
                  mainAxisSpacing: 10,
                  crossAxisSpacing: 10,
                  children: [
                    _buildActionButton(
                      icon: Icons.line_weight,
                      label: 'Mesures',
                      onTap: _navigateToMesures,
                    ),
                    _buildActionButton(
                      icon: Icons.vaccines,
                      label: 'Vaccins',
                      onTap: _navigateToVaccinations,
                    ),
                    _buildActionButton(
                      icon: Icons.event,
                      label: 'Rendez-vous',
                      onTap: _navigateToRendezVous,
                    ),
                    _buildActionButton(
                      icon: Icons.restaurant,
                      label: 'Alimentation',
                      onTap: () {}, // À implémenter
                    ),
                    _buildActionButton(
                      icon: Icons.photo_camera,
                      label: 'Photos',
                      onTap: () {}, // À implémenter
                    ),
                    _buildActionButton(
                      icon: Icons.edit,
                      label: 'Modifier',
                      onTap: () {}, // À implémenter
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

  Widget _buildInfoItem({required IconData icon, required String label, required String value}) {
    return Column(
      children: [
        Icon(icon, color: Colors.blue, size: 24),
        SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: Colors.blue[800],
          ),
        ),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required Map<String, dynamic>? data,
    required String emptyMessage,
    required VoidCallback onTap,
    required VoidCallback onAdd,
    required List<Widget> items,
  }) {
    return Container(
      margin: EdgeInsets.all(20),
      padding: EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(15),
        color: Colors.white,
        border: Border.all(color: Colors.blue.shade100, width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.shade100.withOpacity(0.1),
            blurRadius: 5,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue[800],
                ),
              ),
              Row(
                children: [
                  if (data != null)
                    IconButton(
                      icon: Icon(Icons.arrow_forward, size: 20),
                      onPressed: onTap,
                      tooltip: 'Voir tout',
                    ),
                  IconButton(
                    icon: Icon(Icons.add, size: 20),
                    onPressed: onAdd,
                    tooltip: 'Ajouter',
                  ),
                ],
              ),
            ],
          ),
          SizedBox(height: 12),

          if (data == null)
            Column(
              children: [
                Icon(
                  Icons.info_outline,
                  size: 40,
                  color: Colors.grey[300],
                ),
                SizedBox(height: 8),
                Text(
                  emptyMessage,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.grey,
                    fontSize: 16,
                  ),
                ),
              ],
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: items,
            ),
        ],
      ),
    );
  }

  Widget _buildInfoRow({
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: Colors.blue),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 14,
                    color: Colors.grey[600],
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  value,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w500,
                    color: Colors.grey[800],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(10),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.blue, size: 24),
              SizedBox(height: 8),
              Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}