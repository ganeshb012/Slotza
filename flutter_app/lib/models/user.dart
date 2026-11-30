class SlotzaUser {
  final int id;
  final String name;
  final String? email;
  final String? phone;
  final String role;
  final String preferredLanguage;
  final String? vehicleNumber;

  SlotzaUser({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    required this.role,
    required this.preferredLanguage,
    this.vehicleNumber,
  });

  factory SlotzaUser.fromJson(Map<String, dynamic> json) {
    return SlotzaUser(
      id: json['id'] as int,
      name: (json['name'] ?? '') as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      role: (json['role'] ?? 'customer') as String,
      preferredLanguage: (json['preferred_language'] ?? 'en') as String,
      vehicleNumber: json['vehicle_number'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'email': email,
        'phone': phone,
        'role': role,
        'preferred_language': preferredLanguage,
        'vehicle_number': vehicleNumber,
      };
}
