import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../database/mesures.dart';
import '../../database/bebes.dart';

class MeasurementChartScreen extends StatefulWidget {
  @override
  _MeasurementChartScreenState createState() => _MeasurementChartScreenState();
}

class _MeasurementChartScreenState extends State<MeasurementChartScreen> {
  List<Map<String, dynamic>> _mesures = [];
  Map<String, dynamic>? _selectedBebe;
  bool _isLoading = true;
  bool _loadingBebes = false;
  int _selectedChart = 0; // 0: Poids, 1: Taille, 2: Périmètre
  int _selectedPeriod = 4; // 0: 1M, 1: 3M, 2: 6M, 3: 1An, 4: Tout
  List<Map<String, dynamic>> _bebes = [];
  int? _selectedBebeId;

  @override
  void initState() {
    super.initState();
    _loadBebes();
  }

  Future<int> _getCurrentUserId() async {
    // À REMPLACER par votre logique d'authentification
    return 1;
  }

  Future<void> _loadBebes() async {
    setState(() {
      _loadingBebes = true;
    });

    try {
      final idUser = await _getCurrentUserId();
      _bebes = await Bebes.getBebesByUser(idUser);

      // Sélectionner le premier bébé par défaut s'il y en a
      if (_bebes.isNotEmpty) {
        _selectedBebe = _bebes.first;
        _selectedBebeId = _selectedBebe!['id'] is int
            ? _selectedBebe!['id'] as int
            : int.tryParse(_selectedBebe!['id'].toString());
        _loadData();
      } else {
        setState(() {
          _loadingBebes = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      setState(() {
        _loadingBebes = false;
        _isLoading = false;
      });
    }
  }

  Future<void> _loadData() async {
    if (_selectedBebeId == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      final mesures = await Mesures.getMesuresByBebe(_selectedBebeId!);

      setState(() {
        _mesures = mesures;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onBebeSelected(Map<String, dynamic> bebe) {
    setState(() {
      _selectedBebe = bebe;
      _selectedBebeId = bebe['id'] is int
          ? bebe['id'] as int
          : int.tryParse(bebe['id'].toString());
      _loadData();
    });
  }

  List<FlSpot> _getChartData() {
    final filteredMesures = _filterByPeriod();
    if (filteredMesures.isEmpty) return [];

    return filteredMesures.asMap().entries.map((entry) {
      final mesure = entry.value;
      final date = DateTime.parse(mesure['Date'].toString());

      // Calculer l'âge en mois à partir de la date de naissance
      double ageInMonths = 0;
      if (_selectedBebe?['Date_naissance'] != null) {
        try {
          final birthDate = DateTime.parse(_selectedBebe!['Date_naissance'].toString());
          ageInMonths = (date.difference(birthDate).inDays / 30.44);
        } catch (e) {
          ageInMonths = (date.difference(DateTime.now()).inDays / 30.44).abs();
        }
      } else {
        // Si pas de date de naissance, utiliser la différence depuis la première mesure
        final firstDate = DateTime.parse(filteredMesures.first['Date'].toString());
        ageInMonths = (date.difference(firstDate).inDays / 30.44);
      }

      double value = 0;

      switch (_selectedChart) {
        case 0: // Poids
          value = (mesure['Poids'] as num?)?.toDouble() ?? 0;
          break;
        case 1: // Taille
          value = (mesure['Taille'] as num?)?.toDouble() ?? 0;
          break;
        case 2: // Périmètre
          value = (mesure['Perimetre_cranien'] as num?)?.toDouble() ?? 0;
          break;
      }

      return FlSpot(ageInMonths, value);
    }).toList();
  }

  List<Map<String, dynamic>> _filterByPeriod() {
    if (_selectedPeriod == 4 || _mesures.isEmpty) return _mesures;

    final now = DateTime.now();
    final periods = [30, 90, 180, 365]; // jours
    final days = periods[_selectedPeriod];
    final cutoffDate = now.subtract(Duration(days: days));

    return _mesures.where((mesure) {
      final date = DateTime.parse(mesure['Date'].toString());
      return date.isAfter(cutoffDate);
    }).toList();
  }

  String _getChartTitle() {
    final bebeNom = _selectedBebe?['Nom'] ?? 'Bébé';
    switch (_selectedChart) {
      case 0: return 'Évolution du poids - $bebeNom';
      case 1: return 'Évolution de la taille - $bebeNom';
      case 2: return 'Évolution du périmètre crânien - $bebeNom';
      default: return 'Graphique';
    }
  }

  String _getYAxisTitle() {
    switch (_selectedChart) {
      case 0: return 'Poids (kg)';
      case 1: return 'Taille (cm)';
      case 2: return 'Périmètre (cm)';
      default: return '';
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
              'Vous devez d\'abord ajouter un bébé pour voir les graphiques.',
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
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'Sélectionnez un bébé',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.black,
              fontSize: 14,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey, width: 1),
            borderRadius: BorderRadius.circular(10),
          ),
          child: DropdownButtonHideUnderline(
            child: DropdownButton<Map<String, dynamic>>(
              value: _selectedBebe,
              isExpanded: true,
              hint: const Text('Sélectionnez un bébé'),
              items: _bebes.map((bebe) {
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

                return DropdownMenuItem<Map<String, dynamic>>(
                  value: bebe,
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
              onChanged: (Map<String, dynamic>? newValue) {
                if (newValue != null) {
                  _onBebeSelected(newValue);
                }
              },
            ),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Graphiques de croissance'),
      ),
      body: _isLoading || _loadingBebes
          ? const Center(child: CircularProgressIndicator())
          : _bebes.isEmpty
          ? Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.bar_chart, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            const Text(
              'Aucun bébé disponible',
              style: TextStyle(fontSize: 18, color: Colors.grey),
            ),
            const SizedBox(height: 8),
            const Text(
              'Ajoutez un bébé pour voir les graphiques',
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
            ),
          ],
        ),
      )
          : Column(
        children: [
          // Sélecteur de bébé
          _buildBebeSelector(),

          if (_selectedBebe != null) ...[
            // Sélecteurs de graphique
            Card(
              margin: const EdgeInsets.all(16),
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildSelectorButton('Poids', 0),
                        _buildSelectorButton('Taille', 1),
                        _buildSelectorButton('PC', 2),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        _buildPeriodButton('1M', 0),
                        _buildPeriodButton('3M', 1),
                        _buildPeriodButton('6M', 2),
                        _buildPeriodButton('1AN', 3),
                        _buildPeriodButton('TOUT', 4),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Graphique
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: _mesures.isEmpty
                    ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.bar_chart, size: 80, color: Colors.grey),
                      const SizedBox(height: 16),
                      const Text(
                        'Aucune mesure disponible',
                        style: TextStyle(fontSize: 18, color: Colors.grey),
                      ),
                      const SizedBox(height: 8),
                      const Text(
                        'Ajoutez des mesures pour voir les graphiques',
                        style: TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            '/addmeasurement',
                          ).then((_) => _loadData());
                        },
                        child: const Text('Ajouter une mesure'),
                      ),
                    ],
                  ),
                )
                    : Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      children: [
                        Text(
                          _getChartTitle(),
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 16),
                        Expanded(
                          child: LineChart(
                            LineChartData(
                              gridData: const FlGridData(show: true),
                              titlesData: FlTitlesData(
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      return Padding(
                                        padding: const EdgeInsets.only(right: 4.0),
                                        child: Text(
                                          value.toStringAsFixed(1),
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    getTitlesWidget: (value, meta) {
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: Text(
                                          '${value.toInt()}m',
                                          style: const TextStyle(fontSize: 10),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                                topTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                                rightTitles: const AxisTitles(
                                  sideTitles: SideTitles(showTitles: false),
                                ),
                              ),
                              borderData: FlBorderData(
                                show: true,
                                border: Border.all(
                                  color: Colors.grey.shade300,
                                  width: 1,
                                ),
                              ),
                              minX: _getChartData().isNotEmpty
                                  ? _getChartData().map((spot) => spot.x).reduce((a, b) => a < b ? a : b)
                                  : 0,
                              maxX: _getChartData().isNotEmpty
                                  ? _getChartData().map((spot) => spot.x).reduce((a, b) => a > b ? a : b)
                                  : 1,
                              minY: _getChartData().isNotEmpty
                                  ? _getChartData().map((spot) => spot.y).reduce((a, b) => a < b ? a : b) * 0.9
                                  : 0,
                              maxY: _getChartData().isNotEmpty
                                  ? _getChartData().map((spot) => spot.y).reduce((a, b) => a > b ? a : b) * 1.1
                                  : 1,
                              lineBarsData: [
                                LineChartBarData(
                                  spots: _getChartData(),
                                  isCurved: true,
                                  color: Colors.blue,
                                  barWidth: 3,
                                  isStrokeCapRound: true,
                                  dotData: const FlDotData(show: true),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    color: Colors.blue.withOpacity(0.1),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          _getYAxisTitle(),
                          style: const TextStyle(
                            fontSize: 12,
                            color: Colors.grey,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            // Statistiques
            if (_mesures.isNotEmpty)
              Card(
                margin: const EdgeInsets.all(16),
                child: Padding(
                  padding: const EdgeInsets.all(12.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatCard(
                          'Mesures', '${_filterByPeriod().length}', Icons.bar_chart),
                      _buildStatCard('Période', _getPeriodLabel(), Icons.calendar_today),
                      _buildStatCard(
                          'Croissance',
                          _getChartData().length > 1 ? _calculateGrowth() : 'N/A',
                          Icons.trending_up),
                    ],
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectorButton(String label, int index) {
    return ElevatedButton(
      onPressed: () => setState(() => _selectedChart = index),
      style: ElevatedButton.styleFrom(
        backgroundColor: _selectedChart == index ? Colors.blue : Colors.grey[300],
        foregroundColor: _selectedChart == index ? Colors.white : Colors.black,
        minimumSize: const Size(80, 36),
      ),
      child: Text(label),
    );
  }

  Widget _buildPeriodButton(String label, int index) {
    return OutlinedButton(
      onPressed: () => setState(() => _selectedPeriod = index),
      style: OutlinedButton.styleFrom(
        side: BorderSide(
          color: _selectedPeriod == index ? Colors.blue : Colors.grey,
        ),
        foregroundColor: _selectedPeriod == index ? Colors.blue : Colors.grey,
        minimumSize: const Size(60, 32),
      ),
      child: Text(label),
    );
  }

  Widget _buildStatCard(String label, String value, IconData icon) {
    return Column(
      children: [
        Icon(icon, size: 20, color: Colors.blue),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: Colors.grey),
        ),
      ],
    );
  }

  String _getPeriodLabel() {
    switch (_selectedPeriod) {
      case 0:
        return '1 mois';
      case 1:
        return '3 mois';
      case 2:
        return '6 mois';
      case 3:
        return '1 an';
      default:
        return 'Tout';
    }
  }

  String _calculateGrowth() {
    final data = _getChartData();
    if (data.length < 2) return 'N/A';

    final first = data.first.y;
    final last = data.last.y;
    final diff = last - first;

    return '${diff.toStringAsFixed(1)} ${_selectedChart == 0 ? 'kg' : 'cm'}';
  }
}