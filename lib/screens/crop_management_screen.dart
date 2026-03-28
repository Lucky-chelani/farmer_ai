import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class CropManagementScreen extends StatelessWidget {
  const CropManagementScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeader(),
              const SizedBox(height: 32),
              const Text(
                'The Field Hub',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Text(
                'Tracking 4 active crops across 12 sectors.',
                style: TextStyle(color: AppTheme.subtitleColor),
              ),
              const SizedBox(height: 24),
              _buildCropCard(
                name: 'Winter Wheat',
                sector: 'Sector A1-A4',
                progress: 0.65,
                status: 'Healthy',
                planted: 'Oct 12, 2025',
                harvest: 'Jul 05, 2026',
              ),
              const SizedBox(height: 16),
              _buildCropCard(
                name: 'Organic Kale',
                sector: 'Sector B2',
                progress: 0.85,
                status: 'Ready soon',
                planted: 'Feb 10, 2026',
                harvest: 'Apr 25, 2026',
                isAlert: true,
              ),
              const SizedBox(height: 16),
              _buildCropCard(
                name: 'Spring Barley',
                sector: 'Sector C1-C3',
                progress: 0.30,
                status: 'Germinating',
                planted: 'Mar 01, 2026',
                harvest: 'Aug 15, 2026',
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text(
          'Crop Management',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppTheme.primaryGreen,
          ),
        ),
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: const Icon(Icons.filter_list, size: 20, color: AppTheme.textColor),
        ),
      ],
    );
  }

  Widget _buildCropCard({
    required String name,
    required String sector,
    required double progress,
    required String status,
    required String planted,
    required String harvest,
    bool isAlert = false,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(name, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(sector, style: TextStyle(color: AppTheme.subtitleColor, fontSize: 12)),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: (isAlert ? Colors.orange : AppTheme.primaryGreen).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: isAlert ? Colors.orange : AppTheme.primaryGreen,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Growth Progress', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500)),
                Text('${(progress * 100).toInt()}%', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                backgroundColor: Colors.grey.shade100,
                color: isAlert ? Colors.orange : AppTheme.primaryGreen,
                minHeight: 8,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                _buildInfoColumn('Planted', planted),
                const SizedBox(width: 40),
                _buildInfoColumn('Est. Harvest', harvest),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoColumn(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: 10, color: AppTheme.subtitleColor)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
      ],
    );
  }
}
