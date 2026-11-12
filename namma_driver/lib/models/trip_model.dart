class TripModel {
  final String id;
  final String passengerName;
  final String passengerPhone;
  final String pickupAddress;
  final String dropAddress;
  final double fare;
  final double distanceKm;
  final int durationMins;
  final String paymentMode;
  final DateTime dateTime;
  final String status;
  final double rating;

  const TripModel({
    required this.id,
    required this.passengerName,
    required this.passengerPhone,
    required this.pickupAddress,
    required this.dropAddress,
    required this.fare,
    required this.distanceKm,
    required this.durationMins,
    required this.paymentMode,
    required this.dateTime,
    this.status = 'Completed',
    this.rating = 5.0,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'passenger_name': passengerName,
      'passenger_phone': passengerPhone,
      'pickup_address': pickupAddress,
      'drop_address': dropAddress,
      'fare': fare,
      'distance_km': distanceKm,
      'duration_mins': durationMins,
      'payment_mode': paymentMode,
      'date_time': dateTime.toIso8601String(),
      'status': status,
      'rating': rating,
    };
  }

  factory TripModel.fromJson(Map<String, dynamic> json) {
    return TripModel(
      id: json['id'] as String? ?? '',
      passengerName: json['passenger_name'] as String? ?? 'Passenger',
      passengerPhone: json['passenger_phone'] as String? ?? '',
      pickupAddress: json['pickup_address'] as String? ?? '',
      dropAddress: json['drop_address'] as String? ?? '',
      fare: (json['fare'] as num?)?.toDouble() ?? 0.0,
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0.0,
      durationMins: (json['duration_mins'] as num?)?.toInt() ?? 0,
      paymentMode: json['payment_mode'] as String? ?? 'Cash',
      dateTime: json['date_time'] != null
          ? DateTime.tryParse(json['date_time'] as String) ?? DateTime.now()
          : DateTime.now(),
      status: json['status'] as String? ?? 'Completed',
      rating: (json['rating'] as num?)?.toDouble() ?? 5.0,
    );
  }
}
