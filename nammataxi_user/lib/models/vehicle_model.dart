import 'package:flutter/material.dart';

class VehicleModel {
  final String id;
  final String name;
  final String tag;
  final String capacity;
  final double basePrice;
  final int etaMinutes;
  final IconData icon;
  final String description;
  final bool isPopular;

  const VehicleModel({
    required this.id,
    required this.name,
    required this.tag,
    required this.capacity,
    required this.basePrice,
    required this.etaMinutes,
    required this.icon,
    required this.description,
    this.isPopular = false,
  });

  static List<VehicleModel> get dummyVehicles => [
    const VehicleModel(
      id: 'auto',
      name: 'Auto',
      tag: 'Affordable',
      capacity: '3 seats',
      basePrice: 55.0,
      etaMinutes: 2,
      icon: Icons.electric_rickshaw,
      description: 'Quick & affordable city rides with meter guarantee',
      isPopular: true,
    ),
    const VehicleModel(
      id: 'bike',
      name: 'Bike',
      tag: 'Fastest',
      capacity: '1 seat',
      basePrice: 29.0,
      etaMinutes: 1,
      icon: Icons.two_wheeler,
      description: 'Beat the traffic in minutes with safety helmet',
    ),
    const VehicleModel(
      id: 'mini_cab',
      name: 'Mini Cab',
      tag: 'Pocket Friendly',
      capacity: '4 seats',
      basePrice: 110.0,
      etaMinutes: 4,
      icon: Icons.directions_car,
      description: 'AC hatchbacks for everyday comfortable travel',
      isPopular: true,
    ),
    const VehicleModel(
      id: 'prime_sedan',
      name: 'Prime Sedan',
      tag: 'Spacious',
      capacity: '4 seats',
      basePrice: 165.0,
      etaMinutes: 5,
      icon: Icons.local_taxi,
      description: 'Spacious sedans with top-rated drivers and boot space',
    ),
    const VehicleModel(
      id: 'suv_xl',
      name: 'Prime SUV',
      tag: 'Family Travel',
      capacity: '6 seats',
      basePrice: 240.0,
      etaMinutes: 7,
      icon: Icons.airport_shuttle,
      description: 'Extra luggage and legroom for group outings',
    ),
    const VehicleModel(
      id: 'car_rental',
      name: 'Car Rental',
      tag: 'Hourly / Multi-stop',
      capacity: 'Flexible',
      basePrice: 350.0,
      etaMinutes: 5,
      icon: Icons.car_rental_rounded,
      description: 'Keep the cab for hours with multiple stops & waiting',
      isPopular: true,
    ),
  ];
}
