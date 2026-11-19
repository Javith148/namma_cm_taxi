import 'package:flutter/material.dart';

class VehicleModel {
  final String id;
  final String name;
  final String tag;
  final String capacity;
  final double basePrice;
  final int etaMinutes;
  final IconData icon;
  final String? imageAsset;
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
    this.imageAsset,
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
      imageAsset: 'assets/vehicles/auto_3d.png',
      description: 'Quick & affordable city rides with meter guarantee',
      isPopular: true,
    ),
    const VehicleModel(
      id: 'mini_cab',
      name: 'Mini Cab',
      tag: 'Pocket Friendly',
      capacity: '4 seats',
      basePrice: 110.0,
      etaMinutes: 4,
      icon: Icons.directions_car,
      imageAsset: 'assets/vehicles/mini_cab_3d.png',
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
      imageAsset: 'assets/vehicles/prime_sedan_3d.png',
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
      imageAsset: 'assets/vehicles/suv_xl_3d.png',
      description: 'Extra luggage and legroom for group outings',
    ),
  ];
}
