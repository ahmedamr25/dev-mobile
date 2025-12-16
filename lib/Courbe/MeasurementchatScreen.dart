import 'package:flutter/material.dart';
import 'package:fl_chart/fl_chart.dart';

class MeasurementChartScreen extends StatefulWidget {
  @override
  _MeasurementChartScreenState createState() => _MeasurementChartScreenState();
}

class _MeasurementChartScreenState extends State<MeasurementChartScreen> {
  // Variables d'état
  MeasurementType _selectedType = MeasurementType.poids;
  TimePeriod _selectedPeriod = TimePeriod.tout;

  // Données exemple
  final List<MeasurementData> _mesures = [
    MeasurementData(ageMois: 0, poids: 3.5, taille: 50, perimetre: 35.0),
    MeasurementData(ageMois: 1, poids: 4.2, taille: 53, perimetre: 37.5),
    MeasurementData(ageMois: 2, poids: 5.1, taille: 57, perimetre: 39.0),
    MeasurementData(ageMois: 3, poids: 5.8, taille: 60, perimetre: 40.5),
    MeasurementData(ageMois: 4, poids: 6.4, taille: 63, perimetre: 41.5),
    MeasurementData(ageMois: 5, poids: 7.0, taille: 65, perimetre: 42.5),
    MeasurementData(ageMois: 6, poids: 7.5, taille: 67, perimetre: 43.5),
    MeasurementData(ageMois: 7, poids: 8.0, taille: 69, perimetre: 44.0),
    MeasurementData(ageMois: 8, poids: 8.4, taille: 71, perimetre: 44.5),
    MeasurementData(ageMois: 9, poids: 8.8, taille: 72, perimetre: 45.0),
    MeasurementData(ageMois: 10, poids: 9.2, taille: 74, perimetre: 45.5),
    MeasurementData(ageMois: 11, poids: 9.5, taille: 75, perimetre: 46.0),
    MeasurementData(ageMois: 12, poids: 9.8, taille: 76, perimetre: 46.5),
  ];

  // Données des percentiles
  final Map<int, PercentileData> _percentilesPoids = {
    0: PercentileData(p3: 2.5, p15: 2.9, p50: 3.3, p85: 3.9, p97: 4.3),
    1: PercentileData(p3: 3.4, p15: 3.8, p50: 4.3, p85: 4.8, p97: 5.2),
    2: PercentileData(p3: 4.3, p15: 4.7, p50: 5.2, p85: 5.8, p97: 6.3),
    3: PercentileData(p3: 5.0, p15: 5.4, p50: 6.0, p85: 6.6, p97: 7.1),
    4: PercentileData(p3: 5.6, p15: 6.0, p50: 6.7, p85: 7.4, p97: 7.9),
    5: PercentileData(p3: 6.1, p15: 6.5, p50: 7.2, p85: 7.9, p97: 8.4),
    6: PercentileData(p3: 6.5, p15: 6.9, p50: 7.6, p85: 8.4, p97: 8.9),
    7: PercentileData(p3: 6.9, p15: 7.3, p50: 8.0, p85: 8.7, p97: 9.2),
    8: PercentileData(p3: 7.2, p15: 7.6, p50: 8.3, p85: 9.0, p97: 9.5),
    9: PercentileData(p3: 7.5, p15: 7.9, p50: 8.6, p85: 9.3, p97: 9.8),
    10: PercentileData(p3: 7.7, p15: 8.1, p50: 8.8, p85: 9.6, p97: 10.1),
    11: PercentileData(p3: 7.9, p15: 8.3, p50: 9.0, p85: 9.8, p97: 10.3),
    12: PercentileData(p3: 8.1, p15: 8.5, p50: 9.2, p85: 10.0, p97: 10.5),
  };

