import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/sos_event.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<SosEvent> _events = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.reload(); // Force reload from disk to get native updates
    final String? historyJson = prefs.getString('sos_history'); // key: flutter.sos_history
    
    if (historyJson != null && historyJson.isNotEmpty) {
      try {
        final List<dynamic> decoded = jsonDecode(historyJson);
        final List<SosEvent> events = decoded
            .map((e) => SosEvent.fromJson(e as Map<String, dynamic>))
            .toList();
            
        // Sort by timestamp descending (newest first)
        events.sort((a, b) => b.timestamp.compareTo(a.timestamp));

        if (mounted) {
          setState(() => _events = events);
        }
      } catch (e) {
        debugPrint("Error parsing history: $e");
      }
    }
    
    if (mounted) setState(() => _isLoading = false);
  }
  
  Future<void> _clearHistory() async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('sos_history');
      if (mounted) setState(() => _events = []);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("SOS History Log"),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
            if (_events.isNotEmpty)
                IconButton(
                    icon: const Icon(Icons.delete_outline, color: Colors.white70),
                    onPressed: _clearHistory,
                )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _events.isEmpty
              ? Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.history, size: 64, color: Colors.white.withOpacity(0.2)),
                      const SizedBox(height: 16),
                      const Text(
                        "No SOS events recorded yet.",
                        style: TextStyle(color: Colors.white54),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _events.length,
                  itemBuilder: (context, index) {
                    final event = _events[index];
                    return Card(
                      color: const Color(0xFF1E293B),
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getStatusColor(event.status).withOpacity(0.2),
                          child: Icon(
                            _getStatusIcon(event.status),
                            color: _getStatusColor(event.status),
                            size: 20,
                          ),
                        ),
                        title: Text(
                          event.timestamp,
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 4),
                            Text("Status: ${event.status}", style: const TextStyle(color: Colors.white70)),
                            if (event.mapUrl.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8.0),
                                child: InkWell(
                                  onTap: () => launchUrl(Uri.parse(event.mapUrl), mode: LaunchMode.externalApplication),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.map, size: 14, color: Colors.blueAccent),
                                      const SizedBox(width: 4),
                                      Expanded(
                                        child: Text(
                                          "View Location",
                                          style: const TextStyle(color: Colors.blueAccent, decoration: TextDecoration.underline),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status.toLowerCase()) {
      case 'sent': return Colors.greenAccent;
      case 'cancelled': return Colors.orangeAccent;
      case 'failed': return Colors.redAccent;
      default: return Colors.white54;
    }
  }

  IconData _getStatusIcon(String status) {
    switch (status.toLowerCase()) {
      case 'sent': return Icons.check_circle;
      case 'cancelled': return Icons.cancel;
      case 'failed': return Icons.error;
      default: return Icons.info;
    }
  }
}
