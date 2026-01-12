import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:flutter/foundation.dart';

class Place {
  final String name;
  final String address;
  final double lat;
  final double lon;
  final String type; // 'hospital', 'police'

  Place({
    required this.name,
    required this.address,
    required this.lat,
    required this.lon,
    required this.type,
  });

  factory Place.fromJson(Map<String, dynamic> json, String type) {
    return Place(
      name: json['name'] ?? json['display_name']?.split(',')[0] ?? 'Unknown',
      address: json['display_name'] ?? 'No address available',
      lat: double.parse(json['lat']),
      lon: double.parse(json['lon']),
      type: type,
    );
  }
}

class PlacesService {
  
  static Future<List<Place>> searchNearby(Position position, String amenity) async {
    final List<Place> places = [];
    
    // Using OSM Nominatim
    // Note: User Agent is required by OSM usage policy.
    // Query box is roughly 5-10km. 
    // Easier way: search nearby point.
    
    final url = Uri.parse(
        'https://nominatim.openstreetmap.org/search'
        '?format=json'
        '&q=$amenity'
        '&limit=10'
        '&lat=${position.latitude}'
        '&lon=${position.longitude}'
        '&radius=5000' // not strictly supported by search endpoint same as 'nearby', but helps rank
    );

    try {
      final response = await http.get(
        url,
         headers: {
             'User-Agent': 'StaySafeSOS/1.0',
             'Referer': 'https://github.com/Koushikdev15/emergency-sos',
         },
      );
      
      if (response.statusCode == 200) {
        final List<dynamic> data = jsonDecode(response.body);
        places.addAll(data.map((json) => Place.fromJson(json, amenity)).toList());
      } else {
        // Silently handle error or log to debug console only
        debugPrint("API Error: ${response.statusCode}");
      }
    } catch (e) {
      // Handle error nicely
      print("Error fetching places: $e");
    }
    
    return places;
  }
}
