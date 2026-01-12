import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:ui'; // For BackdropFilter

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with SingleTickerProviderStateMixin {
  static const platform = MethodChannel('com.staysafe.sos/service_channel');
  bool _isServiceRunning = false;
  late AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _toggleService(bool value) async {
    if (value) {
      if (await _requestPermissions()) {
        try {
          await platform.invokeMethod('startService');
          setState(() => _isServiceRunning = true);
        } catch (e) {
          debugPrint("Error starting service: $e");
        }
      } else {
        if (mounted) {
            ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                content: Text("Permissions required"), backgroundColor: Colors.red));
        }
      }
    } else {
      try {
        await platform.invokeMethod('stopService');
        setState(() => _isServiceRunning = false);
      } catch (e) {
        debugPrint("Error stopping service: $e");
      }
    }
  }

  Future<bool> _requestPermissions() async {
    Map<Permission, PermissionStatus> statuses = await [
      Permission.location,
      Permission.sms,
      Permission.notification,
    ].request();

    if (statuses[Permission.location]!.isGranted) {
         // Best practice: Check background location separately if needed
    }
    return statuses[Permission.location]!.isGranted && statuses[Permission.sms]!.isGranted;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.white70),
            onPressed: () => Navigator.pushNamed(context, '/settings'),
          ),
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color(0xFF0F172A), // Dark Blue
              Color(0xFF312E81), // Deep Indigo
              Color(0xFF4C1D95), // Deep Purple
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              const SizedBox(height: 40),
              // --- Central Shield ---
              Expanded(
                flex: 3,
                child: Center(
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      // Pulsing Rings (Only if active)
                      if (_isServiceRunning) ...[
                        _buildRing(300, 0.2),
                        _buildRing(250, 0.4),
                        _buildRing(200, 0.6),
                      ],
                      // Main Shield
                      Container(
                        width: 160,
                        height: 180,
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [Color(0xFF6366F1), Color(0xFF4338CA)],
                          ),
                          borderRadius: BorderRadius.circular(20),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF6366F1).withOpacity(0.5),
                              blurRadius: 30,
                              spreadRadius: 5,
                            )
                          ],
                        ),
                        child: const Icon(
                          Icons.shield_rounded,
                          size: 80,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // --- Status Text ---
              Column(
                children: [
                  Text(
                    _isServiceRunning ? "System Active" : "System Paused",
                    style: const TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _isServiceRunning
                        ? "Double tap back of phone to trigger"
                        : "Tap below to activate protection",
                    style: const TextStyle(color: Colors.white60),
                  ),
                ],
              ),
              const Spacer(),

              // --- Toggle Button ---
              GestureDetector(
                onTap: () => _toggleService(!_isServiceRunning),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 16),
                  decoration: BoxDecoration(
                    color: _isServiceRunning
                        ? Colors.white.withOpacity(0.1)
                        : const Color(0xFFEF4444),
                    borderRadius: BorderRadius.circular(30),
                    border: Border.all(
                      color: _isServiceRunning ? Colors.white30 : Colors.redAccent,
                    ),
                  ),
                  child: Text(
                    _isServiceRunning ? "DEACTIVATE" : "ACTIVATE SOS ENGINE",
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 40),

              // --- Bottom Actions ---
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(context, Icons.history, "History", '/history', Colors.orangeAccent),
                    _buildActionButton(context, Icons.group, "Contacts", '/contacts', Colors.blueAccent),
                    _buildActionButton(context, Icons.map, "Nearby", '/nearby', Colors.greenAccent),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context, IconData icon, String label, String route, Color color) {
    return GestureDetector(
      onTap: () => Navigator.pushNamed(context, route),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: color.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.5)),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 12, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }
  Widget _buildRing(double size, double opacity) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Container(
          width: size + (_controller.value * 20),
          height: size + (_controller.value * 20),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: const Color(0xFF6366F1).withOpacity((1 - _controller.value) * opacity),
              width: 2,
            ),
          ),
        );
      },
    );
  }

  Widget _buildStatusItem(IconData icon, String label, Color color) {
    return Row(
      children: [
        Icon(icon, color: color, size: 20),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontWeight: FontWeight.w500),
        ),
      ],
    );
  }
}
