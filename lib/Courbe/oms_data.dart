// oms_data.dart
import 'MeasurementchatScreen.dart';

class OMSData {
  // Données OMS pour les garçons 0-24 mois (poids en kg)
  static final Map<int, PercentileData> poidsGarcon = {
    0: PercentileData(p3: 2.5, p15: 2.9, p50: 3.3, p85: 3.9, p97: 4.3),
    1: PercentileData(p3: 3.4, p15: 3.8, p50: 4.3, p85: 4.8, p97: 5.2),
    2: PercentileData(p3: 4.3, p15: 4.7, p50: 5.2, p85: 5.8, p97: 6.3),
    // ... compléter avec les données OMS
  };

  // Données OMS pour les filles
  static final Map<int, PercentileData> poidsFille = {
    0: PercentileData(p3: 2.4, p15: 2.8, p50: 3.2, p85: 3.7, p97: 4.1),
    1: PercentileData(p3: 3.2, p15: 3.6, p50: 4.2, p85: 4.7, p97: 5.1),
    2: PercentileData(p3: 4.0, p15: 4.5, p50: 5.1, p85: 5.7, p97: 6.2),
    // ... compléter
  };

  // Données pour la taille
  static final Map<int, PercentileData> tailleGarcon = {
    0: PercentileData(p3: 46.1, p15: 47.5, p50: 49.9, p85: 52.2, p97: 53.7),
    1: PercentileData(p3: 51.1, p15: 52.6, p50: 54.7, p85: 56.8, p97: 58.0),
    // ... compléter
  };
}