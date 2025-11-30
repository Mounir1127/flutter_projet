import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'dart:convert';
import 'dart:async';
import 'package:mini_projet/globals.dart' as globals;

class EditData extends StatefulWidget {
  final Map<String, dynamic> item;
  final VoidCallback onItemUpdated;

  const EditData({
    Key? key,
    required this.item,
    required this.onItemUpdated,
  }) : super(key: key);

  @override
  _EditDataState createState() => _EditDataState();
}

class _EditDataState extends State<EditData> {
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descController = TextEditingController();
  final TextEditingController _prixVenteController = TextEditingController();
  final TextEditingController _prixAchatController = TextEditingController();
  final TextEditingController _emplacementController = TextEditingController();
  final TextEditingController _codeBarresController = TextEditingController();
  final TextEditingController _quantiteController = TextEditingController();
  final TextEditingController _stockMinController = TextEditingController();
  final TextEditingController _stockMaxController = TextEditingController();

  final _formKey = GlobalKey<FormState>();
  bool _isLoading = false;
  bool _isLoadingFournisseurs = false;

  Uint8List? _imageBytes;
  String? _imageName;
  String? _currentImageUrl;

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

  @override
  void initState() {
    super.initState();
    _initializeData();
    _fetchFournisseurs();
  }

  void _initializeData() {
    _nameController.text = widget.item['item_name']?.toString() ?? '';
    _descController.text = widget.item['item_description']?.toString() ?? '';
    _prixVenteController.text =
        widget.item['prix_vente']?.toString() ??
        widget.item['item_price']?.toString() ??
        '';
    _prixAchatController.text =
        widget.item['prix_achat']?.toString() ?? '';
    _emplacementController.text =
        widget.item['emplacement']?.toString() ?? '';
    _codeBarresController.text =
        widget.item['code_barres']?.toString() ?? '';
    _quantiteController.text =
        widget.item['quantite_stock']?.toString() ?? '0';
    _stockMinController.text =
        widget.item['stock_minimum']?.toString() ?? '0';
    _stockMaxController.text =
        widget.item['stock_maximum']?.toString() ?? '0';

    _selectedEmplacement = widget.item['emplacement']?.toString();
    _selectedFournisseurId = widget.item['fournisseur_id']?.toString();

    if (widget.item['item_image'] != null &&
        widget.item['item_image'].toString().isNotEmpty) {
      String imagePath = widget.item['item_image'].toString();
      String fileName = imagePath.split('/').last;
      _currentImageUrl =
          '${globals.Globals.baseUrl}get_image.php?file=$fileName';
    }
  }

