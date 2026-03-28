import 'package:flutter/material.dart';
import 'dart:convert';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import 'assistant_screen.dart';
import 'crop_management_screen.dart';
import '../services/auth_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  int _selectedIndex = 0;
  final _apiService = ApiService();
  final _questionController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final _phoneFormKey = GlobalKey<FormState>();
  final _authService = AuthService();
  bool _isLoadingAdvice = false;
  bool _isApprovingPlan = false;
  bool _planApproved = false;
  String? _lastRequestJson;
  String? _lastResponseError;
  bool _showDebug = false;
  bool _isLoadingPhone = false;
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  Map<String, dynamic>? _adviceData;

  void _sendPhoneCode() async {
    if (_phoneFormKey.currentState!.validate()) {
      setState(() => _isLoadingPhone = true);
      final phoneNumber = '+91${_phoneController.text.trim()}';
      await _authService.verifyPhoneNumber(
        phoneNumber: phoneNumber,
        codeSent: (verificationId, resendToken) {
          setState(() => _isLoadingPhone = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Verification code sent!')),
          );
        },
        verificationFailed: (errorMessage) {
          setState(() => _isLoadingPhone = false);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(errorMessage), backgroundColor: Colors.red),
          );
        },
      );
    }
  }

  @override
  void initState() {
    super.initState();
    _initDashboard();
    _initSpeech();
  }

  Future<void> _initSpeech() async {
    try {
      await _speech.initialize();
    } catch (e) {
      debugPrint('Speech initialization failed: $e');
    }
  }

  Future<void> _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize(
        onStatus: (val) => debugPrint('onStatus: $val'),
        onError: (val) => debugPrint('onError: $val'),
      );
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          onResult: (val) => setState(() {
            _questionController.text = val.recognizedWords;
          }),
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  Future<void> _initDashboard() async {
    await _checkLocationPermission();
  }

  Future<void> _checkLocationPermission() async {
    bool serviceEnabled;
    LocationPermission permission;

    serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Location services are disabled.')),
        );
      }
      return;
    }

    permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Location permissions are denied.')),
          );
        }
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Location permissions are permanently denied, we cannot request permissions.',
            ),
          ),
        );
      }
      return;
    }

    // If we have permission, get position and fetch advice
    await _fetchFarmingAdvice();
  }

  Future<void> _fetchFarmingAdvice() async {
    setState(() {
      _isLoadingAdvice = true;
      _planApproved = false;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final landSize = prefs.getDouble('land_size') ?? 1.0;
      final irrigationType = prefs.getString('irrigation_type') ?? 'Drip';
      final monthsToHarvest = prefs.getInt('months_to_harvest') ?? 4;
      final cropToPlant = prefs.getString('crop_to_plant') ?? 'Rice';

      // Try to get last known position first for faster response
      Position? position = await Geolocator.getLastKnownPosition();

      // If no last known position, try to get current position with a timeout
      position ??= await Geolocator.getCurrentPosition(
              locationSettings: const LocationSettings(
                accuracy: LocationAccuracy.medium,
                timeLimit: Duration(seconds: 10),
              ),
            ).catchError((_) async {
              // If timeout or error, try last known again or use a default (Mumbai)
              return await Geolocator.getLastKnownPosition() ??
                  Position(
                    latitude: 19.0760,
                    longitude: 72.8777,
                    timestamp: DateTime.now(),
                    accuracy: 0,
                    altitude: 0,
                    altitudeAccuracy: 0,
                    heading: 0,
                    headingAccuracy: 0,
                    speed: 0,
                    speedAccuracy: 0,
                  );
            });

      final question = _questionController.text.trim().isEmpty
          ? 'Provide me a farming plan for $cropToPlant'
          : _questionController.text;

      final requestBody = {
        'question': question,
        'latitude': position.latitude,
        'longitude': position.longitude,
        'city': 'Bhopal',
        'land_size': landSize,
        'irrigation_type': irrigationType,
        'months_to_harvest': monthsToHarvest,
        'crop_to_plant': cropToPlant,
      };

      setState(() {
        _lastRequestJson = const JsonEncoder.withIndent(
          '  ',
        ).convert(requestBody);
        _lastResponseError = null;
      });

      final data = await _apiService.getAdvice(
        latitude: position.latitude,
        longitude: position.longitude,
        city: 'Bhopal',
        landSize: landSize,
        irrigationType: irrigationType,
        monthsToHarvest: monthsToHarvest,
        cropToPlant: cropToPlant,
        question: question,
      );

      if (mounted) {
        setState(() {
          _adviceData = data;
          _isLoadingAdvice = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoadingAdvice = false;
          _lastResponseError = e.toString();
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error fetching advice: $e'),
            action: SnackBarAction(
              label: 'Retry',
              onPressed: _fetchFarmingAdvice,
            ),
          ),
        );
      }
    }
  }

  Future<void> _approvePlan() async {
    if (_adviceData == null || _adviceData!['planner'] == null) return;

    setState(() => _isApprovingPlan = true);

    try {
      final user = FirebaseAuth.instance.currentUser;
      final farmerId = user?.uid ?? 'farmer123';

      await _apiService.approvePlan(
        farmerId: farmerId,
        planner: _adviceData!['planner'],
      );

      if (mounted) {
        setState(() {
          _isApprovingPlan = false;
          _planApproved = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Plan Approved! Notifications & Reminders Scheduled.',
            ),
            backgroundColor: AppTheme.primaryGreen,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isApprovingPlan = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Approval failed: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    // Rebuild screens list to reflect updated data
    final activeScreens = [
      _DashboardContent(
        adviceData: _adviceData,
        isLoading: _isLoadingAdvice,
        onRefresh: _fetchFarmingAdvice,
        questionController: _questionController,
        showDebug: _showDebug,
        isApproving: _isApprovingPlan,
        planApproved: _planApproved,
        lastRequest: _lastRequestJson,
        lastError: _lastResponseError,
        onToggleDebug: () => setState(() => _showDebug = !_showDebug),
        onApprovePlan: _approvePlan,
        isListening: _isListening,
        onListen: _listen,
        phoneFormKey: _phoneFormKey,
        phoneController: _phoneController,
        isLoadingPhone: _isLoadingPhone,
        onSendPhoneCode: _sendPhoneCode,
      ),
      const CropManagementScreen(),
      const Center(child: Text('Systems Monitoring Coming Soon')),
      const AssistantScreen(),
    ];
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: activeScreens[_selectedIndex],
      bottomNavigationBar: _buildBottomNav(),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton(
              onPressed: () {},
              backgroundColor: AppTheme.primaryGreen,
              child: const Icon(Icons.add, color: Colors.white),
            )
          : null,
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _selectedIndex,
      onTap: (index) {
        setState(() {
          _selectedIndex = index;
        });
      },
      type: BottomNavigationBarType.fixed,
      selectedItemColor: AppTheme.primaryGreen,
      unselectedItemColor: Colors.grey,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.dashboard_outlined),
          label: 'Insights',
        ),
        BottomNavigationBarItem(icon: Icon(Icons.eco_outlined), label: 'Crops'),
        BottomNavigationBarItem(
          icon: Icon(Icons.settings_input_component_outlined),
          label: 'Systems',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.chat_bubble_outline),
          label: 'Assistant',
        ),
      ],
    );
  }
}

