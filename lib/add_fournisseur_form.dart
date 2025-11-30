import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:mini_projet/globals.dart' as globals;

class AddFournisseurForm extends StatefulWidget {
  final VoidCallback onFournisseurAdded;
  final Map<String, dynamic>? fournisseur;

  const AddFournisseurForm({
    Key? key,
    required this.onFournisseurAdded,
    this.fournisseur,
  }) : super(key: key);

  @override
  _AddFournisseurFormState createState() => _AddFournisseurFormState();
}

class _AddFournisseurFormState extends State<AddFournisseurForm> {
  final TextEditingController _nomController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _telephoneController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _adresseController = TextEditingController();
  
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    _isEditMode = widget.fournisseur != null;
    
    if (_isEditMode) {
      _nomController.text = widget.fournisseur!['nom']?.toString() ?? '';
      _contactController.text = widget.fournisseur!['contact']?.toString() ?? '';
      _telephoneController.text = widget.fournisseur!['telephone']?.toString() ?? '';
      _emailController.text = widget.fournisseur!['email']?.toString() ?? '';
      _adresseController.text = widget.fournisseur!['adresse']?.toString() ?? '';
    }
  }

  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return 'Veuillez saisir $fieldName';
    }
    return null;
  }

  String? _validateEmail(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    if (!emailRegex.hasMatch(value)) {
      return 'Adresse email invalide';
    }
    return null;
  }

  String? _validateTelephone(String? value) {
    if (value == null || value.isEmpty) {
      return null;
    }
    final phoneRegex = RegExp(r'^[0-9+\-\s()]{8,}$');
    if (!phoneRegex.hasMatch(value)) {
      return 'Numéro de téléphone invalide';
    }
    return null;
  }

  Future<void> _saveFournisseur() async {
    if (!_formKey.currentState!.validate()) {
      _showSnackBar('Veuillez corriger les erreurs dans le formulaire');
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final url = _isEditMode 
          ? "${globals.Globals.baseUrl}update_fournisseur.php"
          : "${globals.Globals.baseUrl}add_fournisseur.php";

      final Map<String, dynamic> requestData = {
        'nom': _nomController.text.trim(),
        'contact': _contactController.text.trim(),
        'telephone': _telephoneController.text.trim(),
        'email': _emailController.text.trim(),
        'adresse': _adresseController.text.trim(),
      };

      if (_isEditMode) {
        requestData['id'] = widget.fournisseur!['id'];
      }

      final response = await http.post(
        Uri.parse(url),
        headers: {'Content-Type': 'application/json'},
        body: json.encode(requestData),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          _showSnackBar(data['message']?.toString() ?? 'Fournisseur ${_isEditMode ? 'modifié' : 'ajouté'} avec succès', isError: false);
          widget.onFournisseurAdded();
          
          await Future.delayed(const Duration(milliseconds: 1500));
          
          if (mounted) {
            Navigator.pop(context);
          }
        } else {
          _showSnackBar(data['message']?.toString() ?? 'Erreur lors de ${_isEditMode ? 'la modification' : 'l\'ajout'} du fournisseur');
        }
      } else {
        _showSnackBar('Erreur HTTP ${response.statusCode}');
      }
    } on TimeoutException {
      _showSnackBar('Timeout: La connexion a expiré');
    } catch (e) {
      _showSnackBar('Erreur: $e');
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: isError ? 4 : 3),
      ),
    );
  }

  void _resetForm() {
    _formKey.currentState?.reset();
    _nomController.clear();
    _contactController.clear();
    _telephoneController.clear();
    _emailController.clear();
    _adresseController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditMode ? 'Modifier le Fournisseur' : 'Nouveau Fournisseur'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetForm,
            tooltip: 'Réinitialiser',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 16),
                  Text('Enregistrement en cours...'),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    const Text(
                      'Informations du fournisseur',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 20),
                    
                    TextFormField(
                      controller: _nomController,
                      decoration: const InputDecoration(
                        labelText: "Nom du fournisseur *",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.business),
                      ),
                      validator: (value) => _validateRequired(value, "le nom du fournisseur"),
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _contactController,
                      decoration: const InputDecoration(
                        labelText: "Personne à contacter",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.person),
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _telephoneController,
                      decoration: const InputDecoration(
                        labelText: "Téléphone",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.phone),
                      ),
                      keyboardType: TextInputType.phone,
                      validator: _validateTelephone,
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _emailController,
                      decoration: const InputDecoration(
                        labelText: "Email",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.email),
                      ),
                      keyboardType: TextInputType.emailAddress,
                      validator: _validateEmail,
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _adresseController,
                      decoration: const InputDecoration(
                        labelText: "Adresse",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.location_on),
                      ),
                      maxLines: 3,
                    ),
                    
                    const SizedBox(height: 30),
                    
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Annuler'),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _saveFournisseur,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : Text(_isEditMode ? 'Modifier' : 'Ajouter'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  @override
  void dispose() {
    _nomController.dispose();
    _contactController.dispose();
    _telephoneController.dispose();
    _emailController.dispose();
    _adresseController.dispose();
    super.dispose();
  }
}