enum RideStatus {
  none,
  incoming,
  accepted,
  arrived,
  inProgress,
  completed,
  cancelled,
}

class RideRequestModel {
  final String id;
  final String passengerName;
  final String passengerPhone;
  final double passengerRating;
  final String pickupAddress;
  final String dropAddress;
  final double pickupLat;
  final double pickupLng;
  final double dropLat;
  final double dropLng;
  final double distanceKm;
  final double pickupDistanceKm;
  final int pickupEtaMins;
  final double fare;
  final String paymentMethod;
  final String otp;
  final String vehicleCategory;
  final RideStatus status;
  final DateTime timestamp;

  const RideRequestModel({
    required this.id,
    required this.passengerName,
    required this.passengerPhone,
    this.passengerRating = 4.8,
    required this.pickupAddress,
    required this.dropAddress,
    required this.pickupLat,
    required this.pickupLng,
    required this.dropLat,
    required this.dropLng,
    required this.distanceKm,
    required this.pickupDistanceKm,
    required this.pickupEtaMins,
    required this.fare,
    this.paymentMethod = 'UPI (GPay / PhonePe)',
    this.otp = '7392',
    this.vehicleCategory = 'Daily Ride (Mini Cab)',
    this.status = RideStatus.incoming,
    required this.timestamp,
  });

  RideRequestModel copyWith({
    String? id,
    String? passengerName,
    String? passengerPhone,
    double? passengerRating,
    String? pickupAddress,
    String? dropAddress,
    double? pickupLat,
    double? pickupLng,
    double? dropLat,
    double? dropLng,
    double? distanceKm,
    double? pickupDistanceKm,
    int? pickupEtaMins,
    double? fare,
    String? paymentMethod,
    String? otp,
    String? vehicleCategory,
    RideStatus? status,
    DateTime? timestamp,
  }) {
    return RideRequestModel(
      id: id ?? this.id,
      passengerName: passengerName ?? this.passengerName,
      passengerPhone: passengerPhone ?? this.passengerPhone,
      passengerRating: passengerRating ?? this.passengerRating,
      pickupAddress: pickupAddress ?? this.pickupAddress,
      dropAddress: dropAddress ?? this.dropAddress,
      pickupLat: pickupLat ?? this.pickupLat,
      pickupLng: pickupLng ?? this.pickupLng,
      dropLat: dropLat ?? this.dropLat,
      dropLng: dropLng ?? this.dropLng,
      distanceKm: distanceKm ?? this.distanceKm,
      pickupDistanceKm: pickupDistanceKm ?? this.pickupDistanceKm,
      pickupEtaMins: pickupEtaMins ?? this.pickupEtaMins,
      fare: fare ?? this.fare,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      otp: otp ?? this.otp,
      vehicleCategory: vehicleCategory ?? this.vehicleCategory,
      status: status ?? this.status,
      timestamp: timestamp ?? this.timestamp,
    );
  }

  factory RideRequestModel.fromJson(Map<String, dynamic> json) {
    final statusStr = (json['status'] ?? 'searching').toString().toLowerCase();
    RideStatus mappedStatus = RideStatus.incoming;
    if (statusStr == 'accepted') mappedStatus = RideStatus.accepted;
    if (statusStr == 'arrived') mappedStatus = RideStatus.arrived;
    if (statusStr == 'started' || statusStr == 'in_progress') mappedStatus = RideStatus.inProgress;
    if (statusStr == 'completed') mappedStatus = RideStatus.completed;
    if (statusStr == 'cancelled') mappedStatus = RideStatus.cancelled;

    return RideRequestModel(
      id: (json['booking_id'] ?? json['id'] ?? '').toString(),
      passengerName: (json['user_name'] ?? 'Passenger').toString(),
      passengerPhone: (json['user_phone'] ?? '').toString(),
      passengerRating: double.tryParse(json['passenger_rating']?.toString() ?? '') ?? 4.9,
      pickupAddress: (json['pickup_address'] ?? '').toString(),
      dropAddress: (json['drop_address'] ?? '').toString(),
      pickupLat: double.tryParse(json['pickup_lat']?.toString() ?? '') ?? 11.0168,
      pickupLng: double.tryParse(json['pickup_lng']?.toString() ?? '') ?? 76.9558,
      dropLat: double.tryParse(json['drop_lat']?.toString() ?? '') ?? 11.0264,
      dropLng: double.tryParse(json['drop_lng']?.toString() ?? '') ?? 77.0125,
      distanceKm: double.tryParse(json['distance_km']?.toString() ?? '') ?? 5.0,
      pickupDistanceKm: double.tryParse(json['pickup_distance_km']?.toString() ?? '') ?? 0.5,
      pickupEtaMins: int.tryParse(json['pickup_eta_mins']?.toString() ?? '') ?? 2,
      fare: double.tryParse(json['fare_amount']?.toString() ?? '') ?? 50.0,
      paymentMethod: (json['payment_method'] ?? 'UPI').toString(),
      otp: (json['otp'] ?? '').toString(),
      vehicleCategory: (json['vehicle_category'] ?? 'Daily Ride (Mini Cab)').toString(),
      status: mappedStatus,
      timestamp: DateTime.tryParse(json['created_at']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}