class _DashboardContent extends StatelessWidget {
  final Map<String, dynamic>? adviceData;
  final bool isLoading;
  final VoidCallback onRefresh;
  final TextEditingController questionController;
  final bool showDebug;
  final bool isApproving;
  final bool planApproved;
  final String? lastRequest;
  final String? lastError;
  final VoidCallback onToggleDebug;
  final VoidCallback onApprovePlan;

  final bool isListening;
  final VoidCallback onListen;
  final GlobalKey<FormState> phoneFormKey;
  final TextEditingController phoneController;
  final bool isLoadingPhone;
  final VoidCallback onSendPhoneCode;

  const _DashboardContent({
    required this.adviceData,
    required this.isLoading,
    required this.onRefresh,
    required this.questionController,
    required this.showDebug,
    required this.isApproving,
    required this.planApproved,
    this.lastRequest,
    this.lastError,
    required this.onToggleDebug,
    required this.onApprovePlan,
    required this.isListening,
    required this.onListen,
    required this.phoneFormKey,
    required this.phoneController,
    required this.isLoadingPhone,
    required this.onSendPhoneCode,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => onRefresh(),
        color: AppTheme.primaryGreen,
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _DashboardHeader(
                city: adviceData?['city'],
                onDebugToggle: onToggleDebug,
              ),
              const SizedBox(height: 24),
              // Phone number input moved here
              Form(
                key: phoneFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Enter your phone number to continue:',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.grey.shade200),
                      ),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          const Text(
                            '+91',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppTheme.textColor,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Container(
                            height: 24,
                            width: 1,
                            color: Colors.grey.shade300,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TextFormField(
                              controller: phoneController,
                              keyboardType: TextInputType.phone,
                              enabled: !isLoadingPhone,
                              style: const TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w500,
                                letterSpacing: 1.2,
                              ),
                              decoration: const InputDecoration(
                                hintText: 'Phone Number',
                                border: InputBorder.none,
                                hintStyle: TextStyle(color: Colors.grey),
                              ),
                              validator: (value) {
                                if (value == null || value.isEmpty) {
                                  return 'Please enter your phone number';
                                }
                                if (value.length < 10) {
                                  return 'Enter a valid 10-digit number';
                                }
                                return null;
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isLoadingPhone ? null : onSendPhoneCode,
                        child: isLoadingPhone
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Text('Send Verification Code'),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              _QuestionInput(
                controller: questionController,
                onSearch: onRefresh,
                isLoading: isLoading,
                isListening: isListening,
                onListen: onListen,
              ),
              if (showDebug) ...[
                const SizedBox(height: 16),
                _DebugView(request: lastRequest, error: lastError),
              ],
              const SizedBox(height: 24),
              if (isLoading)
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Column(
                        children: [
                          CircularProgressIndicator(
                            color: AppTheme.primaryGreen,
                          ),
                          SizedBox(height: 16),
                          Text('Analyzing your fields...'),
                        ],
                      ),
                    ),
                  ),
                )
              else if (adviceData != null) ...[
                if (planApproved) _ApprovedSuccess(),
                _StatusCard(advice: adviceData!['advice']),
                const SizedBox(height: 24),
                if (adviceData!['planner'] != null) ...[
                  _PlannerCard(
                    planner: List<Map<String, dynamic>>.from(
                      adviceData!['planner'],
                    ),
                    isApproving: isApproving,
                    isApproved: planApproved,
                    onApprove: onApprovePlan,
                  ),
                  const SizedBox(height: 24),
                ],
                _MarketTrends(trend: adviceData!['market_trend']),
                const SizedBox(height: 24),
                _MetricsGrid(
                  weather: adviceData!['weather'],
                  soil: adviceData!['soil'],
                ),
                const SizedBox(height: 24),
                const _YieldProjection(),
                const SizedBox(height: 24),
                const _ActiveAlerts(),
              ] else ...[
                const Card(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: Text('Please enable location to see insights.'),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _QuestionInput extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onSearch;
  final bool isLoading;
  final bool isListening;
  final VoidCallback onListen;

  const _QuestionInput({
    required this.controller,
    required this.onSearch,
    required this.isLoading,
    required this.isListening,
    required this.onListen,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        enabled: !isLoading,
        onSubmitted: (_) => onSearch(),
        decoration: InputDecoration(
          hintText: 'Ask your farming question...',
          hintStyle: GoogleFonts.inter(color: Colors.grey[400], fontSize: 14),
          prefixIcon: IconButton(
            icon: Icon(
              isListening ? Icons.mic : Icons.mic_none,
              color: isListening ? Colors.red : AppTheme.primaryGreen,
            ),
            onPressed: onListen,
          ),
          suffixIcon: IconButton(
            icon: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppTheme.primaryGreen,
                    ),
                  )
                : const Icon(Icons.send_rounded, color: AppTheme.primaryGreen),
            onPressed: onSearch,
          ),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 14,
          ),
        ),
      ),
    );
  }
}

