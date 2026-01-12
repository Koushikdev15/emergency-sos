class SosEvent {
  final String timestamp;
  final String status;
  final double lat;
  final double lon;
  final String mapUrl;

  SosEvent({
    required this.timestamp,
    required this.status,
    required this.lat,
    required this.lon,
    required this.mapUrl,
  });

  factory SosEvent.fromJson(Map<String, dynamic> json) {
    return SosEvent(
      timestamp: json['timestamp'] ?? '',
      status: json['status'] ?? 'Unknown',
      lat: (json['lat'] ?? 0.0).toDouble(),
      lon: (json['lon'] ?? 0.0).toDouble(),
      mapUrl: json['map_url'] ?? '',
    );
  }
}
