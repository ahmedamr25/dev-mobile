// services/database/session_manager.dart
import 'package:shared_preferences/shared_preferences.dart';

class SessionManager {
  static final SessionManager _instance = SessionManager._internal();

  factory SessionManager() => _instance;

  SessionManager._internal();

  // Clés pour SharedPreferences
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';
  static const String _userNameKey = 'user_name';
  static const String _userPhoneKey = 'user_phone';
  static const String _isLoggedInKey = 'is_logged_in';
  static const String _loginTimeKey = 'login_time';
  static const String _lastActivityKey = 'last_activity';

  /// Sauvegarde la session utilisateur
  Future<void> saveUserSession(Map<String, dynamic> user) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      await prefs.setInt(_userIdKey, user['id']);
      await prefs.setString(_userEmailKey, user['Email'] ?? '');
      await prefs.setString(_userNameKey, user['Nom_complet'] ?? '');
      await prefs.setString(_userPhoneKey, user['Telephone'] ?? '');
      await prefs.setBool(_isLoggedInKey, true);
      await prefs.setString(_loginTimeKey, DateTime.now().toIso8601String());
      await prefs.setString(_lastActivityKey, DateTime.now().toIso8601String());

      debugPrint('Session utilisateur sauvegardée: ${user['Email']}');
    } catch (e) {
      debugPrint('Erreur lors de la sauvegarde de la session: $e');
      throw Exception('Impossible de sauvegarder la session');
    }
  }

  /// Récupère l'ID de l'utilisateur connecté
  Future<int?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  /// Récupère l'email de l'utilisateur connecté
  Future<String?> getUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  /// Récupère le nom de l'utilisateur connecté
  Future<String?> getUserName() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userNameKey);
  }

  /// Récupère le téléphone de l'utilisateur connecté
  Future<String?> getUserPhone() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userPhoneKey);
  }

  /// Récupère toutes les informations de session
  Future<Map<String, dynamic>?> getUserSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;

      if (!isLoggedIn) {
        return null;
      }

      final userId = prefs.getInt(_userIdKey);
      final email = prefs.getString(_userEmailKey);
      final name = prefs.getString(_userNameKey);
      final phone = prefs.getString(_userPhoneKey);

      if (userId == null || email == null || name == null) {
        return null;
      }

      return {
        'id': userId,
        'Email': email,
        'Nom_complet': name,
        'Telephone': phone ?? '',
        'isLoggedIn': true,
      };
    } catch (e) {
      debugPrint('Erreur lors de la récupération de la session: $e');
      return null;
    }
  }

  /// Vérifie si un utilisateur est connecté
  Future<bool> isLoggedIn() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_isLoggedInKey) ?? false;

      if (!isLoggedIn) {
        return false;
      }

      // Vérifier si la session est expirée (optionnel)
      final loginTimeStr = prefs.getString(_loginTimeKey);
      if (loginTimeStr != null) {
        final loginTime = DateTime.parse(loginTimeStr);
        final now = DateTime.now();
        final difference = now.difference(loginTime);

        // Expire après 30 jours (optionnel)
        if (difference.inDays > 30) {
          await clearSession();
          return false;
        }
      }

      return true;
    } catch (e) {
      debugPrint('Erreur lors de la vérification de la connexion: $e');
      return false;
    }
  }

  /// Met à jour le timestamp de dernière activité
  Future<void> updateLastActivity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_lastActivityKey, DateTime.now().toIso8601String());
    } catch (e) {
      debugPrint('Erreur lors de la mise à jour de la dernière activité: $e');
    }
  }

  /// Efface toutes les données de session
  Future<void> clearSession() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final currentEmail = await getUserEmail();

      await prefs.remove(_userIdKey);
      await prefs.remove(_userEmailKey);
      await prefs.remove(_userNameKey);
      await prefs.remove(_userPhoneKey);
      await prefs.remove(_isLoggedInKey);
      await prefs.remove(_loginTimeKey);
      await prefs.remove(_lastActivityKey);

      debugPrint('Session effacée pour: $currentEmail');
    } catch (e) {
      debugPrint('Erreur lors de la suppression de la session: $e');
      throw Exception('Impossible de déconnecter l\'utilisateur');
    }
  }

  /// Récupère le temps écoulé depuis la dernière activité
  Future<Duration> getTimeSinceLastActivity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastActivityStr = prefs.getString(_lastActivityKey);

      if (lastActivityStr == null) {
        return Duration(days: 365); // Très longtemps
      }

      final lastActivity = DateTime.parse(lastActivityStr);
      return DateTime.now().difference(lastActivity);
    } catch (e) {
      debugPrint('Erreur lors du calcul du temps depuis la dernière activité: $e');
      return Duration(days: 365);
    }
  }

  /// Vérifie si la session est inactive depuis trop longtemps
  Future<bool> isSessionExpired({int maxInactiveMinutes = 30}) async {
    try {
      final timeSinceLastActivity = await getTimeSinceLastActivity();
      return timeSinceLastActivity.inMinutes > maxInactiveMinutes;
    } catch (e) {
      debugPrint('Erreur lors de la vérification d\'expiration de session: $e');
      return true;
    }
  }

  /// Met à jour les informations utilisateur
  Future<void> updateUserInfo({
    String? email,
    String? name,
    String? phone,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();

      if (email != null) {
        await prefs.setString(_userEmailKey, email);
      }
      if (name != null) {
        await prefs.setString(_userNameKey, name);
      }
      if (phone != null) {
        await prefs.setString(_userPhoneKey, phone);
      }

      debugPrint('Informations utilisateur mises à jour');
    } catch (e) {
      debugPrint('Erreur lors de la mise à jour des informations utilisateur: $e');
    }
  }

  /// Exporte toutes les données de session (pour debug)
  Future<Map<String, dynamic>> exportSessionData() async {
    final prefs = await SharedPreferences.getInstance();

    return {
      'userId': prefs.getInt(_userIdKey),
      'userEmail': prefs.getString(_userEmailKey),
      'userName': prefs.getString(_userNameKey),
      'userPhone': prefs.getString(_userPhoneKey),
      'isLoggedIn': prefs.getBool(_isLoggedInKey),
      'loginTime': prefs.getString(_loginTimeKey),
      'lastActivity': prefs.getString(_lastActivityKey),
    };
  }
}

// Helper pour debug
void debugPrint(String message) {
  print('[SessionManager] $message');
}