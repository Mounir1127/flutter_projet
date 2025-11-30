import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'dart:async';
import 'package:mini_projet/globals.dart' as globals;
import 'package:mini_projet/add_fournisseur_form.dart';

class FournisseurList extends StatefulWidget {
  const FournisseurList({Key? key}) : super(key: key);

  @override
  State<FournisseurList> createState() => _FournisseurListState();
}

class _FournisseurListState extends State<FournisseurList> {
  List<dynamic> _fournisseurs = [];
  List<dynamic> _filteredFournisseurs = [];
  bool _isLoading = true;
  String _errorMessage = '';
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _fetchFournisseurs();
    _searchController.addListener(_filterFournisseurs);
  }

  void _filterFournisseurs() {
    final query = _searchController.text.toLowerCase().trim();
    
    if (query.isEmpty) {
      setState(() {
        _filteredFournisseurs = _fournisseurs;
      });
      return;
    }

    setState(() {
      _filteredFournisseurs = _fournisseurs.where((fournisseur) {
        final nom = _safeString(fournisseur['nom']).toLowerCase();
        final contact = _safeString(fournisseur['contact']).toLowerCase();
        final telephone = _safeString(fournisseur['telephone']).toLowerCase();
        final email = _safeString(fournisseur['email']).toLowerCase();
        final adresse = _safeString(fournisseur['adresse']).toLowerCase();
        
        return nom.contains(query) ||
            contact.contains(query) ||
            telephone.contains(query) ||
            email.contains(query) ||
            adresse.contains(query);
      }).toList();
    });
  }

  Future<void> _fetchFournisseurs() async {
    if (!mounted) return;

    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final response = await http.get(
        Uri.parse("${globals.Globals.baseUrl}get_fournisseurs.php")
      ).timeout(const Duration(seconds: 15));

      if (response.statusCode == 200) {
        final data = json.decode(response.body);
        if (data['success'] == true) {
          setState(() {
            _fournisseurs = data['fournisseurs'] ?? [];
            _filteredFournisseurs = _fournisseurs;
          });
        } else {
          _handleError(data['message']?.toString() ?? 'Erreur inconnue');
        }
      } else {
        _handleError('Erreur serveur: ${response.statusCode}');
      }
    } on TimeoutException {
      _handleError('Timeout: La connexion a expiré');
    } catch (e) {
      _handleError('Erreur: $e');
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  void _handleError(String message) {
    if (mounted) {
      setState(() => _errorMessage = message);
    }
  }

  void _navigateToAddFournisseur() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => AddFournisseurForm(onFournisseurAdded: _fetchFournisseurs)),
    );
  }

  Future<void> _deleteFournisseur(int fournisseurId, int index) async {
    final confirmed = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: const Text('Voulez-vous vraiment supprimer ce fournisseur ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        final response = await http.post(
          Uri.parse('${globals.Globals.baseUrl}delete_fournisseur.php'),
          headers: {'Content-Type': 'application/json'},
          body: json.encode({'id': fournisseurId}),
        ).timeout(const Duration(seconds: 10));

        if (response.statusCode == 200) {
          final data = json.decode(response.body);
          if (data['success'] == true) {
            setState(() {
              _fournisseurs.removeAt(index);
              _filterFournisseurs();
            });
            _showSnackBar('Fournisseur supprimé avec succès', isError: false);
          } else {
            _showSnackBar(data['message']?.toString() ?? 'Erreur lors de la suppression');
          }
        }
      } catch (e) {
        _showSnackBar('Erreur réseau lors de la suppression');
      }
    }
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red : Colors.green,
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showFournisseurDetails(Map<String, dynamic> fournisseur) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_safeString(fournisseur['nom'])),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              if (_safeString(fournisseur['contact']).isNotEmpty)
                _buildDetailRow('Contact', _safeString(fournisseur['contact'])),
              if (_safeString(fournisseur['telephone']).isNotEmpty)
                _buildDetailRow('Téléphone', _safeString(fournisseur['telephone'])),
              if (_safeString(fournisseur['email']).isNotEmpty)
                _buildDetailRow('Email', _safeString(fournisseur['email'])),
              if (_safeString(fournisseur['adresse']).isNotEmpty)
                _buildDetailRow('Adresse', _safeString(fournisseur['adresse'])),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          Expanded(
            child: Text(value),
          ),
        ],
      ),
    );
  }

  String _safeString(dynamic value) {
    if (value == null) return '';
    if (value is String) return value;
    return value.toString();
  }

  void _clearSearch() {
    _searchController.clear();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Fournisseurs'),
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white),
            onPressed: _isLoading ? null : _fetchFournisseurs,
            tooltip: 'Actualiser',
          ),
        ],
      ),
      body: Column(
        children: [
          // Barre de recherche
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher un fournisseur...',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: _clearSearch,
                      )
                    : null,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              ),
            ),
          ),
          
          // Indicateur de recherche
          if (_searchController.text.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    '${_filteredFournisseurs.length} résultat(s) trouvé(s)',
                    style: const TextStyle(
                      color: Colors.grey,
                      fontSize: 14,
                    ),
                  ),
                  const Spacer(),
                  TextButton(
                    onPressed: _clearSearch,
                    child: const Text('Effacer'),
                  ),
                ],
              ),
            ),
          
          // Liste des fournisseurs
          Expanded(
            child: _buildBody(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateToAddFournisseur,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text(
              'Chargement des fournisseurs...',
              style: TextStyle(fontSize: 16, color: Colors.grey),
            ),
          ],
        ),
      );
    }

    if (_errorMessage.isNotEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 64, color: Colors.red),
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Text(
                _errorMessage,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: _fetchFournisseurs,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      );
    }

    if (_filteredFournisseurs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.search_off, size: 64, color: Colors.grey),
            const SizedBox(height: 16),
            Text(
              _searchController.text.isEmpty
                  ? 'Aucun fournisseur enregistré'
                  : 'Aucun fournisseur trouvé pour "${_searchController.text}"',
              style: const TextStyle(fontSize: 18, color: Colors.grey),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            if (_searchController.text.isEmpty)
              ElevatedButton.icon(
                onPressed: _navigateToAddFournisseur,
                icon: const Icon(Icons.add),
                label: const Text('Ajouter le premier fournisseur'),
              )
            else
              ElevatedButton.icon(
                onPressed: _clearSearch,
                icon: const Icon(Icons.clear),
                label: const Text('Effacer la recherche'),
              ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _fetchFournisseurs,
      child: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: _filteredFournisseurs.length,
        itemBuilder: (context, index) => _buildFournisseurCard(_filteredFournisseurs[index], index),
      ),
    );
  }

  Widget _buildFournisseurCard(Map<String, dynamic> fournisseur, int index) {
    final originalIndex = _fournisseurs.indexWhere((element) => 
        element['id'] == fournisseur['id']);

    return Card(
      elevation: 3,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _safeString(fournisseur['nom']),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.blueGrey,
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.grey),
                  onSelected: (value) {
                    if (value == 'details') {
                      _showFournisseurDetails(fournisseur);
                    } else if (value == 'delete') {
                      _deleteFournisseur(int.parse(_safeString(fournisseur['id'])), originalIndex);
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem<String>(
                      value: 'details',
                      child: Row(
                        children: [
                          Icon(Icons.info_outline, color: Colors.blue),
                          SizedBox(width: 8),
                          Text('Détails'),
                        ],
                      ),
                    ),
                    const PopupMenuItem<String>(
                      value: 'delete',
                      child: Row(
                        children: [
                          Icon(Icons.delete_outline, color: Colors.red),
                          SizedBox(width: 8),
                          Text('Supprimer'),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_safeString(fournisseur['contact']).isNotEmpty)
              _buildInfoRow('Contact:', _safeString(fournisseur['contact'])),
            if (_safeString(fournisseur['telephone']).isNotEmpty)
              _buildInfoRow('Téléphone:', _safeString(fournisseur['telephone'])),
            if (_safeString(fournisseur['email']).isNotEmpty)
              _buildInfoRow('Email:', _safeString(fournisseur['email'])),
            if (_safeString(fournisseur['adresse']).isNotEmpty)
              _buildInfoRow('Adresse:', _safeString(fournisseur['adresse']), isAddress: true),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value, {bool isAddress = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.w500,
              color: Colors.grey,
              fontSize: 14,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 14),
              maxLines: isAddress ? 2 : 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }
}