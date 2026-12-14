import 'package:cloud_firestore/cloud_firestore.dart';

class Hotel {
  final String id;
  final String name;
  final String address;
  final String description;
  final double price;
  final double rating;
  final double latitude;
  final double longitude;
  final bool available;

  const Hotel({
    required this.id,
    required this.name,
    required this.address,
    required this.description,
    required this.price,
    required this.rating,
    required this.latitude,
    required this.longitude,
    required this.available,
  });

  factory Hotel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> document) {
    final data = document.data()!;

    return Hotel(
      id: document.id,
      name: data['name'] as String,
      address: data['address'] as String,
      description: data['description'] as String,
      price: (data['price'] as num).toDouble(),
      rating: (data['rating'] as num).toDouble(),
      latitude: (data['latitude'] as num).toDouble(),
      longitude: (data['longitude'] as num).toDouble(),
      available: data['available'] as bool,
    );
  }
}