  Future<void> _fetchFournisseurs() async {
    setState(() => _isLoadingFournisseurs = true);

    try {
      final response = await http
          .get(Uri.parse("${globals.Globals.baseUrl}get_fournisseurs.php"))
          .timeout(const Duration(seconds: 10));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success']) {
          setState(() {
            _fournisseurs = data['fournisseurs'] ?? [];
          });
        }
      }
    } catch (e) {
      print("Erreur chargement fournisseurs: $e");
    }

    setState(() => _isLoadingFournisseurs = false);
  }

  String? _validateRequired(String? value, String fieldName) {
    if (value == null || value.isEmpty) {
      return 'Veuillez saisir $fieldName';
    }
    return null;
  }

  String? _validatePrice(String? value, String fieldName) {
    if (value == null || value.isEmpty) return 'Veuillez saisir $fieldName';

    final price = double.tryParse(value.replaceAll(',', '.'));
    if (price == null) return '$fieldName invalide';
    if (price <= 0) return '$fieldName doit être > 0';

    return null;
  }

  String? _validateStock(String? value, String fieldName) {
    if (value == null || value.isEmpty) return 'Veuillez saisir $fieldName';

    final stock = int.tryParse(value);
    if (stock == null) return '$fieldName doit être un nombre';
    if (stock < 0) return '$fieldName ne peut pas être négatif';

    return null;
  }

  Widget _buildPlaceholderImage() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: const [
          Icon(Icons.image, size: 50, color: Colors.grey),
          SizedBox(height: 8),
          Text("Aucune image",
              style: TextStyle(color: Colors.grey, fontSize: 14)),
        ],
      ),
    );
  }

  Future<void> _pickImage() async {
    try {
      final picked = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 85,
        maxWidth: 800,
        maxHeight: 800,
      );

      if (picked != null) {
        final bytes = await picked.readAsBytes();
        setState(() {
          _imageBytes = bytes;
          _imageName = picked.name;
          _currentImageUrl = null;
        });
      }
    } catch (e) {
      _showSnackBar("Erreur sélection image: $e");
    }
  }

  void _removeImage() {
    setState(() {
      _imageBytes = null;
      _imageName = null;
      _currentImageUrl = null;
    });
  }

  Future<void> _updateItem() async {
    if (!_formKey.currentState!.validate()) {
      _showSnackBar("Formulaire incomplet");
      return;
    }

    setState(() => _isLoading = true);

    try {
      final url = Uri.parse("${globals.Globals.baseUrl}update_item.php");
      var request = http.MultipartRequest('POST', url);

      request.fields['id'] =
          widget.item['id']?.toString() ??
          widget.item['item_id']?.toString() ??
          '';

      request.fields.addAll({
        'item_name': _nameController.text.trim(),
        'item_description': _descController.text.trim(),
        'prix_vente': _prixVenteController.text.replaceAll(',', '.'),
        'prix_achat': _prixAchatController.text.replaceAll(',', '.'),
        'fournisseur_id': _selectedFournisseurId ?? '',
        'emplacement':
            _selectedEmplacement ?? _emplacementController.text.trim(),
        'code_barres': _codeBarresController.text.trim(),
        'quantite_stock': _quantiteController.text.trim(),
        'stock_minimum': _stockMinController.text.trim(),
        'stock_maximum': _stockMaxController.text.trim(),
      });

      if (_imageBytes != null) {
        request.files.add(
          http.MultipartFile.fromBytes(
            'item_image',
            _imageBytes!,
            filename: _imageName ??
                "image_${DateTime.now().millisecondsSinceEpoch}.jpg",
          ),
        );
      }

      var res = await request.send();
      var responseBody = await res.stream.bytesToString();
      var jsonResponse = json.decode(responseBody);

      if (res.statusCode == 200 && jsonResponse['success']) {
        _showSnackBar("Article modifié avec succès", isError: false);
        widget.onItemUpdated();
        await Future.delayed(const Duration(milliseconds: 400));
        if (mounted) Navigator.pop(context);
      } else {
        _showSnackBar(jsonResponse['message'] ?? 'Erreur inconnue');
      }
    } catch (e) {
      _showSnackBar("Erreur: $e");
    }

    setState(() => _isLoading = false);
  }

  void _resetForm() {
    _initializeData();
    setState(() {
      _imageBytes = null;
      _imageName = null;
    });
  }

  void _showSnackBar(String msg, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(msg),
        backgroundColor: isError ? Colors.red : Colors.green,
      ),
    );
  }

  Widget _buildFournisseurs() {
    return _isLoadingFournisseurs
        ? const Center(child: CircularProgressIndicator())
        : DropdownButtonFormField<String>(
            value: _selectedFournisseurId,
            decoration: const InputDecoration(
              labelText: "Fournisseur",
              border: OutlineInputBorder(),
            ),
            items: [
              const DropdownMenuItem(value: null, child: Text("Aucun")),
              ..._fournisseurs.map(
                (f) => DropdownMenuItem(
                  value: f['id'].toString(),
                  child: Text(f['nom']),
                ),
              ),
            ],
            onChanged: (val) => setState(() => _selectedFournisseurId = val),
          );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Modifier l'article"),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _resetForm,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    // IMAGE
                    GestureDetector(
                      onTap: _pickImage,
                      child: Container(
                        height: 150,
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.grey.shade300),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: _imageBytes != null
                            ? Image.memory(_imageBytes!, fit: BoxFit.cover)
                            : _currentImageUrl != null
                                ? Image.network(_currentImageUrl!,
                                    fit: BoxFit.cover)
                                : _buildPlaceholderImage(),
                      ),
                    ),
                    const SizedBox(height: 20),

                    TextFormField(
                      controller: _nameController,
                      decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: "Nom de l'article"),
                      validator: (v) =>
                          _validateRequired(v, "le nom de l'article"),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _descController,
                      decoration: const InputDecoration(
                          border: OutlineInputBorder(),
                          labelText: "Description"),
                      maxLines: 3,
                      validator: (v) =>
                          _validateRequired(v, "la description"),
                    ),
                    const SizedBox(height: 16),

                    _buildFournisseurs(),
                    const SizedBox(height: 16),

                    // PRIX
                    Row(
                      children: [
                        Expanded(
                          child: TextFormField(
                            controller: _prixAchatController,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: "Prix d'achat",
                            ),
                            keyboardType: TextInputType.number,
                            validator: (v) =>
                                _validatePrice(v, "prix d'achat"),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: TextFormField(
                            controller: _prixVenteController,
                            decoration: const InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: "Prix de vente",
                            ),
                            keyboardType: TextInputType.number,
                            validator: (v) =>
                                _validatePrice(v, "prix de vente"),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    DropdownButtonFormField<String>(
                      value: _selectedEmplacement,
                      decoration: const InputDecoration(
                        labelText: "Emplacement",
                        border: OutlineInputBorder(),
                      ),
                      items: _emplacements
                          .map((e) =>
                              DropdownMenuItem(value: e, child: Text(e)))
                          .toList(),
                      onChanged: (v) => setState(() {
                        _selectedEmplacement = v;
                      }),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _codeBarresController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: "Code-barres",
                      ),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _quantiteController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: "Quantité en stock",
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => _validateStock(v, "quantité"),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _stockMinController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: "Stock minimum",
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => _validateStock(v, "stock minimum"),
                    ),
                    const SizedBox(height: 16),

                    TextFormField(
                      controller: _stockMaxController,
                      decoration: const InputDecoration(
                        border: OutlineInputBorder(),
                        labelText: "Stock maximum",
                      ),
                      keyboardType: TextInputType.number,
                      validator: (v) => _validateStock(v, "stock maximum"),
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton.icon(
                      onPressed: _updateItem,
                      icon: const Icon(Icons.save),
                      label: const Text("Enregistrer"),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
