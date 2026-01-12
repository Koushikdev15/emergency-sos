import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';
import '../services/places_service.dart';

class NearbyPlacesScreen extends StatefulWidget {
  const NearbyPlacesScreen({super.key});

  @override
  State<NearbyPlacesScreen> createState() => _NearbyPlacesScreenState();
}

class _NearbyPlacesScreenState extends State<NearbyPlacesScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  List<Place> _policeStations = [];
  List<Place> _hospitals = [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _fetchPlaces();
  }

  Future<void> _fetchPlaces() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Check permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw 'Location permissions are denied';
        }
      }
      
      if (permission == LocationPermission.deniedForever) {
        throw 'Location permissions are permanently denied';
      }

      Position position = await Geolocator.getCurrentPosition();

      // Fetch parallel
      final results = await Future.wait([
        PlacesService.searchNearby(position, 'police'),
        PlacesService.searchNearby(position, 'hospital'),
      ]);

      if (mounted) {
        setState(() {
          _policeStations = results[0];
          _hospitals = results[1];
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = e.toString();
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("Nearby Help"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: Colors.redAccent,
          tabs: const [
            Tab(icon: Icon(Icons.local_police), text: "Police"),
            Tab(icon: Icon(Icons.local_hospital), text: "Hospitals"),
          ],
        ),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.error_outline, color: Colors.red, size: 48),
                      const SizedBox(height: 16),
                      Text(_error!, style: const TextStyle(color: Colors.white)),
                      const SizedBox(height: 16),
                      ElevatedButton(
                        onPressed: _fetchPlaces,
                        child: const Text("Retry"),
                      )
                    ],
                  ),
                )
              : TabBarView(
                  controller: _tabController,
                  children: [
                    _buildPlaceList(_policeStations, Icons.local_police, Colors.blue),
                    _buildPlaceList(_hospitals, Icons.local_hospital, Colors.red),
                  ],
                ),
    );
  }

  Widget _buildPlaceList(List<Place> places, IconData icon, Color color) {
    if (places.isEmpty) {
      return Center(
          child: Text("No nearby places found.", style: TextStyle(color: Colors.white54)));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: places.length,
      itemBuilder: (context, index) {
        final place = places[index];
        return Card(
          color: const Color(0xFF1E293B),
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: CircleAvatar(
              backgroundColor: color.withOpacity(0.2),
              child: Icon(icon, color: color, size: 20),
            ),
            title: Text(
              place.name,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              place.address,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white70),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                 IconButton(
                  icon: const Icon(Icons.directions, color: Colors.blueAccent),
                  onPressed: () => _launchMap(place.lat, place.lon),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _launchMap(double lat, double lon) async {
    final uri = Uri.parse("geo:$lat,$lon?q=$lat,$lon");
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else {
        // Fallback to web map
       await launchUrl(Uri.parse("https://www.google.com/maps/search/?api=1&query=$lat,$lon"), mode: LaunchMode.externalApplication);
    }
  }
}
