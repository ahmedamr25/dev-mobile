import 'package:flutter/cupertino.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:sqflite/sqflite.dart';

import 'sql_helper.dart';

class Mesures {
  static Future<Map<String, dynamic>> createMesure(
      double Poids,
      double Taille,
      double Perimetre_cranien,
      String Mesure_par,
      String Notes,
      int id_bebe, {
        DateTime? Date,
      }) async {
    final db = await SqlHelper.database;

    final data = {
      'Date': Date?.toIso8601String() ?? DateTime.now().toIso8601String(),
      'Poids': Poids,
      'Taille': Taille,
      'Perimetre_cranien': Perimetre_cranien,
      'Mesure_par': Mesure_par,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final id = await db.insert(
      'mesures',
      data,
      conflictAlgorithm: sql.ConflictAlgorithm.replace,
    );

    return {
      'id': id,
      'id_bebe': id_bebe,
    };
  }

  static Future<List<Map<String, dynamic>>> getAllMesures() async {
    final db = await SqlHelper.database;
    return db.query('mesures', orderBy: "Date DESC, id DESC");
  }

  static Future<List<Map<String, dynamic>>> getMesuresByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    return db.query(
      'mesures',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date DESC, id DESC",
    );
  }

  static Future<Map<String, dynamic>?> getMesure(int id) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'mesures',
      where: "id = ?",
      whereArgs: [id],
      limit: 1,
    );

    if (results.isNotEmpty) {
      return {
        'mesure': results.first,
        'id_bebe': results.first['id_bebe'],
      };
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> getLatestMesuresByBebe(int id_bebe, {int limit = 5}) async {
    final db = await SqlHelper.database;
    return db.query(
      'mesures',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date DESC, id DESC",
      limit: limit,
    );
  }

  static Future<Map<String, dynamic>> updateMesure(
      int id,
      double Poids,
      double Taille,
      double Perimetre_cranien,
      String Mesure_par,
      String Notes,
      int id_bebe, {
        DateTime? Date,
      }) async {
    final db = await SqlHelper.database;

    final data = {
      if (Date != null) 'Date': Date.toIso8601String(),
      'Poids': Poids,
      'Taille': Taille,
      'Perimetre_cranien': Perimetre_cranien,
      'Mesure_par': Mesure_par,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final result = await db.update(
      'mesures',
      data,
      where: "id = ?",
      whereArgs: [id],
    );

    return {
      'rows_affected': result,
      'id_bebe': id_bebe,
    };
  }

  static Future<Map<String, dynamic>> deleteMesure(int id) async {
    final db = await SqlHelper.database;
    try {
      // D'abord récupérer l'id_bebe avant suppression
      final mesure = await getMesure(id);

      if (mesure != null) {
        final id_bebe = mesure['id_bebe'];

        await db.delete(
          'mesures',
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
          'error': 'Mesure non trouvée',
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

  static Future<Map<String, dynamic>> deleteAllMesuresByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    try {
      final result = await db.delete(
        'mesures',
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

  // Méthode pour obtenir les statistiques de croissance d'un bébé
  static Future<Map<String, dynamic>> getStatistiquesBebe(int id_bebe) async {
    final db = await SqlHelper.database;

    final mesures = await db.query(
      'mesures',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date ASC",
    );

    if (mesures.isEmpty) {
      return {
        'id_bebe': id_bebe,
        'count': 0,
        'first_date': null,
        'last_date': null,
        'poids_min': null,
        'poids_max': null,
        'taille_min': null,
        'taille_max': null,
      };
    }

    double? poidsMin, poidsMax, tailleMin, tailleMax;
    DateTime? firstDate, lastDate;

    for (var mesure in mesures) {
      final poids = mesure['Poids'] as double?;
      final taille = mesure['Taille'] as double?;
      final dateStr = mesure['Date'] as String?;

      if (dateStr != null) {
        final date = DateTime.tryParse(dateStr);
        if (date != null) {
          if (firstDate == null || date.isBefore(firstDate)) firstDate = date;
          if (lastDate == null || date.isAfter(lastDate)) lastDate = date;
        }
      }

      if (poids != null) {
        poidsMin = poidsMin == null ? poids : (poidsMin < poids ? poidsMin : poids);
        poidsMax = poidsMax == null ? poids : (poidsMax > poids ? poidsMax : poids);
      }

      if (taille != null) {
        tailleMin = tailleMin == null ? taille : (tailleMin < taille ? tailleMin : taille);
        tailleMax = tailleMax == null ? taille : (tailleMax > taille ? tailleMax : taille);
      }
    }

    return {
      'id_bebe': id_bebe,
      'count': mesures.length,
      'first_date': firstDate?.toIso8601String(),
      'last_date': lastDate?.toIso8601String(),
      'poids_min': poidsMin,
      'poids_max': poidsMax,
      'poids_avg': poidsMin != null && poidsMax != null ? ((poidsMin + poidsMax) / 2) : null,
      'taille_min': tailleMin,
      'taille_max': tailleMax,
      'taille_avg': tailleMin != null && tailleMax != null ? ((tailleMin + tailleMax) / 2) : null,
    };
  }

  // Méthode pour obtenir la dernière mesure d'un bébé
  static Future<Map<String, dynamic>?> getDerniereMesure(int id_bebe) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'mesures',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date DESC, id DESC",
      limit: 1,
    );

    if (results.isNotEmpty) {
      return {
        'mesure': results.first,
        'id_bebe': id_bebe,
      };
    }
    return null;
  }

  // Méthode pour vérifier si une mesure existe pour une date donnée
  static Future<bool> mesureExistsForDate(int id_bebe, DateTime date) async {
    final db = await SqlHelper.database;
    final dateStr = date.toIso8601String().split('T')[0]; // Garder seulement la date
    final results = await db.rawQuery(
      'SELECT COUNT(*) as count FROM mesures WHERE id_bebe = ? AND DATE(Date) = DATE(?)',
      [id_bebe, dateStr],
    );

    final count = Sqflite.firstIntValue(results) ?? 0;
    return count > 0;
  }
}