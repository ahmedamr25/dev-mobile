import 'package:flutter/cupertino.dart';
import 'package:sqflite/sqflite.dart' as sql;
import 'package:sqflite/sqflite.dart';
import 'package:crypto/crypto.dart';
import 'dart:convert';

import 'sql_helper.dart';

class Users {
  // Hash du mot de passe pour la sécurité
  static String _hashPassword(String password) {
    var bytes = utf8.encode(password);
    var digest = sha256.convert(bytes);
    return digest.toString();
  }

  // Créer un nouvel utilisateur
  static Future<Map<String, dynamic>> createUser(
      String Email,
      String Mot_de_passe,
      String Nom_complet,
      String? Telephone,
      ) async {
    final db = await SqlHelper.database;

    // Vérifier si l'email existe déjà
    final existingUser = await getUserByEmail(Email);
    if (existingUser != null) {
      return {
        'success': false,
        'error': 'Email déjà utilisé',
        'id': -1,
      };
    }

    // Hasher le mot de passe
    final hashedPassword = _hashPassword(Mot_de_passe);

    final data = {
      'Email': Email.toLowerCase().trim(),
      'Mot_de_passe': hashedPassword,
      'Nom_complet': Nom_complet,
      'Telephone': Telephone,
    };

    try {
      final id = await db.insert(
        'users',
        data,
        conflictAlgorithm: sql.ConflictAlgorithm.replace,
      );

      return {
        'success': true,
        'id': id,
        'user': {
          'id': id,
          'Email': Email,
          'Nom_complet': Nom_complet,
          'Telephone': Telephone,
        },
      };
    } catch (err) {
      debugPrint("Error creating user: $err");
      return {
        'success': false,
        'error': err.toString(),
        'id': -1,
      };
    }
  }

  // Authentifier un utilisateur
  // Authentifier un utilisateur - Version corrigée
  static Future<Map<String, dynamic>> authenticateUser(
      String Email,
      String Mot_de_passe,
      ) async {
    try {
      debugPrint('🔐 Tentative de connexion pour: $Email');

      // Vérifier que la base de données est bien initialisée
      if (!await SqlHelper.isDatabaseOpen()) {
        debugPrint('Base de données fermée, réinitialisation...');
        // Réinitialiser la connexion
        final db = await SqlHelper.database;
      }

      final db = await SqlHelper.database;

      debugPrint('Vérification de l\'utilisateur dans la base de données...');

      final results = await db.query(
        'users',
        where: "Email = ?",
        whereArgs: [Email.toLowerCase().trim()],
        limit: 1,
      );

      debugPrint('Résultats de la requête: ${results.length}');

      if (results.isEmpty) {
        return {
          'success': false,
          'error': 'Email ou mot de passe incorrect',
        };
      }

      final user = results.first;
      debugPrint('Utilisateur trouvé: ${user['Email']}');

      final hashedPassword = _hashPassword(Mot_de_passe);
      final storedPassword = user['Mot_de_passe'] as String?;

      if (hashedPassword != storedPassword) {
        return {
          'success': false,
          'error': 'Email ou mot de passe incorrect',
        };
      }

      debugPrint("✅ Connexion réussie pour: ${user['Email']}");

      return {
        'success': true,
        'user': {
          'id': user['id'],
          'Email': user['Email'],
          'Nom_complet': user['Nom_complet'],
          'Telephone': user['Telephone'],
        },
      };
    } catch (err) {
      debugPrint("❌ Erreur lors de l'authentification: $err");

      // Si c'est une erreur de base de données fermée, réessayer
      if (err.toString().contains('database_closed')) {
        debugPrint('Tentative de réouverture de la base de données...');
        try {
          // Fermer et rouvrir
          await SqlHelper.closeDatabase();
          // Petite pause
          await Future.delayed(Duration(milliseconds: 100));
          return await authenticateUser(Email, Mot_de_passe);
        } catch (retryErr) {
          return {
            'success': false,
            'error': 'Problème de connexion à la base de données. Veuillez réessayer.',
          };
        }
      }

      return {
        'success': false,
        'error': 'Erreur lors de l\'authentification: ${err.toString()}',
      };
    }
  }

  // Obtenir tous les utilisateurs
  static Future<List<Map<String, dynamic>>> getAllUsers() async {
    final db = await SqlHelper.database;
    return db.query('users', orderBy: "Nom_complet ASC");
  }

