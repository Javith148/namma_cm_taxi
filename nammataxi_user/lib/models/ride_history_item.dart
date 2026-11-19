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
  final String? userPhone;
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
    this.userPhone,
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
      'userPhone': userPhone,
      'rating': rating,
      'compliments': compliments,
      'completedAt': completedAt.toIso8601String(),
      'status': status,
    };
  }

  factory RideHistoryItem.fromMap(Map<String, dynamic> map) {
    // Compliments parsing
    List<String> parsedCompliments = const [];
    if (map['compliments'] is List) {
      parsedCompliments = (map['compliments'] as List).map((e) => e.toString()).toList();
    } else if (map['compliments'] is String && map['compliments'].toString().trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(map['compliments'].toString());
        if (decoded is List) {
          parsedCompliments = decoded.map((e) => e.toString()).toList();
        }
      } catch (_) {}
    }

    // Date parsing
    DateTime parsedDate = DateTime.now();
    final rawDate = map['completed_at'] ?? map['completedAt'] ?? map['created_at'] ?? map['updated_at'];
    if (rawDate != null) {
      parsedDate = DateTime.tryParse(rawDate.toString()) ?? DateTime.now();
    }

    // Status formatting
    final rawStatus = map['status']?.toString() ?? 'Completed';
    final formattedStatus = rawStatus.isEmpty
        ? 'Completed'
        : rawStatus[0].toUpperCase() + rawStatus.substring(1).toLowerCase();

    return RideHistoryItem(
      id: map['booking_id']?.toString() ??
          map['id']?.toString() ??
          'RIDE_${DateTime.now().millisecondsSinceEpoch}',
      rideOtp: map['otp']?.toString() ?? map['rideOtp']?.toString() ?? '',
      vehicleId: map['vehicle_type_slug']?.toString() ?? map['vehicleId']?.toString() ?? 'auto',
      vehicleName: map['vehicle_category']?.toString() ?? map['vehicleName']?.toString() ?? 'Namma Cab',
      vehicleNumber: map['vehicle_number']?.toString() ?? map['vehicleNumber']?.toString() ?? 'TN 09 BK 4521',
      driverName: map['driver_name']?.toString() ?? map['driverName']?.toString() ?? 'Assigned Driver',
      pickupLocation: map['pickup_address']?.toString() ?? map['pickupLocation']?.toString() ?? 'Pickup Location',
      dropLocation: map['drop_address']?.toString() ?? map['dropLocation']?.toString() ?? 'Drop Location',
      fare: (map['fare_amount'] as num?)?.toInt() ?? (map['fare'] as num?)?.toInt() ?? 0,
      distanceKm: (map['distance_km'] as num?)?.toDouble() ?? (map['distanceKm'] as num?)?.toDouble() ?? 1.8,
      paymentMethod: map['payment_method']?.toString() ?? map['paymentMethod']?.toString() ?? 'Cash to Driver',
      paymentId: map['payment_id']?.toString() ?? map['paymentId']?.toString(),
      userPhone: map['user_phone']?.toString() ?? map['userPhone']?.toString(),
      rating: (map['rating'] as num?)?.toInt() ?? 5,
      compliments: parsedCompliments,
      completedAt: parsedDate,
      status: formattedStatus,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory RideHistoryItem.fromJson(String source) =>
      RideHistoryItem.fromMap(jsonDecode(source) as Map<String, dynamic>);
}

