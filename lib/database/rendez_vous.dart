import 'package:flutter/cupertino.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:sqflite/sqflite.dart';

import 'sql_helper.dart';

class RendezVous {
  static Future<Map<String, dynamic>> createRendezVous(
      DateTime Date,
      String Heure,
      String? Nom_medecin,
      String Specialite,
      String? Lieu,
      String? Motif,
      String? Notes,
      int id_bebe,
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Date': Date.toIso8601String(),
      'Heure': Heure,
      'Nom_medecin': Nom_medecin,
      'Specialite': Specialite,
      'Lieu': Lieu,
      'Motif': Motif,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final id = await db.insert(
      'rendez_vous',
      data,
      conflictAlgorithm: sql.ConflictAlgorithm.replace,
    );

    return {
      'id': id,
      'id_bebe': id_bebe,
    };
  }

  static Future<List<Map<String, dynamic>>> getAllRendezVous() async {
    final db = await SqlHelper.database;
    return db.query(
      'rendez_vous',
      orderBy: "Date ASC, Heure ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getRendezVousByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    return db.query(
      'rendez_vous',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date ASC, Heure ASC",
    );
  }

  static Future<Map<String, dynamic>?> getRendezVous(int id) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'rendez_vous',
      where: "id = ?",
      whereArgs: [id],
      limit: 1,
    );

    if (results.isNotEmpty) {
      return {
        'rendez_vous': results.first,
        'id_bebe': results.first['id_bebe'],
      };
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> getRendezVousByDate(int id_bebe, DateTime date) async {
    final db = await SqlHelper.database;
    final dateStr = date.toIso8601String().split('T')[0];

    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Date = ?",
      whereArgs: [id_bebe, dateStr],
      orderBy: "Heure ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getRendezVousAVenir(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Date >= ?",
      whereArgs: [id_bebe, today],
      orderBy: "Date ASC, Heure ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getRendezVousPasse(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Date < ?",
      whereArgs: [id_bebe, today],
      orderBy: "Date DESC, Heure DESC",
    );
  }

  static Future<List<Map<String, dynamic>>> getRendezVousAujourdhui(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Date = ?",
      whereArgs: [id_bebe, today],
      orderBy: "Heure ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getRendezVousBySpecialite(int id_bebe, String specialite) async {
    final db = await SqlHelper.database;
    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Specialite = ?",
      whereArgs: [id_bebe, specialite],
      orderBy: "Date ASC, Heure ASC",
    );
  }

  static Future<Map<String, dynamic>> updateRendezVous(
      int id,
      DateTime Date,
      String Heure,
      String? Nom_medecin,
      String Specialite,
      String? Lieu,
      String? Motif,
      String? Notes,
      int id_bebe,
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Date': Date.toIso8601String(),
      'Heure': Heure,
      'Nom_medecin': Nom_medecin,
      'Specialite': Specialite,
      'Lieu': Lieu,
      'Motif': Motif,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final result = await db.update(
      'rendez_vous',
      data,
      where: "id = ?",
      whereArgs: [id],
    );

    return {
      'rows_affected': result,
      'id_bebe': id_bebe,
    };
  }

  static Future<Map<String, dynamic>> deleteRendezVous(int id) async {
    final db = await SqlHelper.database;
    try {
      // D'abord récupérer l'id_bebe avant suppression
      final rendezVous = await getRendezVous(id);

      if (rendezVous != null) {
        final id_bebe = rendezVous['id_bebe'];

        await db.delete(
          'rendez_vous',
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
          'error': 'Rendez-vous non trouvé',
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

  static Future<Map<String, dynamic>> deleteAllRendezVousByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    try {
      final result = await db.delete(
        'rendez_vous',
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

  // Statistiques des rendez-vous
  static Future<Map<String, dynamic>> getStatistiquesRendezVous(int id_bebe) async {
    final db = await SqlHelper.database;

    final allRendezVous = await getRendezVousByBebe(id_bebe);
    final aVenir = await getRendezVousAVenir(id_bebe);
    final passes = await getRendezVousPasse(id_bebe);
    final aujourdhui = await getRendezVousAujourdhui(id_bebe);

    // Compter par spécialité
    Map<String, int> specialiteCount = {};
    for (var rdv in allRendezVous) {
      final specialite = rdv['Specialite'] as String? ?? 'Autre';
      specialiteCount[specialite] = (specialiteCount[specialite] ?? 0) + 1;
    }

    return {
      'id_bebe': id_bebe,
      'total': allRendezVous.length,
      'a_venir': aVenir.length,
      'passes': passes.length,
      'aujourdhui': aujourdhui.length,
      'par_specialite': specialiteCount,
      'prochain_rdv': aVenir.isNotEmpty ? aVenir.first : null,
      'dernier_rdv': passes.isNotEmpty ? passes.first : null,
    };
  }

  // Prochains rendez-vous (dans les 7 prochains jours)
  static Future<List<Map<String, dynamic>>> getProchainsRendezVous(int id_bebe, {int jours = 7}) async {
    final db = await SqlHelper.database;
    final today = DateTime.now();
    final futureDate = today.add(Duration(days: jours)).toIso8601String().split('T')[0];
    final todayStr = today.toIso8601String().split('T')[0];

    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Date BETWEEN ? AND ?",
      whereArgs: [id_bebe, todayStr, futureDate],
      orderBy: "Date ASC, Heure ASC",
    );
  }

  // Rendez-vous par mois
  static Future<Map<String, List<Map<String, dynamic>>>> getRendezVousParMois(int id_bebe, int annee) async {
    final db = await SqlHelper.database;

    final allRendezVous = await db.query(
      'rendez_vous',
      where: "id_bebe = ? AND strftime('%Y', Date) = ?",
      whereArgs: [id_bebe, annee.toString()],
      orderBy: "Date ASC, Heure ASC",
    );

    final Map<String, List<Map<String, dynamic>>> result = {};

    for (var rdv in allRendezVous) {
      final dateStr = rdv['Date'] as String?;
      if (dateStr != null) {
        final date = DateTime.tryParse(dateStr);
        if (date != null) {
          final moisKey = '${date.year}-${date.month.toString().padLeft(2, '0')}';
          if (!result.containsKey(moisKey)) {
            result[moisKey] = [];
          }
          result[moisKey]!.add(rdv);
        }
      }
    }

    return result;
  }

  // Rendez-vous urgents (demain)
  static Future<List<Map<String, dynamic>>> getRendezVousDemain(int id_bebe) async {
    final db = await SqlHelper.database;
    final demain = DateTime.now().add(Duration(days: 1)).toIso8601String().split('T')[0];

    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Date = ?",
      whereArgs: [id_bebe, demain],
      orderBy: "Heure ASC",
    );
  }

  // Rechercher des rendez-vous par motif ou médecin
  static Future<List<Map<String, dynamic>>> searchRendezVous(int id_bebe, String query) async {
    final db = await SqlHelper.database;

    return db.query(
      'rendez_vous',
      where: "id_bebe = ? AND (Motif LIKE ? OR Nom_medecin LIKE ? OR Lieu LIKE ? OR Notes LIKE ?)",
      whereArgs: [id_bebe, '%$query%', '%$query%', '%$query%', '%$query%'],
      orderBy: "Date DESC, Heure DESC",
    );
  }

  // Rendez-vous avec information du bébé
  static Future<List<Map<String, dynamic>>> getRendezVousAvecBebeInfo(int id_bebe) async {
    final db = await SqlHelper.database;

    return db.rawQuery('''
      SELECT 
        r.*,
        b.Nom as bebe_nom,
        b.Date_naissance,
        b.Sexe
      FROM rendez_vous r
      INNER JOIN bebes b ON r.id_bebe = b.id
      WHERE r.id_bebe = ?
      ORDER BY r.Date ASC, r.Heure ASC
    ''', [id_bebe]);
  }

  // Vérifier les conflits d'horaire
  static Future<bool> hasConflitHoraire(int id_bebe, DateTime date, String heure, {int? excludeId}) async {
    final db = await SqlHelper.database;
    final dateStr = date.toIso8601String().split('T')[0];

    String whereClause = "id_bebe = ? AND Date = ? AND Heure = ?";
    List<dynamic> whereArgs = [id_bebe, dateStr, heure];

    if (excludeId != null) {
      whereClause += " AND id != ?";
      whereArgs.add(excludeId);
    }

    final results = await db.query(
      'rendez_vous',
      where: whereClause,
      whereArgs: whereArgs,
      limit: 1,
    );

    return results.isNotEmpty;
  }

  // Prochain rendez-vous disponible (pour rappel)
  static Future<Map<String, dynamic>?> getProchainRendezVous(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    final results = await db.query(
      'rendez_vous',
      where: "id_bebe = ? AND Date >= ?",
      whereArgs: [id_bebe, today],
      orderBy: "Date ASC, Heure ASC",
      limit: 1,
    );

    if (results.isNotEmpty) {
      return {
        'rendez_vous': results.first,
        'id_bebe': id_bebe,
      };
    }
    return null;
  }
}