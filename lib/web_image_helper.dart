// web_image_helper.dart
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

class WebImageHelper {
  static Widget buildImage({
    Uint8List? imageBytes,
    String? imagePath,
    String? imageUrl,
    double? width,
    double? height,
    BoxFit fit = BoxFit.cover,
    Widget? placeholder,
  }) {
    // Priorité aux bytes (compatible web)
    if (imageBytes != null) {
      return Image.memory(
        imageBytes,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return placeholder ?? _defaultPlaceholder();
        },
      );
    }
    
    // Ensuite URL réseau
    else if (imageUrl != null && imageUrl.isNotEmpty) {
      return Image.network(
        imageUrl,
        width: width,
        height: height,
        fit: fit,
        errorBuilder: (context, error, stackTrace) {
          return placeholder ?? _defaultPlaceholder();
        },
      );
    }
    
    // Enfin chemin de fichier (uniquement pour mobile)
    else if (imagePath != null && imagePath.isNotEmpty) {
      if (kIsWeb) {
        // Sur le web, on ne peut pas utiliser Image.file
        return placeholder ?? _defaultPlaceholder();
      } else {
        // Pour mobile uniquement
        return Image.asset(
          imagePath,
          width: width,
          height: height,
          fit: fit,
          errorBuilder: (context, error, stackTrace) {
            return placeholder ?? _defaultPlaceholder();
          },
        );
      }
    }
    
    // Aucune image
    else {
      return placeholder ?? _defaultPlaceholder();
    }
  }

  static Widget _defaultPlaceholder() {
    return Container(
      color: Colors.grey[200],
      child: const Icon(Icons.photo, color: Colors.grey),
    );
  }
}