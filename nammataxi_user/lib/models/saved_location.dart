class SavedLocation {
  final String id;
  final String title;
  final String address;
  final String tag; // 'home', 'work', 'other'
  final double? latitude;
  final double? longitude;

  SavedLocation({
    required this.id,
    required this.title,
    required this.address,
    required this.tag,
    this.latitude,
    this.longitude,
  });

  SavedLocation copyWith({
    String? id,
    String? title,
    String? address,
    String? tag,
    double? latitude,
    double? longitude,
  }) {
    return SavedLocation(
      id: id ?? this.id,
      title: title ?? this.title,
      address: address ?? this.address,
      tag: tag ?? this.tag,
      latitude: latitude ?? this.latitude,
      longitude: longitude ?? this.longitude,
    );
  }

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'address': address,
    'tag': tag,
    'latitude': latitude,
    'longitude': longitude,
  };

  factory SavedLocation.fromMap(Map<String, dynamic> map) => SavedLocation(
    id: map['id']?.toString() ?? '',
    title: map['title']?.toString() ?? '',
    address: map['address']?.toString() ?? '',
    tag: map['tag']?.toString() ?? 'other',
    latitude: (map['latitude'] as num?)?.toDouble(),
    longitude: (map['longitude'] as num?)?.toDouble(),
  );
}