class _DebugView extends StatelessWidget {
  final String? request;
  final String? error;

  const _DebugView({this.request, this.error});

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Colors.black.withValues(alpha: 0.05),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'API DEBUG LOG',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
            ),
            const Divider(),
            const Text(
              'Sent Request Body:',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 10),
            ),
            const SizedBox(height: 4),
            Text(
              request ?? 'No request sent yet.',
              style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
            ),
            if (error != null) ...[
              const SizedBox(height: 12),
              const Text(
                'Backend Response Error:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 10,
                  color: Colors.red,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                error!,
                style: const TextStyle(
                  fontFamily: 'monospace',
                  fontSize: 10,
                  color: Colors.red,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _DashboardHeader extends StatelessWidget {
  final String? city;
  final VoidCallback onDebugToggle;
  const _DashboardHeader({this.city, required this.onDebugToggle});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                GestureDetector(
                  onTap: onDebugToggle,
                  child: const Icon(
                    Icons.location_on,
                    color: AppTheme.primaryGreen,
                    size: 14,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  city ?? 'Locating...',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ],
            ),
            Text('My Farm', style: AppTheme.lightTheme.textTheme.titleLarge),
          ],
        ),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: Colors.grey.shade200),
          ),
          child: IconButton(
            icon: const Icon(
              Icons.settings_outlined,
              color: AppTheme.textColor,
            ),
            onPressed: () {},
          ),
        ),
      ],
    );
  }
}

