import 'dart:ffi'; // À supprimer si vous n'en avez pas besoin

import 'package:flutter/cupertino.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:sqflite/sqflite.dart';

import 'sql_helper.dart';

class Bebes {
  static Future<Map<String, dynamic>> createBebe(
      String Nom,
      String Sexe,
      DateTime Date_naissance,
      double Poids_naissance,
      double Taille_naissance,
      double Perimetre_cranien,
      String Groupe_sanguin,
      String Photo,
      String Notes,
      int id_user
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Nom': Nom,
      'Sexe': Sexe,
      'Date_naissance': Date_naissance.toIso8601String(), // Convertir DateTime en String
      'Poids_naissance': Poids_naissance,
      'Taille_naissance': Taille_naissance,
      'Perimetre_cranien': Perimetre_cranien,
      'Groupe_sanguin': Groupe_sanguin,
      'Photo': Photo,
      'Notes': Notes,
      'id_user': id_user
    };

    final id = await db.insert(
        'bebes',
        data,
        conflictAlgorithm: sql.ConflictAlgorithm.replace
    );

    // Retourner à la fois l'id du bébé et l'id_user
    return {
      'id': id,
      'id_user': id_user
    };
  }

  static Future<List<Map<String, dynamic>>> getAllBebes() async {
    final db = await SqlHelper.database;
    return db.query('bebes', orderBy: "id");
  }

  static Future<List<Map<String, dynamic>>> getBebesByUser(int id_user) async {
    final db = await SqlHelper.database;
    return db.query(
        'bebes',
        where: "id_user = ?",
        whereArgs: [id_user],
        orderBy: "id"
    );
  }

  static Future<Map<String, dynamic>?> getBebe(int id) async {
    final db = await SqlHelper.database;
    final results = await db.query(
        'bebes',
        where: "id = ?",
        whereArgs: [id],
        limit: 1
    );

    if (results.isNotEmpty) {
      return {
        'bebe': results.first,
        'id_user': results.first['id_user']
      };
    }
    return null;
  }

  static Future<Map<String, dynamic>> updateBebe(
      int id,
      String Nom,
      String Sexe,
      DateTime Date_naissance,
      double Poids_naissance,
      double Taille_naissance,
      double Perimetre_cranien,
      String Groupe_sanguin,
      String Photo,
      String Notes,
      int id_user
      ) async {
    final db = await SqlHelper.database;

    final data = {
      'Nom': Nom,
      'Sexe': Sexe,
      'Date_naissance': Date_naissance.toIso8601String(),
      'Poids_naissance': Poids_naissance,
      'Taille_naissance': Taille_naissance,
      'Perimetre_cranien': Perimetre_cranien,
      'Groupe_sanguin': Groupe_sanguin,
      'Photo': Photo,
      'Notes': Notes,
      'id_user': id_user
    };

    final result = await db.update(
        'bebes',
        data,
        where: "id = ?",
        whereArgs: [id]
    );

    return {
      'rows_affected': result,
      'id_user': id_user
    };
  }

  static Future<Map<String, dynamic>> deleteBebe(int id) async {
    final db = await SqlHelper.database;
    try {
      // D'abord récupérer l'id_user avant suppression
      final bebe = await getBebe(id);

      if (bebe != null) {
        final id_user = bebe['id_user'];

        await db.delete(
            'bebes',
            where: "id = ?",
            whereArgs: [id]
        );

        return {
          'success': true,
          'deleted_id': id,
          'id_user': id_user
        };
      } else {
        return {
          'success': false,
          'error': 'Bébé non trouvé',
          'deleted_id': id
        };
      }
    } catch (err) {
      debugPrint("Error: $err");
      return {
        'success': false,
        'error': err.toString(),
        'deleted_id': id
      };
    }
  }

  // Méthode pour récupérer un bébé avec son utilisateur
  static Future<Map<String, dynamic>?> getBebeWithUser(int id) async {
    final db = await SqlHelper.database;

    final results = await db.rawQuery('''
      SELECT b.*, u.Nom_complet, u.Email, u.Telephone
      FROM bebes b
      INNER JOIN users u ON b.id_user = u.id
      WHERE b.id = ?
    ''', [id]);

    if (results.isNotEmpty) {
      return results.first;
    }
    return null;
  }

  // Méthode pour compter les bébés par utilisateur
  static Future<int> countBebesByUser(int id_user) async {
    final db = await SqlHelper.database;

    final result = await db.rawQuery(
        'SELECT COUNT(*) as count FROM bebes WHERE id_user = ?',
        [id_user]
    );

    return Sqflite.firstIntValue(result) ?? 0;
  }
}