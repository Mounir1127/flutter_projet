class Item {
  int id;
  String item_name;
  String item_description;
  double item_price;
  String item_image;

  Item({
    required this.id,
    required this.item_name,
    required this.item_description,
    required this.item_price,
    required this.item_image,
  });

  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: int.parse(json['id'].toString()),
      item_name: json['item_name'] ?? '',
      item_description: json['item_description'] ?? '',
      item_price: double.parse(json['item_price'].toString()),
      item_image: json['item_image'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'item_name': item_name,
      'item_description': item_description,
      'item_price': item_price,
      'item_image': item_image,
    };
  }

  Item copyWith({
    int? id,
    String? item_name,
    String? item_description,
    double? item_price,
    String? item_image,
  }) {
    return Item(
      id: id ?? this.id,
      item_name: item_name ?? this.item_name,
      item_description: item_description ?? this.item_description,
      item_price: item_price ?? this.item_price,
      item_image: item_image ?? this.item_image,
    );
  }
}