class _StatusCard extends StatelessWidget {
  final String? advice;
  const _StatusCard({this.advice});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.psychology,
                    color: AppTheme.primaryGreen,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                const Text(
                  'Expert Hub Advice',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              advice ??
                  'Your land is performing at 94% efficiency. Soil hydration is optimal across sectors A1 through C4.',
              style: TextStyle(
                fontSize: 15,
                color: AppTheme.subtitleColor,
                height: 1.6,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MarketTrends extends StatelessWidget {
  final String? trend;
  const _MarketTrends({this.trend});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'MARKET INSIGHTS',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                AppTheme.primaryGreen,
                AppTheme.primaryGreen.withValues(alpha: 0.8),
              ],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.trending_up, color: Colors.white, size: 24),
              const SizedBox(height: 12),
              Text(
                trend ??
                    'Market prices for pulses are expected to rise by 12% next month.',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                  height: 1.4,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _YieldProjection extends StatelessWidget {
  const _YieldProjection();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'PROJECTED YIELD',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: AppTheme.primaryGreen,
            letterSpacing: 1.2,
          ),
        ),
        const SizedBox(height: 12),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Projecting 12.4t/ha',
                      style: AppTheme.lightTheme.textTheme.titleLarge?.copyWith(
                        fontSize: 22,
                      ),
                    ),
                    const Icon(Icons.trending_up, color: AppTheme.primaryGreen),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    _buildBar(40),
                    _buildBar(60),
                    _buildBar(90),
                    _buildBar(70),
                    _buildBar(85),
                    _buildBar(100, isCurrent: true),
                    _buildBar(50),
                  ],
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBar(double height, {bool isCurrent = false}) {
    return Container(
      width: 30,
      height: height,
      decoration: BoxDecoration(
        color: isCurrent
            ? AppTheme.primaryGreen
            : AppTheme.secondaryGreen.withValues(alpha: 0.3),
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _ActiveAlerts extends StatelessWidget {
  const _ActiveAlerts();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Active Alerts (2)',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _buildAlertItem(
          icon: Icons.water_drop_outlined,
          title: 'Irrigation',
          subtitle: 'Pressure drop in Sector B. Potential leak detected.',
        ),
      ],
    );
  }

  Widget _buildAlertItem({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.orange.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: Colors.orange, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 12, color: AppTheme.subtitleColor),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannerCard extends StatelessWidget {
  final List<Map<String, dynamic>> planner;
  final bool isApproving;
  final bool isApproved;
  final VoidCallback onApprove;

  const _PlannerCard({
    required this.planner,
    required this.isApproving,
    required this.isApproved,
    required this.onApprove,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(Icons.calendar_month, color: AppTheme.primaryGreen),
                SizedBox(width: 12),
                Text(
                  'Monthly AI Planner',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const SizedBox(height: 20),
            ...planner.map((item) => _buildPlannerItem(item)),
            const SizedBox(height: 24),
            if (!isApproved)
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: isApproving ? null : onApprove,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: isApproving
                      ? const SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Text(
                          'Approve & Schedule Reminders',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlannerItem(Map<String, dynamic> item) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: AppTheme.primaryGreen.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'M${item['month']}',
              style: const TextStyle(
                color: AppTheme.primaryGreen,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Text(
              item['step'] ?? '',
              style: const TextStyle(fontSize: 14, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

class _ApprovedSuccess extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 24),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppTheme.primaryGreen.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.primaryGreen.withValues(alpha: 0.3)),
      ),
      child: const Column(
        children: [
          Row(
            children: [
              Icon(Icons.check_circle, color: AppTheme.primaryGreen),
              SizedBox(width: 12),
              Expanded(
                child: Text(
                  'Plan Approved Successfully!',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                    color: AppTheme.primaryGreen,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _NotifyIcon(icon: Icons.chat_outlined, label: 'WhatsApp'),
              _NotifyIcon(icon: Icons.sms, label: 'SMS'),
              _NotifyIcon(icon: Icons.email, label: 'Email'),
              _NotifyIcon(icon: Icons.notifications_active, label: 'Push'),
            ],
          ),
        ],
      ),
    );
  }
}

class _NotifyIcon extends StatelessWidget {
  final IconData icon;
  final String label;
  const _NotifyIcon({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: AppTheme.primaryGreen, size: 24),
        const SizedBox(height: 4),
        Text(
          label,
          style: const TextStyle(fontSize: 10, color: AppTheme.primaryGreen),
        ),
      ],
    );
  }
}

class _MetricsGrid extends StatelessWidget {
  final Map<String, dynamic>? weather;
  final String? soil;

  const _MetricsGrid({this.weather, this.soil});

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      mainAxisSpacing: 16,
      crossAxisSpacing: 16,
      childAspectRatio: 1.2,
      children: [
        _buildMetricCard(
          'TEMPERATURE',
          '${weather?['temperature'] ?? '--'}°C',
          Icons.thermostat,
          weather?['description'] ?? 'Sunny',
        ),
        _buildMetricCard(
          'HUMIDITY',
          '${weather?['humidity'] ?? '--'}%',
          Icons.water_drop,
          'Relative',
        ),
        _buildMetricCard(
          'SOIL TYPE',
          soil ?? 'Loamy',
          Icons.grass,
          'Composition',
        ),
        _buildMetricCard(
          'LOCATION',
          'Acre Logic',
          Icons.sensors,
          'Active Node',
        ),
      ],
    );
  }

  Widget _buildMetricCard(
    String title,
    String value,
    IconData icon,
    String subtitle,
  ) {
    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: Colors.grey.shade100),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: AppTheme.primaryGreen, size: 20),
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 10,
                    color: AppTheme.subtitleColor,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 10, color: AppTheme.subtitleColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