  // Obtenir un utilisateur par ID
  static Future<Map<String, dynamic>?> getUser(int id) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'users',
      where: "id = ?",
      whereArgs: [id],
      limit: 1,
    );

    if (results.isNotEmpty) {
      final user = results.first;
      return {
        'id': user['id'],
        'Email': user['Email'],
        'Nom_complet': user['Nom_complet'],
        'Telephone': user['Telephone'],
      };
    }
    return null;
  }

  // Obtenir un utilisateur par email
  static Future<Map<String, dynamic>?> getUserByEmail(String email) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'users',
      where: "Email = ?",
      whereArgs: [email.toLowerCase().trim()],
      limit: 1,
    );

    if (results.isNotEmpty) {
      final user = results.first;
      return {
        'id': user['id'],
        'Email': user['Email'],
        'Nom_complet': user['Nom_complet'],
        'Telephone': user['Telephone'],
      };
    }
    return null;
  }

  // Mettre à jour un utilisateur
  static Future<Map<String, dynamic>> updateUser(
      int id,
      String? Email,
      String? Mot_de_passe,
      String? Nom_complet,
      String? Telephone,
      ) async {
    final db = await SqlHelper.database;

    final data = {
      if (Email != null) 'Email': Email.toLowerCase().trim(),
      if (Mot_de_passe != null) 'Mot_de_passe': _hashPassword(Mot_de_passe),
      if (Nom_complet != null) 'Nom_complet': Nom_complet,
      if (Telephone != null) 'Telephone': Telephone,
    };

    // Si l'email est modifié, vérifier qu'il n'est pas déjà utilisé
    if (Email != null) {
      final existingUser = await getUserByEmail(Email);
      if (existingUser != null && existingUser['id'] != id) {
        return {
          'success': false,
          'error': 'Email déjà utilisé',
          'rows_affected': 0,
        };
      }
    }

    try {
      final result = await db.update(
        'users',
        data,
        where: "id = ?",
        whereArgs: [id],
      );

      if (result > 0) {
        // Récupérer l'utilisateur mis à jour
        final updatedUser = await getUser(id);
        return {
          'success': true,
          'rows_affected': result,
          'user': updatedUser,
        };
      }

      return {
        'success': false,
        'error': 'Utilisateur non trouvé',
        'rows_affected': 0,
      };
    } catch (err) {
      debugPrint("Error updating user: $err");
      return {
        'success': false,
        'error': err.toString(),
        'rows_affected': 0,
      };
    }
  }

  // Changer le mot de passe
  static Future<Map<String, dynamic>> changePassword(
      int id,
      String ancienMotDePasse,
      String nouveauMotDePasse,
      ) async {
    final db = await SqlHelper.database;

    try {
      // Vérifier l'ancien mot de passe
      final user = await getUser(id);
      if (user == null) {
        return {
          'success': false,
          'error': 'Utilisateur non trouvé',
        };
      }

      // Pour vérifier, on a besoin du mot de passe hashé stocké
      final results = await db.query(
        'users',
        columns: ['Mot_de_passe'],
        where: "id = ?",
        whereArgs: [id],
        limit: 1,
      );

      if (results.isEmpty) {
        return {
          'success': false,
          'error': 'Utilisateur non trouvé',
        };
      }

      final storedHashedPassword = results.first['Mot_de_passe'] as String;
      final hashedAncienPassword = _hashPassword(ancienMotDePasse);

      if (hashedAncienPassword != storedHashedPassword) {
        return {
          'success': false,
          'error': 'Ancien mot de passe incorrect',
        };
      }

      // Mettre à jour avec le nouveau mot de passe hashé
      final hashedNouveauPassword = _hashPassword(nouveauMotDePasse);
      final result = await db.update(
        'users',
        {'Mot_de_passe': hashedNouveauPassword},
        where: "id = ?",
        whereArgs: [id],
      );

      return {
        'success': result > 0,
        'rows_affected': result,
      };
    } catch (err) {
      debugPrint("Error changing password: $err");
      return {
        'success': false,
        'error': err.toString(),
      };
    }
  }

  // Supprimer un utilisateur
  static Future<Map<String, dynamic>> deleteUser(int id) async {
    final db = await SqlHelper.database;
    try {
      // D'abord récupérer les informations de l'utilisateur
      final user = await getUser(id);

      if (user == null) {
        return {
          'success': false,
          'error': 'Utilisateur non trouvé',
          'deleted_id': id,
        };
      }

      // Supprimer l'utilisateur (les données liées seront supprimées par CASCADE)
      final result = await db.delete(
        'users',
        where: "id = ?",
        whereArgs: [id],
      );

      if (result > 0) {
        return {
          'success': true,
          'deleted_id': id,
          'user': user,
        };
      }

      return {
        'success': false,
        'error': 'Échec de la suppression',
        'deleted_id': id,
      };
    } catch (err) {
      debugPrint("Error deleting user: $err");
      return {
        'success': false,
        'error': err.toString(),
        'deleted_id': id,
      };
    }
  }

  // Vérifier si un email existe
  static Future<bool> emailExists(String email) async {
    final db = await SqlHelper.database;
    final results = await db.query(
      'users',
      where: "Email = ?",
      whereArgs: [email.toLowerCase().trim()],
      limit: 1,
    );
    return results.isNotEmpty;
  }

  // Rechercher des utilisateurs
  static Future<List<Map<String, dynamic>>> searchUsers(String query) async {
    final db = await SqlHelper.database;
    return db.query(
      'users',
      where: "Nom_complet LIKE ? OR Email LIKE ? OR Telephone LIKE ?",
      whereArgs: ['%$query%', '%$query%', '%$query%'],
      orderBy: "Nom_complet ASC",
    );
  }

  // Compter le nombre d'utilisateurs
  static Future<int> countUsers() async {
    final db = await SqlHelper.database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM users');
    return Sqflite.firstIntValue(result) ?? 0;
  }

  // Mettre à jour le profil (sans mot de passe)
  static Future<Map<String, dynamic>> updateProfile(
      int id,
      String Nom_complet,
      String Telephone,
      ) async {
    return await updateUser(id, null, null, Nom_complet, Telephone);
  }

  // Obtenir les statistiques d'un utilisateur
  static Future<Map<String, dynamic>> getUserStats(int id) async {
    final db = await SqlHelper.database;

    // Compter le nombre de bébés
    final bebesResult = await db.rawQuery(
      'SELECT COUNT(*) as count FROM bebes WHERE id_user = ?',
      [id],
    );
    final nbBebes = Sqflite.firstIntValue(bebesResult) ?? 0;

    // Compter les vaccinations à venir pour tous les bébés de l'utilisateur
    final vaccinsResult = await db.rawQuery('''
      SELECT COUNT(*) as count 
      FROM vaccinations v
      INNER JOIN bebes b ON v.id_bebe = b.id
      WHERE b.id_user = ? AND v.Statut = 'Prévu' AND v.Date_prevue >= date('now')
    ''', [id]);
    final nbVaccinsAVenir = Sqflite.firstIntValue(vaccinsResult) ?? 0;

    // Compter les rendez-vous à venir
    final rdvResult = await db.rawQuery('''
      SELECT COUNT(*) as count 
      FROM rendez_vous r
      INNER JOIN bebes b ON r.id_bebe = b.id
      WHERE b.id_user = ? AND r.Date >= date('now')
    ''', [id]);
    final nbRdvAVenir = Sqflite.firstIntValue(rdvResult) ?? 0;

    // Dernière activité
    final derniereActiviteResult = await db.rawQuery('''
      SELECT MAX(Date) as last_date FROM (
        SELECT Date FROM alimentations WHERE id_bebe IN (SELECT id FROM bebes WHERE id_user = ?)
        UNION
        SELECT Date FROM mesures WHERE id_bebe IN (SELECT id FROM bebes WHERE id_user = ?)
        UNION
        SELECT Date_prevue as Date FROM vaccinations WHERE id_bebe IN (SELECT id FROM bebes WHERE id_user = ?)
        UNION
        SELECT Date FROM rendez_vous WHERE id_bebe IN (SELECT id FROM bebes WHERE id_user = ?)
      )
    ''', [id, id, id, id]);

    final lastDateStr = derniereActiviteResult.isNotEmpty
        ? derniereActiviteResult.first['last_date'] as String?
        : null;

    return {
      'user_id': id,
      'nb_bebes': nbBebes,
      'nb_vaccins_a_venir': nbVaccinsAVenir,
      'nb_rdv_a_venir': nbRdvAVenir,
      'derniere_activite': lastDateStr,
      'actif': nbBebes > 0,
    };
  }

  // Réinitialiser le mot de passe (admin)
  static Future<Map<String, dynamic>> resetPassword(int id, String nouveauMotDePasse) async {
    final hashedPassword = _hashPassword(nouveauMotDePasse);
    final db = await SqlHelper.database;

    try {
      final result = await db.update(
        'users',
        {'Mot_de_passe': hashedPassword},
        where: "id = ?",
        whereArgs: [id],
      );

      return {
        'success': result > 0,
        'rows_affected': result,
      };
    } catch (err) {
      debugPrint("Error resetting password: $err");
      return {
        'success': false,
        'error': err.toString(),
      };
    }
  }

  // Valider les informations utilisateur
  static Map<String, String?> validateUserData({
    required String email,
    required String password,
    required String nomComplet,
    String? telephone,
  }) {
    final errors = <String, String?>{};

    // Validation email
    if (email.isEmpty) {
      errors['email'] = 'Email requis';
    } else if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      errors['email'] = 'Email invalide';
    }

    // Validation mot de passe
    if (password.isEmpty) {
      errors['password'] = 'Mot de passe requis';
    } else if (password.length < 6) {
      errors['password'] = 'Minimum 6 caractères';
    }

    // Validation nom complet
    if (nomComplet.isEmpty) {
      errors['nom_complet'] = 'Nom complet requis';
    } else if (nomComplet.length < 2) {
      errors['nom_complet'] = 'Nom trop court';
    }

    // Validation téléphone (optionnel)
    if (telephone != null && telephone.isNotEmpty) {
      final phoneRegex = RegExp(r'^[0-9\+\(\)\s-]{8,20}$');
      if (!phoneRegex.hasMatch(telephone)) {
        errors['telephone'] = 'Numéro invalide';
      }
    }

    return errors;
  }
}