class Lawyer {
  const Lawyer({
    required this.id,
    required this.name,
    required this.specialization,
    required this.phone,
    required this.bio,
    required this.lat,
    required this.lng,
    required this.rating,
  });

  final String id;
  final String name;
  final String specialization;
  final String phone;
  final String bio;
  final double lat;
  final double lng;
  final double rating;

  factory Lawyer.fromJson(Map<String, dynamic> json) {
    return Lawyer(
      id: json['id']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      specialization: json['specialization']?.toString() ?? '',
      phone: json['phone']?.toString() ?? '',
      bio: json['bio']?.toString() ?? '',
      lat: (json['lat'] as num?)?.toDouble() ?? 0,
      lng: (json['lng'] as num?)?.toDouble() ?? 0,
      rating: (json['rating'] as num?)?.toDouble() ?? 0,
    );
  }
}
