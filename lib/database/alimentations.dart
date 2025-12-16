import 'package:flutter/cupertino.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:sqflite/sqflite.dart';

import 'sql_helper.dart';

class Alimentations {
  static Future<Map<String, dynamic>> createAlimentation(
      DateTime Date,
      String Heure,
      String Type,
      String? Nom_aliment,
      String? Quantite,
      String Reaction,
      String? Notes,
      int id_bebe,
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Date': Date.toIso8601String(),
      'Heure': Heure,
      'Type': Type,
      'Nom_aliment': Nom_aliment,
      'Quantite': Quantite,
      'Reaction': Reaction,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final id = await db.insert(
      'alimentations',
      data,
      conflictAlgorithm: sql.ConflictAlgorithm.replace,
    );

    return {
      'id': id,
      'id_bebe': id_bebe,
    };
  }

  static Future<List<Map<String, dynamic>>> getAllAlimentations() async {
    final db = await SqlHelper.database;
    return db.query(
      'alimentations',
      orderBy: "Date DESC, Heure DESC",
    );
  }

  static Future<List<Map<String, dynamic>>> getAlimentationsByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    return db.query(
      'alimentations',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date DESC, Heure DESC",
    );
  }

  static Future<Map<String, dynamic>?> getAlimentation(int id) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'alimentations',
      where: "id = ?",
      whereArgs: [id],
      limit: 1,
    );

    if (results.isNotEmpty) {
      return {
        'alimentation': results.first,
        'id_bebe': results.first['id_bebe'],
      };
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> getAlimentationsByDate(int id_bebe, DateTime date) async {
    final db = await SqlHelper.database;
    final dateStr = date.toIso8601String().split('T')[0];

    return db.query(
      'alimentations',
      where: "id_bebe = ? AND Date = ?",
      whereArgs: [id_bebe, dateStr],
      orderBy: "Heure ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getAlimentationsByType(int id_bebe, String type) async {
    final db = await SqlHelper.database;
    return db.query(
      'alimentations',
      where: "id_bebe = ? AND Type = ?",
      whereArgs: [id_bebe, type],
      orderBy: "Date DESC, Heure DESC",
    );
  }

  static Future<List<Map<String, dynamic>>> getAlimentationsAujourdhui(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    return db.query(
      'alimentations',
      where: "id_bebe = ? AND Date = ?",
      whereArgs: [id_bebe, today],
      orderBy: "Heure ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getAlimentationsByReaction(int id_bebe, String reaction) async {
    final db = await SqlHelper.database;
    return db.query(
      'alimentations',
      where: "id_bebe = ? AND Reaction = ?",
      whereArgs: [id_bebe, reaction],
      orderBy: "Date DESC, Heure DESC",
    );
  }

  static Future<Map<String, dynamic>> updateAlimentation(
      int id,
      DateTime Date,
      String Heure,
      String Type,
      String? Nom_aliment,
      String? Quantite,
      String Reaction,
      String? Notes,
      int id_bebe,
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Date': Date.toIso8601String(),
      'Heure': Heure,
      'Type': Type,
      'Nom_aliment': Nom_aliment,
      'Quantite': Quantite,
      'Reaction': Reaction,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final result = await db.update(
      'alimentations',
      data,
      where: "id = ?",
      whereArgs: [id],
    );

    return {
      'rows_affected': result,
      'id_bebe': id_bebe,
    };
  }

  static Future<Map<String, dynamic>> deleteAlimentation(int id) async {
    final db = await SqlHelper.database;
    try {
      // D'abord récupérer l'id_bebe avant suppression
      final alimentation = await getAlimentation(id);

      if (alimentation != null) {
        final id_bebe = alimentation['id_bebe'];

        await db.delete(
          'alimentations',
          where: "id = ?",
          whereArgs: [id],
        );

        return {
          'success': true,
          'deleted_id': id,
          'id_bebe': id_bebe,
        };
      } else {
        return {
          'success': false,
          'error': 'Alimentation non trouvée',
          'deleted_id': id,
        };
      }
    } catch (err) {
      debugPrint("Error: $err");
      return {
        'success': false,
        'error': err.toString(),
        'deleted_id': id,
      };
    }
  }

  static Future<Map<String, dynamic>> deleteAllAlimentationsByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    try {
      final result = await db.delete(
        'alimentations',
        where: "id_bebe = ?",
        whereArgs: [id_bebe],
      );

      return {
        'success': true,
        'rows_deleted': result,
        'id_bebe': id_bebe,
      };
    } catch (err) {
      debugPrint("Error: $err");
      return {
        'success': false,
        'error': err.toString(),
        'id_bebe': id_bebe,
      };
    }
  }

  // Statistiques des alimentations
  static Future<Map<String, dynamic>> getStatistiquesAlimentations(int id_bebe, DateTime? startDate, DateTime? endDate) async {
    final db = await SqlHelper.database;

    String whereClause = "id_bebe = ?";
    List<dynamic> whereArgs = [id_bebe];

    if (startDate != null && endDate != null) {
      whereClause += " AND Date BETWEEN ? AND ?";
      whereArgs.add(startDate.toIso8601String().split('T')[0]);
      whereArgs.add(endDate.toIso8601String().split('T')[0]);
    } else if (startDate != null) {
      whereClause += " AND Date >= ?";
      whereArgs.add(startDate.toIso8601String().split('T')[0]);
    } else if (endDate != null) {
      whereClause += " AND Date <= ?";
      whereArgs.add(endDate.toIso8601String().split('T')[0]);
    }

    final alimentations = await db.query(
      'alimentations',
      where: whereClause,
      whereArgs: whereArgs,
      orderBy: "Date ASC, Heure ASC",
    );

    int total = alimentations.length;
    Map<String, int> typeCount = {};
    Map<String, int> reactionCount = {};
    Map<String, int> dateCount = {};

    for (var alimentation in alimentations) {
      final type = alimentation['Type'] as String? ?? 'Inconnu';
      final reaction = alimentation['Reaction'] as String? ?? 'Neutre';
      final date = alimentation['Date'] as String?;

      typeCount[type] = (typeCount[type] ?? 0) + 1;
      reactionCount[reaction] = (reactionCount[reaction] ?? 0) + 1;

      if (date != null) {
        dateCount[date] = (dateCount[date] ?? 0) + 1;
      }
    }

    return {
      'id_bebe': id_bebe,
      'total': total,
      'par_type': typeCount,
      'par_reaction': reactionCount,
      'par_date': dateCount,
      'pourcentage_bonne': total > 0 ? ((reactionCount['Bonne'] ?? 0) / total * 100).toStringAsFixed(1) : '0.0',
      'pourcentage_refuse': total > 0 ? ((reactionCount['Refusé'] ?? 0) / total * 100).toStringAsFixed(1) : '0.0',
      'periode': {
        'start': startDate?.toIso8601String(),
        'end': endDate?.toIso8601String(),
      },
    };
  }

  // Résumé des alimentations pour aujourd'hui
  static Future<Map<String, dynamic>> getResumeAujourdhui(int id_bebe) async {
    try {
      final db = await SqlHelper.database;
      final today = DateTime.now().toIso8601String().split('T')[0];

      final alimentations = await getAlimentationsAujourdhui(id_bebe);

      int total = alimentations.length;
      Map<String, int> typeCount = {};
      Map<String, int> reactionCount = {};
      double quantiteTotale = 0.0;

      for (var alimentation in alimentations) {
        final type = alimentation['Type'] as String? ?? 'Inconnu';
        final reaction = alimentation['Reaction'] as String? ?? 'Neutre';
        final quantiteStr = alimentation['Quantite'] as String?;

        // Compter les types
        typeCount.update(type, (value) => value + 1, ifAbsent: () => 1);

        // Compter les réactions
        reactionCount.update(reaction, (value) => value + 1, ifAbsent: () => 1);

        // Calculer la quantité totale
        if (quantiteStr != null && quantiteStr.isNotEmpty) {
          // Extraire les nombres (supporte les décimales)
          final regex = RegExp(r'(\d+([.,]\d+)?)');
          final match = regex.firstMatch(quantiteStr);

          if (match != null) {
            // Remplacer la virgule par un point pour le parsing
            final nombreStr = match.group(0)!.replaceAll(',', '.');
            final valeur = double.tryParse(nombreStr);

            if (valeur != null) {
              quantiteTotale += valeur;
            }
          }
        }
      }

      return {
        'id_bebe': id_bebe,
        'date': today,
        'total': total,
        'par_type': typeCount,
        'par_reaction': reactionCount,
        'quantite_totale': quantiteTotale,
        'quantite_moyenne': total > 0 ? quantiteTotale / total : 0,
        'derniere_alimentation': alimentations.isNotEmpty ? alimentations.last : null,
        'premiere_alimentation': alimentations.isNotEmpty ? alimentations.first : null,
      };
    } catch (err) {
      debugPrint("Erreur dans getResumeAujourdhui: $err");
      return {
        'id_bebe': id_bebe,
        'date': DateTime.now().toIso8601String().split('T')[0],
        'total': 0,
        'par_type': {},
        'par_reaction': {},
        'quantite_totale': 0,
        'error': err.toString(),
      };
    }
  }

  // Alimentations fréquentes
  static Future<List<Map<String, dynamic>>> getAlimentsFrequents(int id_bebe, {int limit = 5}) async {
    final db = await SqlHelper.database;

    return db.rawQuery('''
      SELECT 
        Nom_aliment,
        COUNT(*) as frequence,
        Type,
        AVG(CASE WHEN Reaction = 'Bonne' THEN 1 ELSE 0 END) as taux_succes
      FROM alimentations 
      WHERE id_bebe = ? AND Nom_aliment IS NOT NULL AND Nom_aliment != ''
      GROUP BY Nom_aliment 
      ORDER BY frequence DESC
      LIMIT ?
    ''', [id_bebe, limit]);
  }

  // Historique des réactions par aliment
  static Future<List<Map<String, dynamic>>> getHistoriqueReactions(int id_bebe, String nomAliment) async {
    final db = await SqlHelper.database;

    return db.query(
      'alimentations',
      where: "id_bebe = ? AND Nom_aliment = ?",
      whereArgs: [id_bebe, nomAliment],
      orderBy: "Date DESC, Heure DESC",
    );
  }

  // Prochain repas suggéré (basé sur l'horaire moyen)
  static Future<Map<String, dynamic>?> getProchainRepasSuggere(int id_bebe) async {
    final db = await SqlHelper.database;

    // Calculer l'heure moyenne des repas
    final result = await db.rawQuery('''
      SELECT 
        AVG(CAST(strftime('%H', Heure) AS INTEGER) * 60 + CAST(strftime('%M', Heure) AS INTEGER)) as minute_moyenne
      FROM alimentations 
      WHERE id_bebe = ? AND Date = date('now')
    ''', [id_bebe]);

    if (result.isNotEmpty && result.first['minute_moyenne'] != null) {
      final minutes = (result.first['minute_moyenne'] as num).toInt();
      final heure = minutes ~/ 60;
      final minute = minutes % 60;

      final prochaineHeure = DateTime.now();
      final prochaineHeureStr = '${prochaineHeure.hour.toString().padLeft(2, '0')}:${prochaineHeure.minute.toString().padLeft(2, '0')}';

      return {
        'heure_suggeree': '$heure:${minute.toString().padLeft(2, '0')}',
        'heure_actuelle': prochaineHeureStr,
        'difference_minutes': (heure * 60 + minute) - (prochaineHeure.hour * 60 + prochaineHeure.minute),
      };
    }

    return null;
  }

  // Alimentations par période de la journée
  static Future<Map<String, List<Map<String, dynamic>>>> getAlimentationsParPeriode(int id_bebe, DateTime date) async {
    final db = await SqlHelper.database;
    final dateStr = date.toIso8601String().split('T')[0];

    final alimentations = await getAlimentationsByDate(id_bebe, date);

    final Map<String, List<Map<String, dynamic>>> periodes = {
      'matin': [], // 6h-12h
      'apres_midi': [], // 12h-18h
      'soir': [], // 18h-22h
      'nuit': [], // 22h-6h
    };

    for (var alimentation in alimentations) {
      final heureStr = alimentation['Heure'] as String?;
      if (heureStr != null) {
        final parts = heureStr.split(':');
        if (parts.length >= 2) {
          final heure = int.tryParse(parts[0]) ?? 0;

          if (heure >= 6 && heure < 12) {
            periodes['matin']!.add(alimentation);
          } else if (heure >= 12 && heure < 18) {
            periodes['apres_midi']!.add(alimentation);
          } else if (heure >= 18 && heure < 22) {
            periodes['soir']!.add(alimentation);
          } else {
            periodes['nuit']!.add(alimentation);
          }
        }
      }
    }

    return periodes;
  }

  // Recherche d'alimentations
  static Future<List<Map<String, dynamic>>> searchAlimentations(int id_bebe, String query) async {
    final db = await SqlHelper.database;

    return db.query(
      'alimentations',
      where: "id_bebe = ? AND (Nom_aliment LIKE ? OR Notes LIKE ? OR Quantite LIKE ?)",
      whereArgs: [id_bebe, '%$query%', '%$query%', '%$query%'],
      orderBy: "Date DESC, Heure DESC",
    );
  }

  // Alimentations avec information du bébé
  static Future<List<Map<String, dynamic>>> getAlimentationsAvecBebeInfo(int id_bebe) async {
    final db = await SqlHelper.database;

    return db.rawQuery('''
      SELECT 
        a.*,
        b.Nom as bebe_nom,
        b.Date_naissance,
        b.Sexe
      FROM alimentations a
      INNER JOIN bebes b ON a.id_bebe = b.id
      WHERE a.id_bebe = ?
      ORDER BY a.Date DESC, a.Heure DESC
    ''', [id_bebe]);
  }

  // Vérifier si un aliment a déjà causé une réaction allergique
  static Future<bool> hasAllergie(int id_bebe, String nomAliment) async {
    final db = await SqlHelper.database;

    final results = await db.query(
      'alimentations',
      where: "id_bebe = ? AND Nom_aliment = ? AND Reaction = 'Allergique'",
      whereArgs: [id_bebe, nomAliment],
      limit: 1,
    );

    return results.isNotEmpty;
  }

  // Dernière alimentation
  static Future<Map<String, dynamic>?> getDerniereAlimentation(int id_bebe) async {
    final db = await SqlHelper.database;

    final results = await db.query(
      'alimentations',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date DESC, Heure DESC",
      limit: 1,
    );

    if (results.isNotEmpty) {
      return {
        'alimentation': results.first,
        'id_bebe': id_bebe,
      };
    }
    return null;
  }
}