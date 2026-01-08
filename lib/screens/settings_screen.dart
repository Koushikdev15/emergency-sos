import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      appBar: AppBar(
        title: const Text("Settings"),
        backgroundColor: Colors.transparent,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSectionHeader("General"),
          _buildSwitchTile("SOS Engine", true, (val) {}),
          _buildActionTile("Vibration Test", Icons.vibration, () {
             // To be implemented: MethodChannel to trigger vibration
             ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Vibration Test Triggered")));
          }),
          
          const SizedBox(height: 20),
          _buildSectionHeader("Sensor Configuration"),
          _buildSliderTile("Sensitivity", 0.7),
          
          const SizedBox(height: 20),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withOpacity(0.15),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFF59E0B).withOpacity(0.5)),
            ),
            child: Row(
              children: [
                const Icon(Icons.warning_amber_rounded, color: Color(0xFFF59E0B)),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Battery Optimization",
                        style: TextStyle(
                            color: Color(0xFFF59E0B),
                            fontWeight: FontWeight.bold),
                      ),
                      Text(
                        "App may be killed in background. Tap to fix.",
                        style: TextStyle(color: Colors.white70, fontSize: 12),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 20),
          _buildSectionHeader("Permissions"),
          _buildPermissionTile("Location Access", true),
          _buildPermissionTile("SMS Access", true),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, left: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildSwitchTile(String title, bool value, Function(bool) onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(color: Colors.white)),
        value: value,
        onChanged: onChanged,
        activeColor: const Color(0xFF6366F1),
      ),
    );
  }

  Widget _buildActionTile(String title, IconData icon, VoidCallback onTap) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        leading: Icon(icon, color: Colors.white70),
        title: Text(title, style: const TextStyle(color: Colors.white)),
        onTap: onTap,
        trailing: const Icon(Icons.chevron_right, color: Colors.white30),
      ),
    );
  }
  
  Widget _buildSliderTile(String title, double value) {
     return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            Text(title, style: const TextStyle(color: Colors.white)),
            Slider(
                value: value, 
                onChanged: (val) {}, 
                activeColor: const Color(0xFF6366F1),
                inactiveColor: Colors.white10,
            ),
            const Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                    Text("Low", style: TextStyle(color: Colors.white30, fontSize: 10)),
                    Text("High", style: TextStyle(color: Colors.white30, fontSize: 10)),
                ],
            )
        ],
      ),
    );
  }

  Widget _buildPermissionTile(String title, bool isGranted) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
      ),
      child: ListTile(
        title: Text(title, style: const TextStyle(color: Colors.white)),
        trailing: Icon(
          isGranted ? Icons.check_circle : Icons.error,
          color: isGranted ? Colors.greenAccent : Colors.redAccent,
        ),
      ),
    );
  }
}
