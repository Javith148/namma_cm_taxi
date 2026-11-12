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
