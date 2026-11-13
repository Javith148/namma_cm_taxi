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

  // Pre-configured mock requests for high-fidelity testing
  static RideRequestModel sampleRide = RideRequestModel(
    id: 'TRIP-CM-8821',
    passengerName: 'Karthik Raja',
    passengerPhone: '+91 98765 43210',
    passengerRating: 4.8,
    pickupAddress: '100 Feet Road, Vadapalani, Chennai',
    dropAddress: 'Express Avenue Mall, Royapettah',
    pickupLat: 13.0524,
    pickupLng: 80.2120,
    dropLat: 13.0587,
    dropLng: 80.2641,
    distanceKm: 7.5,
    pickupDistanceKm: 0.8,
    pickupEtaMins: 2,
    fare: 185.0,
    paymentMethod: 'UPI (GPay / PhonePe)',
    otp: '7392',
    vehicleCategory: 'Daily Ride (Mini Cab)',
    status: RideStatus.incoming,
    timestamp: DateTime.now(),
  );

  static List<RideRequestModel> sampleRidesPool = [
    RideRequestModel(
      id: 'TRIP-CM-8821',
      passengerName: 'Karthik Raja',
      passengerPhone: '+91 98765 43210',
      passengerRating: 4.9,
      pickupAddress: 'Vadapalani Metro Station, Chennai',
      dropAddress: 'Express Avenue Mall, Royapettah',
      pickupLat: 13.0524,
      pickupLng: 80.2120,
      dropLat: 13.0587,
      dropLng: 80.2641,
      distanceKm: 7.2,
      pickupDistanceKm: 0.6,
      pickupEtaMins: 2,
      fare: 175.0,
      paymentMethod: 'UPI (GPay / PhonePe)',
      otp: '7392',
      vehicleCategory: 'Daily Ride (Mini Cab)',
      status: RideStatus.incoming,
      timestamp: DateTime.now(),
    ),
    RideRequestModel(
      id: 'TRIP-CM-8822',
      passengerName: 'Priya Sundaram',
      passengerPhone: '+91 98842 11223',
      passengerRating: 4.7,
      pickupAddress: 'T. Nagar Pondy Bazaar, Chennai',
      dropAddress: 'Chennai Central Railway Station',
      pickupLat: 13.0418,
      pickupLng: 80.2341,
      dropLat: 13.0827,
      dropLng: 80.2707,
      distanceKm: 8.5,
      pickupDistanceKm: 1.1,
      pickupEtaMins: 3,
      fare: 210.0,
      paymentMethod: 'Cash',
      otp: '4819',
      vehicleCategory: 'Prime Sedan',
      status: RideStatus.incoming,
      timestamp: DateTime.now(),
    ),
    RideRequestModel(
      id: 'TRIP-CM-8823',
      passengerName: 'Murugan Selvam',
      passengerPhone: '+91 97901 33445',
      passengerRating: 5.0,
      pickupAddress: 'Anna Nagar Roundtana, Chennai',
      dropAddress: 'Chennai International Airport (MAA)',
      pickupLat: 13.0850,
      pickupLng: 80.2100,
      dropLat: 12.9941,
      dropLng: 80.1709,
      distanceKm: 16.4,
      pickupDistanceKm: 1.4,
      pickupEtaMins: 4,
      fare: 460.0,
      paymentMethod: 'UPI (GPay / PhonePe)',
      otp: '9153',
      vehicleCategory: 'Prime Sedan',
      status: RideStatus.incoming,
      timestamp: DateTime.now(),
    ),
  ];
}
