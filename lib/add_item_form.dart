import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:async';
import 'package:mini_projet/globals.dart' as globals;

class AddItemPage extends StatefulWidget {
  final VoidCallback onItemAdded;

  const AddItemPage({super.key, required this.onItemAdded});

  @override
  _AddItemPageState createState() => _AddItemPageState();
}

class _AddItemPageState extends State<AddItemPage> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _prixVenteController = TextEditingController();
  final TextEditingController _prixAchatController = TextEditingController();
  final TextEditingController _emplacementController = TextEditingController();
  final TextEditingController _codeBarresController = TextEditingController();
  final TextEditingController _quantiteController = TextEditingController();
  final TextEditingController _stockMinController = TextEditingController();
  final TextEditingController _stockMaxController = TextEditingController();
  
  final TextEditingController _fournisseurNomController = TextEditingController();
  final TextEditingController _fournisseurContactController = TextEditingController();
  final TextEditingController _fournisseurTelephoneController = TextEditingController();
  final TextEditingController _fournisseurEmailController = TextEditingController();
  final TextEditingController _fournisseurAdresseController = TextEditingController();
  
  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isLoadingFournisseurs = false;
  Uint8List? _imageBytes;
  String? _imageName;

  final List<String> _emplacements = [
    'Rayon',
    'Chambre froide',
    'Entrepôt',
    'Réserve',
    'Vitrine',
    'Stock principal'
  ];
  String? _selectedEmplacement;
  
  List<dynamic> _fournisseurs = [];
  String? _selectedFournisseurId;
  bool _showAddFournisseurForm = false;

  @override
  void initState() {
    super.initState();
    _fetchFournisseurs();
  }

  Future<void> _fetchFournisseurs() async {
    setState(() {
      _isLoadingFournisseurs = true;
    });

    try {
      final response = await http.get(
        Uri.parse("${globals.Globals.baseUrl}get_fournisseurs.php")
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          setState(() {
            _fournisseurs = data['fournisseurs'] ?? [];
          });
        }
      }
    } catch (e) {
      print("Erreur chargement fournisseurs: $e");
    } finally {
      setState(() {
        _isLoadingFournisseurs = false;
      });
    }
  }

  Future<void> _addFournisseur() async {
    if (_fournisseurNomController.text.isEmpty) {
      _showSnackBar("Le nom du fournisseur est obligatoire");
      return;
    }

    try {
      final response = await http.post(
        Uri.parse("${globals.Globals.baseUrl}add_fournisseur.php"),
        headers: {'Content-Type': 'application/json'},
        body: json.encode({
          'nom': _fournisseurNomController.text.trim(),
          'contact': _fournisseurContactController.text.trim(),
          'telephone': _fournisseurTelephoneController.text.trim(),
          'email': _fournisseurEmailController.text.trim(),
          'adresse': _fournisseurAdresseController.text.trim(),
        }),
      ).timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          _showSnackBar("Fournisseur ajouté avec succès", isError: false);
          
          setState(() {
            _selectedFournisseurId = data['fournisseur_id']?.toString() ?? '';
            _showAddFournisseurForm = false;
          });
          
          _fetchFournisseurs();
          
          _fournisseurNomController.clear();
          _fournisseurContactController.clear();
          _fournisseurTelephoneController.clear();
          _fournisseurEmailController.clear();
          _fournisseurAdresseController.clear();
        } else {
          _showSnackBar(data['message']?.toString() ?? "Erreur lors de l'ajout du fournisseur");
        }
      }
    } catch (e) {
      _showSnackBar("Erreur: $e");
    }
  }

  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return 'Veuillez saisir $fieldName';
    }
    return null;
  }

  String? _validatePrice(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return 'Veuillez saisir $fieldName';
    }
    final price = double.tryParse(value.replaceAll(',', '.'));
    if (price == null) {
      return '$fieldName saisi n\'est pas valide';
    }
    if (price <= 0) {
      return '$fieldName doit être supérieur à 0';
    }
    return null;
  }

  String? _validateStock(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return 'Veuillez saisir $fieldName';
    }
    final stock = int.tryParse(value);
    if (stock == null) {
      return '$fieldName doit être un nombre valide';
    }
    if (stock < 0) {
      return '$fieldName ne peut pas être négatif';
    }
    return null;
  }

  String? _validateOptionalStock(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return null;
    }
    final stock = int.tryParse(value);
    if (stock == null) {
      return '$fieldName doit être un nombre valide';
    }
    if (stock < 0) {
      return '$fieldName ne peut pas être négatif';
    }
    return null;
  }

  Future<void> _pickImage() async {
    try {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (pickedFile != null) {
        final bytes = await pickedFile.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _imageName = pickedFile.name;
        });
      }
    } catch (e) {
      _showSnackBar("Erreur lors de la sélection de l'image: $e");
    }
  }

  void _removeImage() {
    setState(() {
      _imageBytes = null;
      _imageName = null;
    });
  }

  Future<void> _addItem() async {
    if (!_formKey.currentState!.validate()) {
      _showSnackBar(globals.Globals.formError);
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      var url = Uri.parse("${globals.Globals.baseUrl}add_item.php");
      
      print("📡 Envoi des données à: $url");
      
      var request = http.MultipartRequest('POST', url);

      request.fields['item_name'] = _nameController.text.trim();
      request.fields['item_description'] = _descController.text.trim();
      request.fields['prix_vente'] = _prixVenteController.text.replaceAll(',', '.');
      request.fields['prix_achat'] = _prixAchatController.text.replaceAll(',', '.');
      request.fields['fournisseur_id'] = _selectedFournisseurId ?? '';
      request.fields['emplacement'] = (_selectedEmplacement ?? _emplacementController.text.trim()).toString();
      request.fields['code_barres'] = _codeBarresController.text.trim();
      request.fields['quantite_stock'] = _quantiteController.text.isEmpty ? '0' : _quantiteController.text;
      request.fields['stock_minimum'] = _stockMinController.text.isEmpty ? '0' : _stockMinController.text;
      request.fields['stock_maximum'] = _stockMaxController.text.isEmpty ? '0' : _stockMaxController.text;

      if (_imageBytes != null && _imageBytes!.isNotEmpty) {
        String fileName = _imageName ?? 'image_${DateTime.now().millisecondsSinceEpoch}.jpg';
        
        request.files.add(http.MultipartFile.fromBytes(
          'item_image',
          _imageBytes!,
          filename: fileName,
        ));
      }

      var response = await request.send().timeout(const Duration(seconds: 30));
      var responseString = await response.stream.bytesToString();
      
      print("📡 Réponse serveur: $responseString");

      var res = json.decode(responseString);

      if (response.statusCode == 200) {
        if (res['success'] == true) {
          _showSnackBar(res['message']?.toString() ?? "Article ajouté avec succès!", isError: false);
          widget.onItemAdded();
          
          await Future.delayed(const Duration(milliseconds: 1500));
          
          if (mounted) {
            Navigator.pop(context);
          }
        } else {
          _showSnackBar(res['message']?.toString() ?? "Erreur lors de l'ajout.");
        }
      } else {
        _showSnackBar("Erreur HTTP ${response.statusCode}");
      }
    } on TimeoutException {
      _showSnackBar("Timeout: La connexion a expiré");
    } catch (e) {
      _showSnackBar("Erreur: $e");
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
    _nameController.clear();
    _descController.clear();
    _prixVenteController.clear();
    _prixAchatController.clear();
    _emplacementController.clear();
    _codeBarresController.clear();
    _quantiteController.clear();
    _stockMinController.clear();
    _stockMaxController.clear();
    setState(() {
      _imageBytes = null;
      _imageName = null;
      _selectedEmplacement = null;
      _selectedFournisseurId = null;
      _showAddFournisseurForm = false;
    });
  }

  Widget _buildFournisseurSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Fournisseur',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.blue,
          ),
        ),
        const SizedBox(height: 16),
        
        if (!_showAddFournisseurForm) ...[
          _isLoadingFournisseurs
              ? const CircularProgressIndicator()
              : DropdownButtonFormField<String>(
                  value: _selectedFournisseurId,
                  decoration: const InputDecoration(
                    labelText: "Sélectionner un fournisseur",
                    border: OutlineInputBorder(),
                    prefixIcon: Icon(Icons.business),
                  ),
                  items: [
                    const DropdownMenuItem<String>(
                      value: null,
                      child: Text('Aucun fournisseur'),
                    ),
                    ..._fournisseurs.map<DropdownMenuItem<String>>((fournisseur) {
                      return DropdownMenuItem<String>(
                        value: fournisseur['id']?.toString() ?? '',
                        child: Text(fournisseur['nom']?.toString() ?? 'Nom inconnu'),
                      );
                    }).toList(),
                  ],
                  onChanged: (String? newValue) {
                    setState(() {
                      _selectedFournisseurId = newValue;
                    });
                  },
                ),
          
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () {
              setState(() {
                _showAddFournisseurForm = true;
              });
            },
            icon: const Icon(Icons.add),
            label: const Text('Ajouter un nouveau fournisseur'),
          ),
        ] else ...[
          Card(
            elevation: 3,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.business_center, color: Colors.blue),
                      const SizedBox(width: 8),
                      const Text(
                        'Nouveau Fournisseur',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Spacer(),
                      IconButton(
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          setState(() {
                            _showAddFournisseurForm = false;
                          });
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  
                  TextFormField(
                    controller: _fournisseurNomController,
                    decoration: const InputDecoration(
                      labelText: "Nom du fournisseur *",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  TextFormField(
                    controller: _fournisseurContactController,
                    decoration: const InputDecoration(
                      labelText: "Personne à contacter",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  
                  TextFormField(
                    controller: _fournisseurTelephoneController,
                    decoration: const InputDecoration(
                      labelText: "Téléphone",
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.phone,
                  ),
                  const SizedBox(height: 12),
                  
                  TextFormField(
                    controller: _fournisseurEmailController,
                    decoration: const InputDecoration(
                      labelText: "Email",
                      border: OutlineInputBorder(),
                    ),
                    keyboardType: TextInputType.emailAddress,
                  ),
                  const SizedBox(height: 12),
                  
                  TextFormField(
                    controller: _fournisseurAdresseController,
                    decoration: const InputDecoration(
                      labelText: "Adresse",
                      border: OutlineInputBorder(),
                    ),
                    maxLines: 2,
                  ),
                  const SizedBox(height: 16),
                  
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () {
                            setState(() {
                              _showAddFournisseurForm = false;
                            });
                          },
                          child: const Text('Annuler'),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: ElevatedButton(
                          onPressed: _addFournisseur,
                          child: const Text('Ajouter'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nouvel Article'),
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
                  Text('Ajout en cours...'),
                ],
              ),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    Container(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Image (optionnelle)',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          GestureDetector(
                            onTap: _pickImage,
                            child: Container(
                              height: 150,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: Colors.grey[100],
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: Colors.grey[300]!,
                                  style: BorderStyle.solid,
                                ),
                              ),
                              child: _imageBytes != null
                                  ? Stack(
                                      children: [
                                        Image.memory(
                                          _imageBytes!,
                                          fit: BoxFit.cover,
                                          width: double.infinity,
                                          height: double.infinity,
                                        ),
                                        Positioned(
                                          top: 8,
                                          right: 8,
                                          child: Container(
                                            decoration: BoxDecoration(
                                              color: Colors.black54,
                                              borderRadius: BorderRadius.circular(20),
                                            ),
                                            child: IconButton(
                                              icon: const Icon(Icons.close, color: Colors.white, size: 20),
                                              onPressed: _removeImage,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: const [
                                        Icon(Icons.add_photo_alternate, size: 40, color: Colors.grey),
                                        SizedBox(height: 8),
                                        Text('Cliquer pour ajouter une image'),
                                        Text(
                                          '(optionnelle)',
                                          style: TextStyle(fontSize: 12, color: Colors.grey),
                                        ),
                                      ],
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const Text(
                      'Informations de base',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                        labelText: "Nom de l'article *",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.shopping_bag),
                      ),
                      validator: (value) => _validateRequired(value, "le nom de l'article"),
                    ),
                    const SizedBox(height: 16),
                    
                    TextFormField(
                      controller: _descController,
                      decoration: const InputDecoration(
                        labelText: "Description *",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.description),
                      ),
                      maxLines: 3,
                      validator: (value) => _validateRequired(value, "la description"),
                    ),
                    const SizedBox(height: 16),

                    _buildFournisseurSection(),
                    const SizedBox(height: 16),

                    const Text(
                      'Informations financières',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _prixAchatController,
                            decoration: const InputDecoration(
                              labelText: "Prix d'achat (TND) *",
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.arrow_downward),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) => _validatePrice(value, "le prix d'achat"),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _prixVenteController,
                            decoration: const InputDecoration(
                              labelText: "Prix de vente (TND) *",
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.arrow_upward),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) => _validatePrice(value, "le prix de vente"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    const Text(
                      'Gestion de stock',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.blue,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    DropdownButtonFormField<String>(
                      value: _selectedEmplacement,
                      decoration: const InputDecoration(
                        labelText: "Emplacement",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.place),
                      ),
                      items: _emplacements.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (String? newValue) {
                        setState(() {
                          _selectedEmplacement = newValue;
                        });
                      },
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _emplacementController,
                      decoration: const InputDecoration(
                        labelText: "Ou autre emplacement",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.edit_location),
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _codeBarresController,
                      decoration: const InputDecoration(
                        labelText: "Code-barres",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.qr_code),
                      ),
                    ),
                    const SizedBox(height: 16),

                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _quantiteController,
                            decoration: const InputDecoration(
                              labelText: "Quantité en stock *",
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.inventory),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) => _validateStock(value, "la quantité en stock"),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _stockMinController,
                            decoration: const InputDecoration(
                              labelText: "Stock minimum",
                              border: OutlineInputBorder(),
                              prefixIcon: Icon(Icons.warning),
                            ),
                            keyboardType: TextInputType.number,
                            validator: (value) => _validateOptionalStock(value, "le stock minimum"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _stockMaxController,
                      decoration: const InputDecoration(
                        labelText: "Stock maximum",
                        border: OutlineInputBorder(),
                        prefixIcon: Icon(Icons.storage),
                      ),
                      keyboardType: TextInputType.number,
                      validator: (value) => _validateOptionalStock(value, "le stock maximum"),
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
                            onPressed: _isLoading ? null : _addItem,
                            child: _isLoading
                                ? const SizedBox(
                                    height: 20,
                                    width: 20,
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  )
                                : const Text('Ajouter l\'article'),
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
    _nameController.dispose();
    _descController.dispose();
    _prixVenteController.dispose();
    _prixAchatController.dispose();
    _emplacementController.dispose();
    _codeBarresController.dispose();
    _quantiteController.dispose();
    _stockMinController.dispose();
    _stockMaxController.dispose();
    _fournisseurNomController.dispose();
    _fournisseurContactController.dispose();
    _fournisseurTelephoneController.dispose();
    _fournisseurEmailController.dispose();
    _fournisseurAdresseController.dispose();
    super.dispose();
  }
}