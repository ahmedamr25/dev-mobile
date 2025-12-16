import 'package:flutter/material.dart';
import '../../services/session_manager.dart';

class SettingsScreen extends StatefulWidget {
  @override
  _SettingsScreenState createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final SessionManager _sessionManager = SessionManager();
  Map<String, dynamic>? _user;
  bool _notificationsEnabled = true;
  bool _darkModeEnabled = false;
  bool _syncEnabled = true;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> _loadUserData() async {
    final user = await _sessionManager.getUserSession();
    setState(() {
      _user = user;
    });
  }

  Future<void> _logout() async {
    final confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Déconnexion'),
        content: Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Déconnexion'),
          ),
        ],
      ),
    );

    if (confirm == true) {
      await _sessionManager.clearSession();
      Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Paramètres'),
      ),
      body: ListView(
        children: [
          // Profil utilisateur
          Card(
            margin: EdgeInsets.all(16),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: Colors.blue.shade100,
                child: Icon(Icons.person, color: Colors.blue),
              ),
              title: Text(
                _user?['Nom_complet'] ?? 'Chargement...',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Text(_user?['Email'] ?? ''),
              trailing: Icon(Icons.chevron_right),
              onTap: () => Navigator.pushNamed(context, '/profile'),
            ),
          ),

          // Notifications
          Card(
            margin: EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.notifications, color: Colors.blue),
                  title: Text('Notifications'),
                  trailing: Switch(
                    value: _notificationsEnabled,
                    onChanged: (value) {
                      setState(() {
                        _notificationsEnabled = value;
                      });
                    },
                  ),
                ),
                if (_notificationsEnabled)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        Divider(),
                        _buildNotificationOption('Vaccinations', true),
                        _buildNotificationOption('Rendez-vous', true),
                        _buildNotificationOption('Jalons', true),
                        _buildNotificationOption('Rappels quotidiens', false),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Synchronisation
          Card(
            margin: EdgeInsets.all(16),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.cloud_sync, color: Colors.blue),
                  title: Text('Synchronisation'),
                  subtitle: Text('Dernière synchro: il y a 5 min'),
                  trailing: Switch(
                    value: _syncEnabled,
                    onChanged: (value) {
                      setState(() {
                        _syncEnabled = value;
                      });
                    },
                  ),
                ),
                if (_syncEnabled)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16.0),
                    child: Column(
                      children: [
                        Divider(),
                        ListTile(
                          title: Text('Synchroniser maintenant'),
                          trailing: IconButton(
                            icon: Icon(Icons.refresh),
                            onPressed: () {
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Synchronisation en cours...')),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          // Apparence
          Card(
            margin: EdgeInsets.symmetric(horizontal: 16),
            child: ListTile(
              leading: Icon(Icons.brightness_6, color: Colors.blue),
              title: Text('Thème sombre'),
              trailing: Switch(
                value: _darkModeEnabled,
                onChanged: (value) {
                  setState(() {
                    _darkModeEnabled = value;
                  });
                },
              ),
            ),
          ),

          // Unités
          Card(
            margin: EdgeInsets.all(16),
            child: ListTile(
              leading: Icon(Icons.straighten, color: Colors.blue),
              title: Text('Unités de mesure'),
              subtitle: Text('Système métrique (kg, cm)'),
              trailing: Icon(Icons.chevron_right),
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text('Unités de mesure'),
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        RadioListTile(
                          title: Text('Système métrique (kg, cm)'),
                          value: 'metric',
                          groupValue: 'metric',
                          onChanged: (value) {},
                        ),
                        RadioListTile(
                          title: Text('Système impérial (lb, in)'),
                          value: 'imperial',
                          groupValue: 'metric',
                          onChanged: (value) {},
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: Text('Fermer'),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Aide et support
          Card(
            margin: EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              children: [
                ListTile(
                  leading: Icon(Icons.help, color: Colors.blue),
                  title: Text('Aide et support'),
                  trailing: Icon(Icons.chevron_right),
                  onTap: () => Navigator.pushNamed(context, '/help'),
                ),
                Divider(height: 0),
                ListTile(
                  leading: Icon(Icons.info, color: Colors.blue),
                  title: Text('À propos'),
                  trailing: Icon(Icons.chevron_right),
                  onTap: () {
                    showAboutDialog(
                      context: context,
                      applicationName: 'Suivi Bébé',
                      applicationVersion: '1.0.0',
                      applicationLegalese: '© 2024 Suivi Bébé. Tous droits réservés.',
                    );
                  },
                ),
                Divider(height: 0),
                ListTile(
                  leading: Icon(Icons.feedback, color: Colors.blue),
                  title: Text('Donner votre avis'),
                  trailing: Icon(Icons.chevron_right),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Fonctionnalité à venir')),
                    );
                  },
                ),
              ],
            ),
          ),

          // Déconnexion
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton.icon(
              onPressed: _logout,
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade50,
                foregroundColor: Colors.red,
                padding: EdgeInsets.symmetric(vertical: 16),
              ),
              icon: Icon(Icons.exit_to_app),
              label: Text('Déconnexion'),
            ),
          ),

          // Version
          Center(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Text(
                'Version 1.0.0',
                style: TextStyle(color: Colors.grey, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationOption(String title, bool value) {
    return StatefulBuilder(
      builder: (context, setState) {
        return SwitchListTile(
          title: Text(title),
          value: value,
          onChanged: (newValue) => setState(() {}),
          contentPadding: EdgeInsets.zero,
        );
      },
    );
  }
}