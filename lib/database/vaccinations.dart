import 'package:flutter/cupertino.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:sqflite/sqflite.dart';

import 'sql_helper.dart';

class Vaccinations {
  static Future<Map<String, dynamic>> createVaccination(
      String Nom_vaccin,
      String Type,
      DateTime Date_prevue,
      DateTime? Date_administree,
      String Lieu,
      String Medecin,
      String Numero_lot,
      String Statut,
      String Notes,
      int id_bebe,
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Nom_vaccin': Nom_vaccin,
      'Type': Type,
      'Date_prevue': Date_prevue.toIso8601String(),
      'Date_administree': Date_administree?.toIso8601String(),
      'Lieu': Lieu,
      'Medecin': Medecin,
      'Numero_lot': Numero_lot,
      'Statut': Statut,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final id = await db.insert(
      'vaccinations',
      data,
      conflictAlgorithm: sql.ConflictAlgorithm.replace,
    );

    return {
      'id': id,
      'id_bebe': id_bebe,
    };
  }

  static Future<List<Map<String, dynamic>>> getAllVaccinations() async {
    final db = await SqlHelper.database;
    return db.query('vaccinations', orderBy: "Date_prevue ASC, id ASC");
  }

  static Future<List<Map<String, dynamic>>> getVaccinationsByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    return db.query(
      'vaccinations',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Date_prevue ASC, id ASC",
    );
  }

  static Future<Map<String, dynamic>?> getVaccination(int id) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'vaccinations',
      where: "id = ?",
      whereArgs: [id],
      limit: 1,
    );

    if (results.isNotEmpty) {
      return {
        'vaccination': results.first,
        'id_bebe': results.first['id_bebe'],
      };
    }
    return null;
  }

  static Future<List<Map<String, dynamic>>> getVaccinationsByStatus(int id_bebe, String statut) async {
    final db = await SqlHelper.database;
    return db.query(
      'vaccinations',
      where: "id_bebe = ? AND Statut = ?",
      whereArgs: [id_bebe, statut],
      orderBy: "Date_prevue ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getVaccinationsAVenir(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    return db.query(
      'vaccinations',
      where: "id_bebe = ? AND Statut = 'Prévu' AND Date_prevue >= ?",
      whereArgs: [id_bebe, today],
      orderBy: "Date_prevue ASC",
    );
  }

  static Future<List<Map<String, dynamic>>> getVaccinationsEnRetard(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    return db.query(
      'vaccinations',
      where: "id_bebe = ? AND Statut = 'Prévu' AND Date_prevue < ?",
      whereArgs: [id_bebe, today],
      orderBy: "Date_prevue ASC",
    );
  }

  static Future<Map<String, dynamic>> updateVaccination(
      int id,
      String Nom_vaccin,
      String Type,
      DateTime Date_prevue,
      DateTime? Date_administree,
      String Lieu,
      String Medecin,
      String Numero_lot,
      String Statut,
      String Notes,
      int id_bebe,
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Nom_vaccin': Nom_vaccin,
      'Type': Type,
      'Date_prevue': Date_prevue.toIso8601String(),
      'Date_administree': Date_administree?.toIso8601String(),
      'Lieu': Lieu,
      'Medecin': Medecin,
      'Numero_lot': Numero_lot,
      'Statut': Statut,
      'Notes': Notes,
      'id_bebe': id_bebe,
    };

    final result = await db.update(
      'vaccinations',
      data,
      where: "id = ?",
      whereArgs: [id],
    );

    return {
      'rows_affected': result,
      'id_bebe': id_bebe,
    };
  }

  static Future<Map<String, dynamic>> updateVaccinationStatus(int id, String statut, {DateTime? dateAdministree}) async {
    final db = await SqlHelper.database;

    final data = {
      'Statut': statut,
      if (dateAdministree != null) 'Date_administree': dateAdministree.toIso8601String(),
      if (statut == 'Fait' && dateAdministree == null) 'Date_administree': DateTime.now().toIso8601String(),
    };

    final result = await db.update(
      'vaccinations',
      data,
      where: "id = ?",
      whereArgs: [id],
    );

    // Récupérer l'id_bebe pour le retour
    final vaccination = await getVaccination(id);
    final id_bebe = vaccination?['id_bebe'];

    return {
      'rows_affected': result,
      'id_bebe': id_bebe,
    };
  }

  static Future<Map<String, dynamic>> deleteVaccination(int id) async {
    final db = await SqlHelper.database;
    try {
      // D'abord récupérer l'id_bebe avant suppression
      final vaccination = await getVaccination(id);

      if (vaccination != null) {
        final id_bebe = vaccination['id_bebe'];

        await db.delete(
          'vaccinations',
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
          'error': 'Vaccination non trouvée',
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

  static Future<Map<String, dynamic>> deleteAllVaccinationsByBebe(int id_bebe) async {
    final db = await SqlHelper.database;
    try {
      final result = await db.delete(
        'vaccinations',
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

  // Statistiques des vaccinations
  static Future<Map<String, dynamic>> getStatistiquesVaccinations(int id_bebe) async {
    final db = await SqlHelper.database;

    final allVaccinations = await getVaccinationsByBebe(id_bebe);

    int total = allVaccinations.length;
    int fait = 0;
    int prevu = 0;
    int manque = 0;
    int annule = 0;
    int obligatoire = 0;
    int recommande = 0;

    for (var vacc in allVaccinations) {
      final statut = vacc['Statut'] as String?;
      final type = vacc['Type'] as String?;

      if (statut == 'Fait') fait++;
      if (statut == 'Prévu') prevu++;
      if (statut == 'Manqué') manque++;
      if (statut == 'Annulé') annule++;

      if (type == 'Obligatoire') obligatoire++;
      if (type == 'Recommandé') recommande++;
    }

    return {
      'id_bebe': id_bebe,
      'total': total,
      'fait': fait,
      'prevu': prevu,
      'manque': manque,
      'annule': annule,
      'obligatoire': obligatoire,
      'recommandé': recommande,
      'pourcentage_fait': total > 0 ? ((fait / total) * 100).toStringAsFixed(1) : '0.0',
      'pourcentage_obligatoire_fait': obligatoire > 0 ? ((fait / obligatoire) * 100).toStringAsFixed(1) : '0.0',
    };
  }

  // Prochaines vaccinations (dans les 30 prochains jours)
  static Future<List<Map<String, dynamic>>> getProchainesVaccinations(int id_bebe, {int jours = 30}) async {
    final db = await SqlHelper.database;
    final today = DateTime.now();
    final futureDate = today.add(Duration(days: jours)).toIso8601String().split('T')[0];
    final todayStr = today.toIso8601String().split('T')[0];

    return db.query(
      'vaccinations',
      where: "id_bebe = ? AND Statut = 'Prévu' AND Date_prevue BETWEEN ? AND ?",
      whereArgs: [id_bebe, todayStr, futureDate],
      orderBy: "Date_prevue ASC",
    );
  }

  // Vaccinations manquées
  static Future<List<Map<String, dynamic>>> getVaccinationsManquees(int id_bebe) async {
    final db = await SqlHelper.database;
    final today = DateTime.now().toIso8601String().split('T')[0];

    return db.query(
      'vaccinations',
      where: "id_bebe = ? AND (Statut = 'Manqué' OR (Statut = 'Prévu' AND Date_prevue < ?))",
      whereArgs: [id_bebe, today],
      orderBy: "Date_prevue ASC",
    );
  }

  // Vaccinations par type
  static Future<Map<String, List<Map<String, dynamic>>>> getVaccinationsParType(int id_bebe) async {
    final db = await SqlHelper.database;

    final vaccins = await db.query(
      'vaccinations',
      where: "id_bebe = ?",
      whereArgs: [id_bebe],
      orderBy: "Nom_vaccin ASC, Date_prevue ASC",
    );

    final Map<String, List<Map<String, dynamic>>> result = {};

    for (var vaccin in vaccins) {
      final nom = vaccin['Nom_vaccin'] as String? ?? 'Inconnu';
      if (!result.containsKey(nom)) {
        result[nom] = [];
      }
      result[nom]!.add(vaccin);
    }

    return result;
  }

  // Vérifier si un vaccin spécifique a été administré
  static Future<bool> vaccinAdministre(int id_bebe, String nomVaccin) async {
    final db = await SqlHelper.database;

    final results = await db.query(
      'vaccinations',
      where: "id_bebe = ? AND Nom_vaccin = ? AND Statut = 'Fait'",
      whereArgs: [id_bebe, nomVaccin],
      limit: 1,
    );

    return results.isNotEmpty;
  }

  // Obtenir le calendrier vaccinal complet
  static Future<List<Map<String, dynamic>>> getCalendrierVaccinal(int id_bebe) async {
    final db = await SqlHelper.database;

    return db.rawQuery('''
      SELECT 
        v.*,
        b.Nom as bebe_nom,
        b.Date_naissance
      FROM vaccinations v
      INNER JOIN bebes b ON v.id_bebe = b.id
      WHERE v.id_bebe = ?
      ORDER BY 
        CASE Statut 
          WHEN 'Prévu' THEN 1
          WHEN 'Fait' THEN 2
          WHEN 'Manqué' THEN 3
          ELSE 4
        END,
        v.Date_prevue ASC
    ''', [id_bebe]);
  }
}