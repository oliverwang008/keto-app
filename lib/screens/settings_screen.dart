import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F7FA),
      appBar: AppBar(
        title: const Text('Settings'),
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF1A1A1A),
        elevation: 0,
        surfaceTintColor: Colors.transparent,
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: const [
          _SectionHeader(title: 'About'),
          SizedBox(height: 12),
          _AboutTile(
            icon: Icons.eco,
            title: 'Keto Diary',
            subtitle: 'Version 1.0.0',
          ),
          _AboutTile(
            icon: Icons.track_changes,
            title: 'Daily Targets',
            subtitle:
                '2,000 kcal · 150g protein · 50g carbs · 150g fat · 25g fiber',
          ),
          _AboutTile(
            icon: Icons.lock_outline,
            title: 'Privacy',
            subtitle:
                'All meal photos and data are stored locally on your device.',
          ),
          _AboutTile(
            icon: Icons.cloud_outlined,
            title: 'AI Service',
            subtitle:
                'Powered by GPT-5.4 via a secure cloud backend. No API key required.',
          ),
          _AboutTile(
            icon: Icons.location_on_outlined,
            title: 'Server Region',
            subtitle: 'Singapore (asia-southeast1) — Google Cloud Run',
          ),
        ],
      ),
    );
  }
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader({required this.title});

  @override
  Widget build(BuildContext context) {
    return Text(
      title.toUpperCase(),
      style: const TextStyle(
        color: Color(0xFF4CAF50),
        fontSize: 11,
        fontWeight: FontWeight.bold,
        letterSpacing: 1.2,
      ),
    );
  }
}

class _AboutTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _AboutTile({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding:
          const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFEEEEEE)),
      ),
      child: Row(
        children: [
          Icon(icon, color: const Color(0xFF4CAF50), size: 20),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        color: Color(0xFF1A1A1A),
                        fontSize: 14,
                        fontWeight: FontWeight.w600)),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: TextStyle(
                        color: Colors.grey[500], fontSize: 12)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
