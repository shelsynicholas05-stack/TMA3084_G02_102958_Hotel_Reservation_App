import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'hotel.dart';

class ReservationService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<String> createReservation({
    required Hotel hotel,
    required String guestName,
    required String phoneNumber,
    required DateTime checkIn,
    required int guests,
    required String roomType,
    required bool breakfast,
  }) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('You must log in to make a reservation.');
    }

    final document = await _firestore.collection('reservations').add({
      'userId': user.uid,
      'hotelId': hotel.id,
      'hotelName': hotel.name,
      'guestName': guestName,
      'phoneNumber': phoneNumber,
      'checkIn': Timestamp.fromDate(checkIn),
      'guests': guests,
      'roomType': roomType,
      'breakfast': breakfast,
      'pricePerNight': hotel.price,
      'status': 'confirmed',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return document.id;
  }
}
