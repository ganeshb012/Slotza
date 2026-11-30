class AvailabilitySlot {
  final int? id;
  final String? availableDate;
  final String? dayOfWeek;
  final String startTime;
  final String endTime;
  final bool isAvailable;

  AvailabilitySlot({
    this.id,
    this.availableDate,
    this.dayOfWeek,
    required this.startTime,
    required this.endTime,
    required this.isAvailable,
  });

  factory AvailabilitySlot.fromJson(Map<String, dynamic> json) {
    return AvailabilitySlot(
      id: json['id'] as int?,
      availableDate: json['available_date'] as String?,
      dayOfWeek: json['day_of_week'] as String?,
      startTime: (json['start_time'] ?? '06:00') as String,
      endTime: (json['end_time'] ?? '23:00') as String,
      isAvailable: (json['is_available'] ?? true) as bool,
    );
  }
}

class ParkingListing {
  final int id;
  final int? ownerId;
  final String ownerName;
  final String title;
  final String description;
  final String address;
  final String landmark;
  final String city;
  final double latitude;
  final double longitude;
  final String parkingType;
  final String vehicleType;
  final double hourlyRate;
  final int totalSlots;
  final int? availableSlots;
  final String? imageUrl;
  final List<String> amenities;
  final bool isActive;
  final bool isDemo;
  final bool isAvailableNow;
  final double? distanceKm;
  final double commissionRate;
  final List<AvailabilitySlot> availabilitySlots;

  ParkingListing({
    required this.id,
    this.ownerId,
    required this.ownerName,
    required this.title,
    required this.description,
    required this.address,
    required this.landmark,
    required this.city,
    required this.latitude,
    required this.longitude,
    required this.parkingType,
    required this.vehicleType,
    required this.hourlyRate,
    required this.totalSlots,
    this.availableSlots,
    this.imageUrl,
    required this.amenities,
    required this.isActive,
    required this.isDemo,
    required this.isAvailableNow,
    this.distanceKm,
    required this.commissionRate,
    required this.availabilitySlots,
  });

  factory ParkingListing.fromJson(Map<String, dynamic> json) {
    return ParkingListing(
      id: json['id'] as int,
      ownerId: json['owner_id'] as int?,
      ownerName: (json['owner_name'] ?? 'Slotza Host') as String,
      title: (json['title'] ?? '') as String,
      description: (json['description'] ?? '') as String,
      address: (json['address'] ?? '') as String,
      landmark: (json['landmark'] ?? '') as String,
      city: (json['city'] ?? 'Pune') as String,
      latitude: (json['latitude'] as num?)?.toDouble() ?? 18.5204,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 73.8567,
      parkingType: (json['parking_type'] ?? 'covered') as String,
      vehicleType: (json['vehicle_type'] ?? 'car_bike') as String,
      hourlyRate: (json['hourly_rate'] as num).toDouble(),
      totalSlots: (json['total_slots'] as int?) ?? 1,
      availableSlots: json['available_slots'] as int?,
      imageUrl: json['image_url'] as String?,
      amenities: List<String>.from(json['amenities'] ?? const []),
      isActive: (json['is_active'] ?? true) as bool,
      isDemo: (json['is_demo'] ?? false) as bool,
      isAvailableNow: (json['is_available_now'] ?? true) as bool,
      distanceKm: (json['distance_km'] as num?)?.toDouble(),
      commissionRate: (json['commission_rate'] as num?)?.toDouble() ?? 0.12,
      availabilitySlots: (json['availability_slots'] as List<dynamic>? ?? [])
          .map((e) => AvailabilitySlot.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
  }
}
