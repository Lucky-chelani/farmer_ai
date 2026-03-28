import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../theme/app_theme.dart';
import '../dashboard_screen.dart';

class FarmSetupScreen extends StatefulWidget {
  const FarmSetupScreen({super.key});

  @override
  State<FarmSetupScreen> createState() => _FarmSetupScreenState();
}

class _FarmSetupScreenState extends State<FarmSetupScreen> {
  final _formKey = GlobalKey<FormState>();
  final _landSizeController = TextEditingController();
  final _cropController = TextEditingController();
  final _monthsController = TextEditingController(text: '4');
  String _irrigationType = 'Drip';
  bool _isSaving = false;

  final List<Map<String, String>> _irrigationOptions = [
    {'value': 'drip', 'label': '💧 Drip Irrigation', 'hint': 'टपक सिंचाई'},
    {'value': 'sprinkler', 'label': '🌦️ Sprinkler', 'hint': 'फव्वारा सिंचाई'},
    {'value': 'flood', 'label': '🌊 Flood / Manual', 'hint': 'बाढ़ सिंचाई'},
    {'value': 'rainfed', 'label': '☁️ Rain-fed', 'hint': 'वर्षा आधारित'},
  ];

  final List<Map<String, String>> _commonCrops = [
    {'name': 'Rice', 'emoji': '🌾'},
    {'name': 'Wheat', 'emoji': '🌾'},
    {'name': 'Maize', 'emoji': '🌽'},
    {'name': 'Soybean', 'emoji': '🫘'},
    {'name': 'Cotton', 'emoji': '🌸'},
    {'name': 'Sugarcane', 'emoji': '🎋'},
    {'name': 'Tomato', 'emoji': '🍅'},
    {'name': 'Onion', 'emoji': '🧅'},
  ];

  Future<void> _saveAndContinue() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);

    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble('land_size', double.parse(_landSizeController.text));
    await prefs.setString('irrigation_type', _irrigationType);
    await prefs.setInt('months_to_harvest', int.parse(_monthsController.text));
    await prefs.setString('crop_to_plant', _cropController.text.trim());
    await prefs.setBool('farm_setup_complete', true);

    if (mounted) {
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const DashboardScreen()),
        (route) => false,
      );
    }
  }

  @override
  void dispose() {
    _landSizeController.dispose();
    _cropController.dispose();
    _monthsController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0D3B1F), Color(0xFF1B6B3A)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Top section
              Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '🏡 Setup Your Farm',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 28,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'अपने खेत की जानकारी दें',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.7),
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'This helps our AI give you personalized advice',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.6),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),

              // Form section
              Expanded(
                child: Container(
                  decoration: const BoxDecoration(
                    color: AppTheme.backgroundColor,
                    borderRadius: BorderRadius.only(
                      topLeft: Radius.circular(32),
                      topRight: Radius.circular(32),
                    ),
                  ),
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Form(
                      key: _formKey,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const SizedBox(height: 8),

                          // Land size
                          _buildLabel('📐 Land Size (Acres)', 'जमीन का आकार'),
                          TextFormField(
                            controller: _landSizeController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            inputFormatters: [
                              FilteringTextInputFormatter.allow(RegExp(r'[\d.]')),
                            ],
                            decoration: const InputDecoration(
                              hintText: 'e.g. 2.5 acres',
                              suffixText: 'acres',
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Required';
                              final n = double.tryParse(v);
                              if (n == null || n <= 0) return 'Enter valid size';
                              return null;
                            },
                          ),
                          const SizedBox(height: 20),

                          // Irrigation type
                          _buildLabel('💧 Irrigation Type', 'सिंचाई का प्रकार'),
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            mainAxisSpacing: 10,
                            crossAxisSpacing: 10,
                            childAspectRatio: 2.8,
                            children: _irrigationOptions.map((option) {
                              final isSelected =
                                  _irrigationType == option['value'];
                              return GestureDetector(
                                onTap: () => setState(
                                    () => _irrigationType = option['value']!),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primaryGreen
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primaryGreen
                                          : AppTheme.dividerColor,
                                      width: isSelected ? 2 : 1,
                                    ),
                                  ),
                                  child: Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 12),
                                    child: Column(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          option['label']!,
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 12,
                                            color: isSelected
                                                ? Colors.white
                                                : AppTheme.textColor,
                                          ),
                                        ),
                                        Text(
                                          option['hint']!,
                                          style: TextStyle(
                                            fontSize: 9,
                                            color: isSelected
                                                ? Colors.white70
                                                : AppTheme.subtitleColor,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 20),

                          // Crop selection
                          _buildLabel('🌱 Crop to Plant', 'कौन सी फसल उगाना है'),
                          // Quick select chips
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: _commonCrops.map((c) {
                              final isSelected = _cropController.text == c['name'];
                              return GestureDetector(
                                onTap: () => setState(
                                    () => _cropController.text = c['name']!),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 150),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? AppTheme.primaryGreen
                                        : Colors.white,
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: isSelected
                                          ? AppTheme.primaryGreen
                                          : AppTheme.dividerColor,
                                    ),
                                  ),
                                  child: Text(
                                    '${c['emoji']} ${c['name']}',
                                    style: TextStyle(
                                      color: isSelected
                                          ? Colors.white
                                          : AppTheme.textColor,
                                      fontWeight: FontWeight.w600,
                                      fontSize: 13,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _cropController,
                            decoration: const InputDecoration(
                              hintText: 'Or type crop name...',
                            ),
                            validator: (v) =>
                                v == null || v.isEmpty ? 'Select or type a crop' : null,
                          ),
                          const SizedBox(height: 20),

                          // Months to harvest
                          _buildLabel('📅 Months to Harvest', 'कटाई में कितने महीने'),
                          TextFormField(
                            controller: _monthsController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(
                              hintText: 'e.g. 4',
                              suffixText: 'months',
                            ),
                            validator: (v) {
                              if (v == null || v.isEmpty) return 'Required';
                              final n = int.tryParse(v);
                              if (n == null || n < 1 || n > 24) {
                                return 'Enter 1-24 months';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 40),

                          // CTA button
                          ElevatedButton(
                            onPressed: _isSaving ? null : _saveAndContinue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppTheme.harvestGold,
                              minimumSize: const Size(double.infinity, 58),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                            child: _isSaving
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      color: Colors.white,
                                      strokeWidth: 2.5,
                                    ),
                                  )
                                : const Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Text('🚀', style: TextStyle(fontSize: 20)),
                                      SizedBox(width: 10),
                                      Text(
                                        'Get Personalised AI Advice',
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: Colors.white,
                                        ),
                                      ),
                                    ],
                                  ),
                          ),
                          const SizedBox(height: 16),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String label, String hindi) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
              fontSize: 15,
            ),
          ),
          Text(
            hindi,
            style: const TextStyle(
              fontSize: 11,
              color: AppTheme.primaryGreen,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
