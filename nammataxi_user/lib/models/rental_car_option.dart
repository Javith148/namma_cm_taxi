import 'package:flutter/material.dart';

class RentalCarOption {
  final String id;
  final String name;
  final String nameTa;
  final String category;
  final String categoryTa;
  final String carModel;
  final String capacity;
  final int dailyPrice;
  final IconData icon;
  final String tag;
  final String driverName;
  final String vehicleNumber;
  final String driverPhone;

  const RentalCarOption({
    required this.id,
    required this.name,
    required this.nameTa,
    required this.category,
    required this.categoryTa,
    required this.carModel,
    required this.capacity,
    required this.dailyPrice,
    required this.icon,
    this.tag = '',
    this.driverName = 'Suresh Kumar',
    this.vehicleNumber = 'TN 09 BK 4521',
    this.driverPhone = '+919840123456',
  });

  RentalCarOption copyWith({
    int? dailyPrice,
    String? carModel,
    String? capacity,
  }) {
    return RentalCarOption(
      id: id,
      name: name,
      nameTa: nameTa,
      category: category,
      categoryTa: categoryTa,
      carModel: carModel ?? this.carModel,
      capacity: capacity ?? this.capacity,
      dailyPrice: dailyPrice ?? this.dailyPrice,
      icon: icon,
      tag: tag,
      driverName: driverName,
      vehicleNumber: vehicleNumber,
      driverPhone: driverPhone,
    );
  }

  static List<RentalCarOption> get options => const [
    RentalCarOption(
      id: 'rent_hatchback',
      name: 'Hatchback AC',
      nameTa: 'ஹேட்ச்பேக் AC',
      category: 'Mini / City',
      categoryTa: 'மினி / சிட்டி',
      carModel: 'Maruti WagonR / Swift AC',
      capacity: '4 Seats • 2 Bags',
      dailyPrice: 1200,
      icon: Icons.directions_car_rounded,
      tag: 'Budget Friendly',
      driverName: 'Karthik Raja',
      vehicleNumber: 'TN 38 BR 2489',
      driverPhone: '+919840123457',
    ),
    RentalCarOption(
      id: 'rent_sedan',
      name: 'Prime Sedan AC',
      nameTa: 'பிரைம் செடான் AC',
      category: 'Sedan / Comfort',
      categoryTa: 'செடான் / கம்போர்ட்',
      carModel: 'Maruti Dzire / Toyota Etios AC',
      capacity: '4 Seats • 3 Bags • Boot Space',
      dailyPrice: 1600,
      icon: Icons.local_taxi_rounded,
      tag: 'Most Popular',
      driverName: 'Suresh Kumar',
      vehicleNumber: 'TN 09 BK 4521',
      driverPhone: '+919840123456',
    ),
    RentalCarOption(
      id: 'rent_suv',
      name: 'Prime SUV AC',
      nameTa: 'பிரைம் SUV AC',
      category: 'SUV / Family Outing',
      categoryTa: 'SUV / குடும்பப் பயணம்',
      carModel: 'Toyota Innova / Maruti Ertiga AC',
      capacity: '6-7 Seats • 4 Bags • Extra Space',
      dailyPrice: 2400,
      icon: Icons.airport_shuttle_rounded,
      tag: 'Family Favorite',
      driverName: 'Muthu Vel',
      vehicleNumber: 'TN 11 CR 8731',
      driverPhone: '+919840123458',
    ),
    RentalCarOption(
      id: 'rent_luxury',
      name: 'Innova Crysta Luxury',
      nameTa: 'இன்னோவா கிரிஸ்டா லக்ஸரி',
      category: 'Luxury / Outstation',
      categoryTa: 'லக்ஸரி / வெளியூர்',
      carModel: 'Toyota Innova Crysta ZX / Fortuner',
      capacity: '7 Seats • Luxury Captain Seats',
      dailyPrice: 3800,
      icon: Icons.car_rental_rounded,
      tag: 'VIP Chauffeur',
      driverName: 'Saravanan P',
      vehicleNumber: 'TN 07 DZ 9901',
      driverPhone: '+919840123459',
    ),
  ];
}
