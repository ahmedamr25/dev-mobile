import 'package:flutter/material.dart';

class HelpScreen extends StatelessWidget {
  final List<Map<String, dynamic>> faqs = [
    {
      'question': 'Comment ajouter un nouveau bébé ?',
      'answer': 'Cliquez sur le bouton "+" en bas à droite de l\'écran d\'accueil, puis remplissez le formulaire avec les informations du bébé.',
    },
    {
      'question': 'Comment enregistrer une mesure ?',
      'answer': 'Allez dans la section "Mesures", cliquez sur le bouton "+", puis entrez le poids, la taille et la date de la mesure.',
    },
    {
      'question': 'Comment planifier un vaccin ?',
      'answer': 'Dans la section "Vaccinations", cliquez sur "+", sélectionnez le vaccin, la date et enregistrez.',
    },
    {
      'question': 'Puis-je modifier ou supprimer des données ?',
      'answer': 'Oui, appuyez longuement sur n\'importe quel élément ou utilisez le menu (trois points) pour modifier ou supprimer.',
    },
    {
      'question': 'Comment voir les graphiques de croissance ?',
      'answer': 'Allez dans "Mesures" puis cliquez sur l\'icône graphique en haut à droite pour voir les courbes de croissance.',
    },
    {
      'question': 'Mes données sont-elles sauvegardées ?',
      'answer': 'Oui, toutes vos données sont stockées localement sur votre appareil.',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Aide et FAQ'),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Bienvenue
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  children: [
                    Icon(Icons.help_outline, size: 60, color: Colors.blue),
                    SizedBox(height: 16),
                    Text(
                      'Bienvenue dans Suivi Bébé',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'Cette application vous aide à suivre la croissance et la santé de votre bébé.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 30),

            // FAQ
            Text(
              'Questions fréquentes',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
            SizedBox(height: 16),

            ...faqs.map((faq) {
              return Card(
                margin: EdgeInsets.only(bottom: 12),
                child: ExpansionTile(
                  title: Text(
                    faq['question'],
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Text(
                        faq['answer'],
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),

            SizedBox(height: 30),

            // Contact
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Contact et support',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    SizedBox(height: 16),
                    ListTile(
                      leading: Icon(Icons.email, color: Colors.blue),
                      title: Text('Email de support'),
                      subtitle: Text('support@suivibebe.com'),
                    ),
                    ListTile(
                      leading: Icon(Icons.phone, color: Colors.blue),
                      title: Text('Téléphone'),
                      subtitle: Text('+33 1 23 45 67 89'),
                    ),
                    ListTile(
                      leading: Icon(Icons.language, color: Colors.blue),
                      title: Text('Site web'),
                      subtitle: Text('www.suivibebe.com'),
                    ),
                  ],
                ),
              ),
            ),

            SizedBox(height: 30),

            // Guides rapides
            Text(
              'Guides rapides',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.blue.shade800,
              ),
            ),
            SizedBox(height: 16),

            GridView.count(
              shrinkWrap: true,
              physics: NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              childAspectRatio: 1.2,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              children: [
                _buildGuideCard(
                  icon: Icons.child_care,
                  title: 'Ajouter un bébé',
                  onTap: () {},
                ),
                _buildGuideCard(
                  icon: Icons.line_weight,
                  title: 'Mesures',
                  onTap: () {},
                ),
                _buildGuideCard(
                  icon: Icons.vaccines,
                  title: 'Vaccinations',
                  onTap: () {},
                ),
                _buildGuideCard(
                  icon: Icons.restaurant,
                  title: 'Alimentation',
                  onTap: () {},
                ),
              ],
            ),

            SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildGuideCard({
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: Colors.blue),
              SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}