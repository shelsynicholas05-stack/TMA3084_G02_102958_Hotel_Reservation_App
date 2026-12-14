import 'package:cloud_firestore/cloud_firestore.dart';

import 'hotel.dart';

class HotelService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Stream<List<Hotel>> getHotels() {
    return _firestore
        .collection('hotels')
        .where('available', isEqualTo: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map((document) => Hotel.fromFirestore(document))
              .toList(),
        );
  }

  Future<Hotel?> getHotelById(String hotelId) async {
    final document = await _firestore.collection('hotels').doc(hotelId).get();

    if (!document.exists) {
      return null;
    }

    return Hotel.fromFirestore(document);
  }
}
