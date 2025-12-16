import 'package:flutter/material.dart';
import '../../Shared/constants.dart';
import '../../database/users.dart';

class Signup extends StatefulWidget {
  const Signup({super.key});

  @override
  State<Signup> createState() => _SignupState();
}

class _SignupState extends State<Signup> {
  // Contrôleurs pour les champs de texte
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _usernameController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // États pour la validation
  bool _isLoading = false;
  String _errorMessage = '';
  bool _passwordVisible = false;

  // Fonction d'inscription
  Future<void> _signUp() async {
    // Réinitialiser les messages d'erreur
    setState(() {
      _errorMessage = '';
      _isLoading = true;
    });

    // Validation des champs
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final username = _usernameController.text.trim();
    final phone = _phoneController.text.trim();

    // Validation manuelle
    if (email.isEmpty || password.isEmpty || username.isEmpty) {
      setState(() {
        _errorMessage = 'Veuillez remplir tous les champs obligatoires';
        _isLoading = false;
      });
      return;
    }

    if (!RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(email)) {
      setState(() {
        _errorMessage = 'Email invalide';
        _isLoading = false;
      });
      return;
    }

    if (password.length < 6) {
      setState(() {
        _errorMessage = 'Le mot de passe doit contenir au moins 6 caractères';
        _isLoading = false;
      });
      return;
    }

    // Utiliser la validation de la classe Users
    final validationErrors = Users.validateUserData(
      email: email,
      password: password,
      nomComplet: username,
      telephone: phone.isNotEmpty ? phone : null,
    );

    if (validationErrors.isNotEmpty) {
      setState(() {
        _errorMessage = validationErrors.values.first ?? 'Données invalides';
        _isLoading = false;
      });
      return;
    }

    try {
      // Appeler la méthode createUser de la classe Users
      final result = await Users.createUser(
        email,
        password,
        username,
        phone.isNotEmpty ? phone : null,
      );

      if (result['success']) {
        // Inscription réussie
        final userId = result['id'];
        final userData = result['user'];

        // Afficher un message de succès
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Inscription réussie ! Bienvenue ${userData['Nom_complet']}'),
            backgroundColor: Colors.green,
          ),
        );

        // Naviguer vers l'écran de login ou dashboard
        // Vous pouvez stocker l'ID utilisateur en SharedPreferences si besoin
        Navigator.pushReplacementNamed(context, "/");

        // Alternative : Naviguer directement vers le dashboard
        // Navigator.pushReplacementNamed(context, "/dashboard");

      } else {
        // Afficher l'erreur
        setState(() {
          _errorMessage = result['error'] ?? 'Erreur lors de l\'inscription';
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Erreur : $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  void dispose() {
    // Nettoyer les contrôleurs
    _emailController.dispose();
    _passwordController.dispose();
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Scaffold(
        body: Container(
          color: Colors.blue.shade100,
          width: double.infinity,
          height: double.infinity,
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(33.0),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Titre
                    Text(
                      "Sign Up",
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 30,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Message d'erreur
                    if (_errorMessage.isNotEmpty)
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 20),
                        decoration: BoxDecoration(
                          color: Colors.red.shade100,
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: Colors.red),
                        ),
                        child: Row(
                          children: [
                            Icon(Icons.error, color: Colors.red),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                _errorMessage,
                                style: TextStyle(color: Colors.red),
                              ),
                            ),
                          ],
                        ),
                      ),

                    // Champ Email
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: decoritionTextfield.copyWith(
                        hintText: "Enter your Email :",
                        prefixIcon: Icon(Icons.email),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Champ Mot de passe
                    TextField(
                      controller: _passwordController,
                      obscureText: !_passwordVisible,
                      decoration: decoritionTextfield.copyWith(
                        hintText: "Enter your Password :",
                        prefixIcon: Icon(Icons.lock),
                        suffixIcon: IconButton(
                          icon: Icon(
                            _passwordVisible
                                ? Icons.visibility
                                : Icons.visibility_off,
                          ),
                          onPressed: () {
                            setState(() {
                              _passwordVisible = !_passwordVisible;
                            });
                          },
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Champ Username
                    TextField(
                      controller: _usernameController,
                      keyboardType: TextInputType.text,
                      decoration: decoritionTextfield.copyWith(
                        hintText: "Enter your Username :",
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Champ Téléphone
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: decoritionTextfield.copyWith(
                        hintText: "Enter your phone number (optional) :",
                        prefixIcon: Icon(Icons.phone),
                      ),
                    ),
                    const SizedBox(height: 33),

                    // Bouton d'inscription
                    _isLoading
                        ? CircularProgressIndicator()
                        : ElevatedButton(
                      onPressed: _signUp,
                      style: ElevatedButton.styleFrom(
                        minimumSize: Size(double.infinity, 50),
                        backgroundColor: Colors.blue,
                      ),
                      child: Text(
                        "Sign Up",
                        style: TextStyle(
                          fontSize: 19,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Lien vers login
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text("Already have an account? "),
                        TextButton(
                          onPressed: () {
                            Navigator.pushNamed(context, "/");
                          },
                          child: Text(
                            "Login",
                            style: TextStyle(
                              color: Colors.blue,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}