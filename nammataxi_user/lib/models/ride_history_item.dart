import 'dart:convert';

class RideHistoryItem {
  final String id;
  final String rideOtp;
  final String vehicleId;
  final String vehicleName;
  final String vehicleNumber;
  final String driverName;
  final String pickupLocation;
  final String dropLocation;
  final int fare;
  final double distanceKm;
  final String paymentMethod;
  final String? paymentId;
  final int rating;
  final List<String> compliments;
  final DateTime completedAt;
  final String status; // Strictly 'Completed'

  RideHistoryItem({
    required this.id,
    required this.rideOtp,
    required this.vehicleId,
    required this.vehicleName,
    required this.vehicleNumber,
    required this.driverName,
    required this.pickupLocation,
    required this.dropLocation,
    required this.fare,
    required this.distanceKm,
    required this.paymentMethod,
    this.paymentId,
    this.rating = 5,
    this.compliments = const [],
    required this.completedAt,
    this.status = 'Completed',
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'rideOtp': rideOtp,
      'vehicleId': vehicleId,
      'vehicleName': vehicleName,
      'vehicleNumber': vehicleNumber,
      'driverName': driverName,
      'pickupLocation': pickupLocation,
      'dropLocation': dropLocation,
      'fare': fare,
      'distanceKm': distanceKm,
      'paymentMethod': paymentMethod,
      'paymentId': paymentId,
      'rating': rating,
      'compliments': compliments,
      'completedAt': completedAt.toIso8601String(),
      'status': status,
    };
  }

  factory RideHistoryItem.fromMap(Map<String, dynamic> map) {
    return RideHistoryItem(
      id: map['id']?.toString() ??
          'RIDE_${DateTime.now().millisecondsSinceEpoch}',
      rideOtp: map['rideOtp']?.toString() ?? '',
      vehicleId: map['vehicleId']?.toString() ?? 'auto',
      vehicleName: map['vehicleName']?.toString() ?? 'Namma Auto',
      vehicleNumber: map['vehicleNumber']?.toString() ?? 'TN 09 BK 4521',
      driverName: map['driverName']?.toString() ?? 'Driver',
      pickupLocation: map['pickupLocation']?.toString() ?? 'Pickup Location',
      dropLocation: map['dropLocation']?.toString() ?? 'Drop Location',
      fare: (map['fare'] as num?)?.toInt() ?? 0,
      distanceKm: (map['distanceKm'] as num?)?.toDouble() ?? 1.8,
      paymentMethod: map['paymentMethod']?.toString() ?? 'Cash to Driver',
      paymentId: map['paymentId']?.toString(),
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      compliments: (map['compliments'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      completedAt: map['completedAt'] != null
          ? DateTime.tryParse(map['completedAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      status: map['status']?.toString() ?? 'Completed',
    );
  }

  String toJson() => jsonEncode(toMap());

  factory RideHistoryItem.fromJson(String source) =>
      RideHistoryItem.fromMap(jsonDecode(source) as Map<String, dynamic>);
}