  // Couleurs
  final Color _primaryColor = const Color(0xFF1976D2); // Bleu 800
  final Color _secondaryColor = const Color(0xFF42A5F5); // Bleu 400

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Courbes de croissance'),
        backgroundColor: _primaryColor,
      ),
      body: Column(
        children: [
          // Sélecteur de type
          _buildTypeSelector(),

          // Sélecteur de période
          _buildPeriodSelector(),

          // Graphique
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(16),
              child: _buildChart(),
            ),
          ),

          // Légende
          _buildLegend(),
        ],
      ),
    );
  }

  Widget _buildTypeSelector() {
    return Card(
      elevation: 2,
      margin: EdgeInsets.all(16),
      child: Padding(
        padding: EdgeInsets.all(8),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            _buildTypeButton('Poids', MeasurementType.poids),
            _buildTypeButton('Taille', MeasurementType.taille),
            _buildTypeButton('Périmètre', MeasurementType.perimetre),
          ],
        ),
      ),
    );
  }

  Widget _buildTypeButton(String label, MeasurementType type) {
    final isSelected = _selectedType == type;
    return ElevatedButton(
      onPressed: () => setState(() => _selectedType = type),
      style: ElevatedButton.styleFrom(
        backgroundColor: isSelected ? _primaryColor : Colors.grey[200],
        foregroundColor: isSelected ? Colors.white : Colors.black,
      ),
      child: Text(label),
    );
  }

  Widget _buildPeriodSelector() {
    final periods = [
      ('1M', TimePeriod.unMois),
      ('3M', TimePeriod.troisMois),
      ('6M', TimePeriod.sixMois),
      ('1An', TimePeriod.unAn),
      ('Tout', TimePeriod.tout),
    ];

    return Padding(
      padding: EdgeInsets.symmetric(horizontal: 16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: periods.map((period) {
            final (label, value) = period;
            return Padding(
              padding: EdgeInsets.only(right: 8),
              child: FilterChip(
                label: Text(label),
                selected: _selectedPeriod == value,
                onSelected: (selected) => setState(() => _selectedPeriod = value),
                backgroundColor: Colors.grey[200],
                selectedColor: _primaryColor,
                labelStyle: TextStyle(
                  color: _selectedPeriod == value ? Colors.white : Colors.black,
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildChart() {
    final filteredData = _filterDataByPeriod();

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: Padding(
        padding: EdgeInsets.all(16),
        child: LineChart(
          LineChartData(
            gridData: FlGridData(
              show: true,
              drawVerticalLine: true,
              horizontalInterval: _getYInterval(),
              verticalInterval: 1,
              getDrawingHorizontalLine: (value) => FlLine(
                color: Colors.grey[300]!,
                strokeWidth: 1,
              ),
              getDrawingVerticalLine: (value) => FlLine(
                color: Colors.grey[200]!,
                strokeWidth: 0.5,
              ),
            ),

            titlesData: FlTitlesData(
              show: true,
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: _getXInterval(),
                  getTitlesWidget: (value, meta) => Text(
                    '${value.toInt()}m',
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                ),
              ),
              leftTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  interval: _getYInterval(),
                  getTitlesWidget: (value, meta) => Text(
                    value.toStringAsFixed(_getDecimalPlaces()),
                    style: TextStyle(fontSize: 12, color: Colors.grey[700]),
                  ),
                ),
              ),
              topTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: AxisTitles(sideTitles: SideTitles(showTitles: false)),
            ),

            borderData: FlBorderData(
              show: true,
              border: Border.all(color: Colors.grey[400]!, width: 1),
            ),

            minX: 0,
            maxX: _getMaxX().toDouble(),
            minY: _getMinY(),
            maxY: _getMaxY(),

            lineBarsData: [
              // Percentiles OMS
              ..._buildPercentileLines(),

              // Courbe du bébé
              LineChartBarData(
                spots: filteredData.map((data) => FlSpot(
                  data.ageMois.toDouble(),
                  _getValueForType(data),
                )).toList(),
                isCurved: true,
                color: _primaryColor,
                barWidth: 4,
                isStrokeCapRound: true,
                dotData: FlDotData(
                  show: true,
                  getDotPainter: (spot, percent, barData, index) => FlDotCirclePainter(
                    radius: 4,
                    color: _primaryColor,
                    strokeWidth: 2,
                    strokeColor: Colors.white,
                  ),
                ),
              ),
            ],

            // CORRECTION ICI : Tooltip sans l'opérateur !
            lineTouchData: LineTouchData(
              enabled: true,
              touchTooltipData: LineTouchTooltipData(

                getTooltipItems: (touchedSpots) {
                  return touchedSpots.map((touchedSpot) {
                    final age = touchedSpot.x.toInt();
                    final value = touchedSpot.y;
                    return LineTooltipItem(
                      'Âge: ${age} mois\nValeur: ${value.toStringAsFixed(_getDecimalPlaces())} ${_getUnit()}',
                      TextStyle(color: Colors.white, fontSize: 14),
                    );
                  }).toList();
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  List<LineChartBarData> _buildPercentileLines() {
    final percentiles = [3, 15, 50, 85, 97];
    final lineWidths = [0.8, 0.8, 1.2, 0.8, 0.8];

    return List.generate(percentiles.length, (index) {
      return LineChartBarData(
        spots: _percentilesPoids.entries.map((entry) {
          return FlSpot(
            entry.key.toDouble(),
            _getPercentileValue(entry.key, percentiles[index]),
          );
        }).toList(),
        isCurved: true,
        color: Colors.grey[400]!,
        barWidth: lineWidths[index],
        dotData: FlDotData(show: false),
      );
    });
  }

  Widget _buildLegend() {
    return Container(
      padding: EdgeInsets.all(16),
      color: Colors.grey[50],
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _buildLegendItem(_primaryColor, 'Bébé'),
          _buildLegendItem(Colors.grey[500]!, 'Percentile 50'),
          _buildLegendItem(Colors.grey[300]!, 'Percentiles 3/97'),
        ],
      ),
    );
  }

  Widget _buildLegendItem(Color color, String text) {
    return Row(
      children: [
        Container(width: 20, height: 3, color: color),
        SizedBox(width: 8),
        Text(text, style: TextStyle(fontSize: 12)),
      ],
    );
  }

  // Méthodes utilitaires
  List<MeasurementData> _filterDataByPeriod() {
    int maxAge;
    switch (_selectedPeriod) {
      case TimePeriod.unMois: maxAge = 1; break;
      case TimePeriod.troisMois: maxAge = 3; break;
      case TimePeriod.sixMois: maxAge = 6; break;
      case TimePeriod.unAn: maxAge = 12; break;
      case TimePeriod.tout: maxAge = 120; break;
    }
    return _mesures.where((data) => data.ageMois <= maxAge).toList();
  }

  double _getValueForType(MeasurementData data) {
    switch (_selectedType) {
      case MeasurementType.poids: return data.poids;
      case MeasurementType.taille: return data.taille.toDouble();
      case MeasurementType.perimetre: return data.perimetre ?? 0;
    }
  }

  double _getPercentileValue(int age, int percentile) {
    final data = _percentilesPoids[age];
    if (data == null) return 0;

    switch (percentile) {
      case 3: return data.p3;
      case 15: return data.p15;
      case 50: return data.p50;
      case 85: return data.p85;
      case 97: return data.p97;
      default: return 0;
    }
  }

  String _getUnit() {
    switch (_selectedType) {
      case MeasurementType.poids: return 'kg';
      case MeasurementType.taille: return 'cm';
      case MeasurementType.perimetre: return 'cm';
    }
  }

  int _getDecimalPlaces() {
    return _selectedType == MeasurementType.taille ? 0 : 1;
  }

  double _getMinY() {
    final filtered = _filterDataByPeriod();
    if (filtered.isEmpty) return 0;
    double min = _getValueForType(filtered.first);
    for (var data in filtered) {
      final value = _getValueForType(data);
      if (value < min) min = value;
    }
    return min - 1;
  }

  double _getMaxY() {
    final filtered = _filterDataByPeriod();
    if (filtered.isEmpty) return 10;
    double max = _getValueForType(filtered.first);
    for (var data in filtered) {
      final value = _getValueForType(data);
      if (value > max) max = value;
    }
    return max + 1;
  }

  int _getMaxX() {
    final filtered = _filterDataByPeriod();
    if (filtered.isEmpty) return 12;
    int max = 0;
    for (var data in filtered) {
      if (data.ageMois > max) max = data.ageMois;
    }
    return max + 1;
  }

  double _getYInterval() {
    final range = _getMaxY() - _getMinY();
    if (range <= 5) return 0.5;
    if (range <= 20) return 2;
    return 5;
  }

  double _getXInterval() {
    final maxX = _getMaxX();
    if (maxX <= 6) return 1;
    if (maxX <= 12) return 2;
    return 3;
  }
}

// Enums et classes
enum MeasurementType { poids, taille, perimetre }
enum TimePeriod { unMois, troisMois, sixMois, unAn, tout }

class MeasurementData {
  final int ageMois;
  final double poids;
  final int taille;
  final double? perimetre;

  MeasurementData({
    required this.ageMois,
    required this.poids,
    required this.taille,
    this.perimetre,
  });
}

class PercentileData {
  final double p3;
  final double p15;
  final double p50;
  final double p85;
  final double p97;

  PercentileData({
    required this.p3,
    required this.p15,
    required this.p50,
    required this.p85,
    required this.p97,
  });
}