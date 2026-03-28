import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../theme/app_theme.dart';

class CropManagementScreen extends StatefulWidget {
  const CropManagementScreen({super.key});

  @override
  State<CropManagementScreen> createState() => _CropManagementScreenState();
}

class _CropManagementScreenState extends State<CropManagementScreen> {
  List<Map<String, dynamic>>? _approvedPlan;
  String? _approvedCrop;
  String? _approvedDate;
  String? _farmCrop;
  double _landSize = 0;
  String _irrigationType = '';

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    final planJson = prefs.getString('approved_planner');
    
    setState(() {
      if (planJson != null) {
        final decoded = jsonDecode(planJson) as List;
        _approvedPlan = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
      }
      _approvedCrop = prefs.getString('approved_crop');
      _approvedDate = prefs.getString('approved_date');
      _farmCrop = prefs.getString('crop_to_plant') ?? 'Rice';
      _landSize = prefs.getDouble('land_size') ?? 0;
      _irrigationType = prefs.getString('irrigation_type') ?? 'Drip';
    });
  }

  String _formatDate(String? iso) {
    if (iso == null) return '';
    try {
      final date = DateTime.parse(iso);
      return '${date.day}/${date.month}/${date.year}';
    } catch (_) {
      return '';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => _loadData(),
          color: AppTheme.primaryGreen,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                _buildHeader(),

                // Farm summary card
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: _FarmSummaryCard(
                    crop: _farmCrop ?? 'Not set',
                    landSize: _landSize,
                    irrigation: _irrigationType,
                  ),
                ),

                // Approved plan section
                if (_approvedPlan != null && _approvedPlan!.isNotEmpty) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Row(
                      children: [
                        const Text(
                          'AI-APPROVED CROP PLAN',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: AppTheme.primaryGreen,
                            letterSpacing: 1.5,
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.green.shade50,
                            borderRadius: BorderRadius.circular(20),
                            border: Border.all(color: Colors.green.shade200),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              const Icon(Icons.check_circle,
                                  size: 12, color: AppTheme.primaryGreen),
                              const SizedBox(width: 4),
                              Text(
                                'Active • ${_formatDate(_approvedDate)}',
                                style: const TextStyle(
                                  color: AppTheme.primaryGreen,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: _ApprovedPlanCard(
                      plan: _approvedPlan!,
                      crop: _approvedCrop ?? _farmCrop ?? 'Crop',
                    ),
                  ),
                ] else ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: _NoPlanCard(),
                  ),
                ],

                // Section title
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Text(
                    'CROP STATUS TRACKER',
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),

                // Crop cards
                _buildCropCard(
                  name: _farmCrop ?? 'Rice',
                  emoji: _cropEmoji(_farmCrop),
                  sector: 'Main Field',
                  progress: 0.45,
                  status: 'Growing',
                  planted: 'Mar 01, 2026',
                  harvest: 'Jul 01, 2026',
                ),
                _buildCropCard(
                  name: 'Organic Wheat',
                  emoji: '🌾',
                  sector: 'Field B',
                  progress: 0.80,
                  status: 'Almost Ready',
                  planted: 'Nov 15, 2025',
                  harvest: 'Apr 15, 2026',
                  isAlert: true,
                ),
                _buildCropCard(
                  name: 'Vegetables',
                  emoji: '🥬',
                  sector: 'Kitchen Garden',
                  progress: 0.30,
                  status: 'Germinating',
                  planted: 'Mar 20, 2026',
                  harvest: 'Jun 01, 2026',
                ),

                const SizedBox(height: 32),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _cropEmoji(String? crop) {
    if (crop == null) return '🌾';
    final c = crop.toLowerCase();
    if (c.contains('rice') || c.contains('paddy')) return '🌾';
    if (c.contains('wheat')) return '🌾';
    if (c.contains('maize') || c.contains('corn')) return '🌽';
    if (c.contains('soy')) return '🫘';
    if (c.contains('cotton')) return '🌸';
    if (c.contains('sugarcane')) return '🎋';
    if (c.contains('tomato')) return '🍅';
    if (c.contains('potato')) return '🥔';
    return '🌱';
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'मेरा खेत',
                  style: TextStyle(
                    fontSize: 13,
                    color: AppTheme.primaryGreen,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Crop Management',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.dividerColor),
            ),
            child: const Icon(Icons.refresh_rounded,
                size: 20, color: AppTheme.textColor),
          ),
        ],
      ),
    );
  }

  Widget _buildCropCard({
    required String name,
    required String emoji,
    required String sector,
    required double progress,
    required String status,
    required String planted,
    required String harvest,
    bool isAlert = false,
  }) {
    final color = isAlert ? Colors.orange : AppTheme.primaryGreen;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.dividerColor),
        ),
        child: Padding(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          name,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Text(
                          sector,
                          style: const TextStyle(
                            color: AppTheme.subtitleColor,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: color.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      status,
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Growth Progress',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w500),
                  ),
                  Text(
                    '${(progress * 100).toInt()}%',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: color,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey.shade100,
                  color: color,
                  minHeight: 10,
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  _infoChip('🌱 Planted', planted),
                  const SizedBox(width: 12),
                  _infoChip('🌾 Harvest', harvest),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _infoChip(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: AppTheme.backgroundColor,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: AppTheme.subtitleColor)),
            const SizedBox(height: 2),
            Text(value, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// FARM SUMMARY CARD
// ─────────────────────────────────────────────
class _FarmSummaryCard extends StatelessWidget {
  final String crop;
  final double landSize;
  final String irrigation;

  const _FarmSummaryCard({
    required this.crop,
    required this.landSize,
    required this.irrigation,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.darkCard, AppTheme.darkCardLight],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          const Text('🏡', style: TextStyle(fontSize: 36)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'My Farm Profile',
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12,
                  ),
                ),
                Text(
                  crop,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '$landSize Acres',
                style: const TextStyle(
                  color: AppTheme.harvestGold,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                irrigation,
                style: const TextStyle(color: Colors.white60, fontSize: 12),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// APPROVED PLAN CARD (Hackathon star feature)
// ─────────────────────────────────────────────
class _ApprovedPlanCard extends StatelessWidget {
  final List<Map<String, dynamic>> plan;
  final String crop;

  const _ApprovedPlanCard({required this.plan, required this.crop});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGreen.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
              ),
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                const Text('📋', style: TextStyle(fontSize: 22)),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'AI Approved Plan',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                      Text(
                        'For: $crop',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.verified, color: Colors.white70),
              ],
            ),
          ),

          // Timeline
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: plan.asMap().entries.map((entry) {
                final i = entry.key;
                final item = entry.value;
                final isLast = i == plan.length - 1;
                return _TimelineItem(
                  month: item['month'] ?? (i + 1),
                  step: item['step'] ?? '',
                  isLast: isLast,
                );
              }).toList(),
            ),
          ),

          // Action row
          Container(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: _ActionChip(emoji: '💬', label: 'WhatsApp Alert'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionChip(emoji: '🔔', label: 'Push Alert'),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _ActionChip(emoji: '📲', label: 'SMS Alert'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _TimelineItem extends StatelessWidget {
  final int month;
  final String step;
  final bool isLast;

  const _TimelineItem({
    required this.month,
    required this.step,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
                  ),
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '$month',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                Expanded(
                  child: Container(width: 2, color: AppTheme.dividerColor),
                ),
            ],
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Month $month',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppTheme.primaryGreen,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    step,
                    style: const TextStyle(
                      fontSize: 14,
                      color: AppTheme.subtitleColor,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionChip extends StatelessWidget {
  final String emoji;
  final String label;
  const _ActionChip({required this.emoji, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.2)),
      ),
      child: Column(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(height: 2),
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.primaryGreen,
              fontSize: 9,
              fontWeight: FontWeight.bold,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// NO PLAN CARD
// ─────────────────────────────────────────────
class _NoPlanCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppTheme.harvestGold.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.harvestGold.withValues(alpha: 0.3)),
      ),
      child: Column(
        children: [
          const Text('📋', style: TextStyle(fontSize: 40)),
          const SizedBox(height: 12),
          const Text(
            'No Approved Plan Yet',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(
            'Go to the Insights tab, get AI advice, and approve the monthly plan to see it here.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, height: 1.5, fontSize: 13),
          ),
        ],
      ),
    );
  }
}
