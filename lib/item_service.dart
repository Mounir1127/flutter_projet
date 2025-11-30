import 'dart:convert';
import 'package:http/http.dart' as http;
import 'item_model.dart';

class ItemService {
  static const String baseUrl = 'http://votre-serveur.com'; // Remplacez par votre URL

  // Mettre à jour un article
  static Future<Map<String, dynamic>> updateItem(Item item) async {
    try {
      print('🔄 Envoi de la modification pour l\'article: ${item.id}');
      
      final response = await http.post(
        Uri.parse('$baseUrl/update_item.php'),
        headers: {
          'Content-Type': 'application/json',
        },
        body: jsonEncode(item.toJson()),
      );

      print('📥 Réponse reçue: ${response.statusCode} - ${response.body}');

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        return {
          'success': data['success'] ?? false,
          'message': data['message'] ?? 'Aucun message',
          'data': data['data'],
        };
      } else {
        return {
          'success': false,
          'message': 'Erreur HTTP ${response.statusCode}',
        };
      }
    } catch (e) {
      print('❌ Erreur lors de la modification: $e');
      return {
        'success': false,
        'message': 'Erreur de connexion: $e',
      };
    }
  }

  // Récupérer un article par ID (pour pré-remplir le formulaire)
  static Future<Item?> getItemById(int id) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/get_item.php?id=$id'),
      );

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['success'] == true) {
          return Item.fromJson(data['data']);
        }
      }
      return null;
    } catch (e) {
      print('Erreur lors de la récupération: $e');
      return null;
    }
  }
}