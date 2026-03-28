import 'package:flutter/material.dart';
import 'dart:async';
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
import 'schemes_screen.dart';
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
  final _authService = AuthService();
  bool _isLoadingAdvice = false;
  bool _isApprovingPlan = false;
  bool _planApproved = false;
  String? _lastResponseError;
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  Map<String, dynamic>? _adviceData;
  String _farmerName = 'किसान';

  @override
  void initState() {
    super.initState();
    _initDashboard();
    _initSpeech();
    _loadFarmerName();
  }

  Future<void> _loadFarmerName() async {
    final prefs = await SharedPreferences.getInstance();
    final crop = prefs.getString('crop_to_plant') ?? 'Farmer';
    if (mounted) setState(() => _farmerName = crop);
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
      final available = await _speech.initialize(
        onStatus: (val) => debugPrint('Speech status: $val'),
        onError: (val) => debugPrint('Speech error: $val'),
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
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
              content: Text('Please enable Location Services to get farm advice.')),
        );
      }
      // Still try with default location
      await _fetchFarmingAdvice(defaultLocation: true);
      return;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        await _fetchFarmingAdvice(defaultLocation: true);
        return;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      await _fetchFarmingAdvice(defaultLocation: true);
      return;
    }

    await _fetchFarmingAdvice();
  }

  Future<void> _fetchFarmingAdvice({bool defaultLocation = false}) async {
    setState(() {
      _isLoadingAdvice = true;
      _planApproved = false;
      _lastResponseError = null;
    });

    try {
      final prefs = await SharedPreferences.getInstance();
      final landSize = prefs.getDouble('land_size') ?? 1.0;
      final irrigationType = prefs.getString('irrigation_type') ?? 'drip';
      final monthsToHarvest = prefs.getInt('months_to_harvest') ?? 4;
      final cropToPlant = prefs.getString('crop_to_plant') ?? 'rice';

      double latitude = 19.0760;
      double longitude = 72.8777;

      if (!defaultLocation) {
        try {
          Position? pos = await Geolocator.getLastKnownPosition();
          pos ??= await Geolocator.getCurrentPosition(
            locationSettings: const LocationSettings(
              accuracy: LocationAccuracy.medium,
              timeLimit: Duration(seconds: 8),
            ),
          );
          latitude = pos.latitude;
          longitude = pos.longitude;
        } catch (_) {
          // use default Mumbai if error
        }
      }

      final question = _questionController.text.trim().isEmpty
          ? 'Give me a complete farming plan for $cropToPlant crop'
          : _questionController.text.trim();

      final data = await _apiService.getAdvice(
        latitude: latitude,
        longitude: longitude,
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
            content: Text('Error: $e'),
            action: SnackBarAction(label: 'Retry', onPressed: _fetchFarmingAdvice),
            backgroundColor: Colors.red.shade700,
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
      final farmerId = user?.uid ?? 'farmer_${DateTime.now().millisecondsSinceEpoch}';

      await _apiService.approvePlan(
        farmerId: farmerId,
        planner: _adviceData!['planner'],
      );

      // Save approved plan to SharedPreferences  for Crops tab
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'approved_planner',
        jsonEncode(_adviceData!['planner']),
      );
      await prefs.setString(
        'approved_crop',
        _adviceData!['question'] ?? prefs.getString('crop_to_plant') ?? 'crop',
      );
      await prefs.setString(
        'approved_date',
        DateTime.now().toIso8601String(),
      );

      if (mounted) {
        setState(() {
          _isApprovingPlan = false;
          _planApproved = true;
        });

        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Text('✅  '),
                Expanded(
                  child: Text(
                    'Plan Approved! Reminders Scheduled. Go to Crops tab to view.',
                  ),
                ),
              ],
            ),
            backgroundColor: AppTheme.primaryGreen,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            duration: const Duration(seconds: 4),
            action: SnackBarAction(
              label: 'View',
              textColor: AppTheme.harvestGold,
              onPressed: () => setState(() => _selectedIndex = 1),
            ),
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
  void dispose() {
    _questionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screens = [
      _DashboardContent(
        adviceData: _adviceData,
        isLoading: _isLoadingAdvice,
        onRefresh: _fetchFarmingAdvice,
        questionController: _questionController,
        isApproving: _isApprovingPlan,
        planApproved: _planApproved,
        lastError: _lastResponseError,
        onApprovePlan: _approvePlan,
        isListening: _isListening,
        onListen: _listen,
        farmerName: _farmerName,
        onSignOut: () async {
          await _authService.signOut();
          final prefs = await SharedPreferences.getInstance();
          await prefs.clear();
        },
      ),
      const CropManagementScreen(),
      const SchemesScreen(),
      const AssistantScreen(),
    ];

    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: IndexedStack(
        index: _selectedIndex,
        children: screens,
      ),
      bottomNavigationBar: _buildBottomNav(),
    );
  }

  Widget _buildBottomNav() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 20,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Row(
            children: [
              _buildNavItem(0, Icons.dashboard_rounded, Icons.dashboard_outlined, 'Insights'),
              _buildNavItem(1, Icons.eco_rounded, Icons.eco_outlined, 'Crops'),
              _buildNavItem(2, Icons.account_balance_rounded, Icons.account_balance_outlined, 'Schemes'),
              _buildNavItem(3, Icons.smart_toy_rounded, Icons.smart_toy_outlined, 'AI Chat'),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNavItem(int index, IconData active, IconData inactive, String label) {
    final isSelected = _selectedIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _selectedIndex = index),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected
                ? AppTheme.primaryGreen.withValues(alpha: 0.1)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isSelected ? active : inactive,
                color: isSelected ? AppTheme.primaryGreen : Colors.grey.shade400,
                size: 24,
              ),
              const SizedBox(height: 4),
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w400,
                  color: isSelected ? AppTheme.primaryGreen : Colors.grey.shade400,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// DASHBOARD CONTENT
// ─────────────────────────────────────────────
class _DashboardContent extends StatelessWidget {
  final Map<String, dynamic>? adviceData;
  final bool isLoading;
  final VoidCallback onRefresh;
  final TextEditingController questionController;
  final bool isApproving;
  final bool planApproved;
  final String? lastError;
  final VoidCallback onApprovePlan;
  final bool isListening;
  final VoidCallback onListen;
  final String farmerName;
  final VoidCallback onSignOut;

  const _DashboardContent({
    required this.adviceData,
    required this.isLoading,
    required this.onRefresh,
    required this.questionController,
    required this.isApproving,
    required this.planApproved,
    this.lastError,
    required this.onApprovePlan,
    required this.isListening,
    required this.onListen,
    required this.farmerName,
    required this.onSignOut,
  });

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        onRefresh: () async => onRefresh(),
        color: AppTheme.primaryGreen,
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Header
            SliverToBoxAdapter(
              child: _buildHeader(context),
            ),

            // Weather strip (if data available)
            if (adviceData?['weather'] != null)
              SliverToBoxAdapter(
                child: _WeatherStrip(weather: adviceData!['weather']),
              ),

            // AI Question input
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                child: _QuestionInput(
                  controller: questionController,
                  onSearch: onRefresh,
                  isLoading: isLoading,
                  isListening: isListening,
                  onListen: onListen,
                ),
              ),
            ),

            // Loading
            if (isLoading)
              const SliverToBoxAdapter(child: _LoadingCard()),

            // Error state
            if (!isLoading && lastError != null && adviceData == null)
              SliverToBoxAdapter(child: _ErrorCard(onRetry: onRefresh)),

            // Results
            if (!isLoading && adviceData != null) ...[
              if (planApproved)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: _ApprovedBanner(),
                  ),
                ),

              // Advice card
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: _AdviceCard(advice: adviceData!['advice']),
                ),
              ),

              // Metrics row
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: _MetricsRow(
                    weather: adviceData!['weather'],
                    soil: adviceData!['soil'],
                  ),
                ),
              ),

              // Market trend
              if (adviceData!['market_trend'] != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: _MarketCard(trend: adviceData!['market_trend']),
                  ),
                ),

              // Planner
              if (adviceData!['planner'] != null)
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                    child: _PlannerCard(
                      planner: List<Map<String, dynamic>>.from(adviceData!['planner']),
                      isApproving: isApproving,
                      isApproved: planApproved,
                      onApprove: onApprovePlan,
                    ),
                  ),
                ),

              // Profit calculator
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: _ProfitCalculatorCard(
                    marketTrend: adviceData!['market_trend'] ?? '',
                  ),
                ),
              ),
            ],

            // Empty state
            if (!isLoading && adviceData == null && lastError == null)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: _EmptyState(onRefresh: onRefresh),
                ),
              ),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final city = adviceData?['city'];
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      child: Row(
        children: [
          // Avatar
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
              ),
              shape: BoxShape.circle,
            ),
            child: const Center(
              child: Text('👨‍🌾', style: TextStyle(fontSize: 24)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'नमस्ते, Kisan Ji! 🙏',
                  style: GoogleFonts.poppins(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppTheme.textColor,
                  ),
                ),
                if (city != null)
                  Row(
                    children: [
                      const Icon(Icons.location_on, color: AppTheme.primaryGreen, size: 12),
                      const SizedBox(width: 2),
                      Text(
                        city,
                        style: const TextStyle(
                          fontSize: 12,
                          color: AppTheme.primaryGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          // Notification bell
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppTheme.dividerColor),
            ),
            child: IconButton(
              icon: const Icon(Icons.notifications_outlined, color: AppTheme.textColor),
              onPressed: () {},
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// WEATHER STRIP
// ─────────────────────────────────────────────
class _WeatherStrip extends StatelessWidget {
  final Map<String, dynamic> weather;
  const _WeatherStrip({required this.weather});

  String get _weatherEmoji {
    final desc = (weather['description'] ?? '').toLowerCase();
    if (desc.contains('rain')) return '🌧️';
    if (desc.contains('cloud')) return '⛅';
    if (desc.contains('clear') || desc.contains('sun')) return '☀️';
    if (desc.contains('thunder')) return '⛈️';
    if (desc.contains('fog') || desc.contains('mist')) return '🌫️';
    return '🌤️';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1565C0), Color(0xFF0288D1)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Text(_weatherEmoji, style: const TextStyle(fontSize: 36)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${weather['temperature']}°C — ${weather['description']}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Humidity: ${weather['humidity']}%',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          ),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                'Today',
                style: TextStyle(color: Colors.white.withValues(alpha: 0.7), fontSize: 11),
              ),
              const Text('Live', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ],
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// QUESTION INPUT
// ─────────────────────────────────────────────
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
        border: Border.all(color: AppTheme.dividerColor),
        boxShadow: [
          BoxShadow(
            color: AppTheme.primaryGreen.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          TextField(
            controller: controller,
            enabled: !isLoading,
            onSubmitted: (_) => onSearch(),
            maxLines: 2,
            minLines: 1,
            style: const TextStyle(fontSize: 15, color: AppTheme.textColor),
            decoration: InputDecoration(
              hintText: 'अपना सवाल पूछें... Ask your farming question',
              hintStyle: TextStyle(color: Colors.grey.shade400, fontSize: 14),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 8),
            child: Row(
              children: [
                // Mic button
                IconButton(
                  icon: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      isListening ? Icons.mic : Icons.mic_none_rounded,
                      color: isListening ? Colors.red : AppTheme.primaryGreen,
                      key: ValueKey(isListening),
                    ),
                  ),
                  onPressed: onListen,
                  tooltip: 'Voice input',
                ),
                if (isListening)
                  const Text(
                    '● Recording...',
                    style: TextStyle(color: Colors.red, fontSize: 12),
                  ),
                const Spacer(),
                // Send button
                ElevatedButton.icon(
                  onPressed: isLoading ? null : onSearch,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    minimumSize: const Size(0, 36),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: isLoading
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : const Icon(Icons.send_rounded, size: 16),
                  label: Text(
                    isLoading ? 'Thinking...' : 'Get Advice',
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// LOADING CARD
// ─────────────────────────────────────────────
class _LoadingCard extends StatefulWidget {
  const _LoadingCard();

  @override
  State<_LoadingCard> createState() => _LoadingCardState();
}

class _LoadingCardState extends State<_LoadingCard> {
  Timer? _timer;
  int _msgIndex = 0;
  final _messages = [
    '🌱 Analyzing your soil conditions...',
    '🌦️ Fetching live weather data...',
    '🤖 AI is generating your advice...',
    '📊 Calculating best crop strategy...',
    '💰 Checking today\'s market prices...',
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(milliseconds: 1500), (_) {
      if (mounted) {
        setState(() => _msgIndex = (_msgIndex + 1) % _messages.length);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Container(
        padding: const EdgeInsets.all(32),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.dividerColor),
        ),
        child: Column(
          children: [
            const SizedBox(
              width: 56,
              height: 56,
              child: CircularProgressIndicator(
                color: AppTheme.primaryGreen,
                strokeWidth: 3,
              ),
            ),
            const SizedBox(height: 24),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              child: Text(
                _messages[_msgIndex],
                key: ValueKey(_msgIndex),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  color: AppTheme.textColor,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'Our AI is working hard for you 🌾',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade400),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ERROR CARD
// ─────────────────────────────────────────────
class _ErrorCard extends StatelessWidget {
  final VoidCallback onRetry;
  const _ErrorCard({required this.onRetry});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          color: Colors.red.shade50,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.red.shade100),
        ),
        child: Column(
          children: [
            const Text('😕', style: TextStyle(fontSize: 40)),
            const SizedBox(height: 12),
            const Text(
              'Could not connect to server',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 8),
            Text(
              'Check your internet and try again',
              style: TextStyle(color: Colors.grey.shade600),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh),
              label: const Text('Try Again — पुनः प्रयास करें'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(0, 44),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// EMPTY STATE (before any fetch)
// ─────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  final VoidCallback onRefresh;
  const _EmptyState({required this.onRefresh});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(32),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Column(
        children: [
          const Text('🌾', style: TextStyle(fontSize: 60)),
          const SizedBox(height: 16),
          const Text(
            'Ready for AI Farming Advice?',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppTheme.textColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ask any farming question above or refresh to get automatic advice for your crops.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, height: 1.5),
          ),
          const SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: onRefresh,
            icon: const Text('🤖'),
            label: const Text('Get AI Advice'),
            style: ElevatedButton.styleFrom(
              minimumSize: const Size(0, 48),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// APPROVED BANNER
// ─────────────────────────────────────────────
class _ApprovedBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Row(
        children: [
          Text('✅', style: TextStyle(fontSize: 24)),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Plan Approved & Saved!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                Text(
                  'View your crop plan in the Crops tab → Reminders set',
                  style: TextStyle(color: Colors.white70, fontSize: 12),
                ),
              ],
            ),
          ),
          Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 16),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ADVICE CARD
// ─────────────────────────────────────────────
class _AdviceCard extends StatefulWidget {
  final String? advice;
  const _AdviceCard({this.advice});

  @override
  State<_AdviceCard> createState() => _AdviceCardState();
}

class _AdviceCardState extends State<_AdviceCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final text = widget.advice ?? '';
    final isLong = text.length > 200;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('🤖', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'AI Farm Advisor',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: AppTheme.textColor,
                        ),
                      ),
                      Text(
                        'Kisan AI सलाहकार',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.primaryGreen,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Live',
                    style: TextStyle(
                      color: AppTheme.primaryGreen,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              _expanded || !isLong ? text : '${text.substring(0, 200)}...',
              style: const TextStyle(
                fontSize: 14,
                color: AppTheme.subtitleColor,
                height: 1.7,
              ),
            ),
            if (isLong) ...[
              const SizedBox(height: 8),
              GestureDetector(
                onTap: () => setState(() => _expanded = !_expanded),
                child: Text(
                  _expanded ? 'Show less ▲' : 'Read more ▼',
                  style: const TextStyle(
                    color: AppTheme.primaryGreen,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// METRICS ROW (Temp, Humidity, Soil)
// ─────────────────────────────────────────────
class _MetricsRow extends StatelessWidget {
  final Map<String, dynamic>? weather;
  final String? soil;

  const _MetricsRow({this.weather, this.soil});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: _MetricTile(
            emoji: '🌡️',
            label: 'Temp',
            value: '${weather?['temperature'] ?? '--'}°C',
            subtitle: weather?['description'] ?? '',
            color: Colors.orange,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            emoji: '💧',
            label: 'Humidity',
            value: '${weather?['humidity'] ?? '--'}%',
            subtitle: 'Relative',
            color: AppTheme.skyBlue,
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _MetricTile(
            emoji: '🌱',
            label: 'Soil',
            value: (soil ?? 'Loamy').split(' ').first,
            subtitle: soil ?? 'Soil type',
            color: AppTheme.soilBrown,
          ),
        ),
      ],
    );
  }
}

class _MetricTile extends StatelessWidget {
  final String emoji;
  final String label;
  final String value;
  final String subtitle;
  final Color color;

  const _MetricTile({
    required this.emoji,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 22)),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          Text(
            label,
            style: TextStyle(fontSize: 11, color: Colors.grey.shade500),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// MARKET CARD
// ─────────────────────────────────────────────
class _MarketCard extends StatelessWidget {
  final String trend;
  const _MarketCard({required this.trend});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1A3A1F), Color(0xFF2D5A27)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('📈', style: TextStyle(fontSize: 22)),
              SizedBox(width: 10),
              Text(
                'Market / Mandi Prices',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
              Spacer(),
              Text(
                'LIVE',
                style: TextStyle(
                  color: AppTheme.harvestGold,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            trend,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.6,
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PLANNER CARD  with Approve button
// ─────────────────────────────────────────────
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
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.dividerColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 0),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: AppTheme.harvestGold.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text('📅', style: TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 12),
                const Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Monthly AI Planner',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'माहवारी कृषि योजना',
                        style: TextStyle(
                          fontSize: 11,
                          color: AppTheme.harvestGold,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isApproved)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.green.shade300),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.check_circle, size: 12, color: AppTheme.primaryGreen),
                        SizedBox(width: 4),
                        Text(
                          'Approved',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // Timeline steps
          ...planner.asMap().entries.map((entry) {
            final index = entry.key;
            final item = entry.value;
            final isLast = index == planner.length - 1;
            return _PlannerStep(
              month: item['month'] ?? (index + 1),
              step: item['step'] ?? '',
              isLast: isLast,
              isCompleted: isApproved,
            );
          }),

          const SizedBox(height: 16),

          // Approve button
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
            child: isApproved
                ? Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: Colors.green.shade50,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: Colors.green.shade200),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.check_circle, color: AppTheme.primaryGreen),
                        SizedBox(width: 8),
                        Text(
                          '✅ Plan Saved — Reminders Activated!',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  )
                : GestureDetector(
                    onTap: isApproving ? null : onApprove,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [AppTheme.primaryGreen, AppTheme.lightGreen],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        boxShadow: [
                          BoxShadow(
                            color: AppTheme.primaryGreen.withValues(alpha: 0.3),
                            blurRadius: 12,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: isApproving
                          ? const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2.5,
                                ),
                              ),
                            )
                          : const Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text('✅', style: TextStyle(fontSize: 18)),
                                SizedBox(width: 8),
                                Text(
                                  'Approve Plan & Set Reminders',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _PlannerStep extends StatelessWidget {
  final int month;
  final String step;
  final bool isLast;
  final bool isCompleted;

  const _PlannerStep({
    required this.month,
    required this.step,
    required this.isLast,
    this.isCompleted = false,
  });

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Timeline
          Padding(
            padding: const EdgeInsets.only(left: 20),
            child: Column(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    gradient: isCompleted
                        ? const LinearGradient(
                            colors: [AppTheme.primaryGreen, AppTheme.lightGreen])
                        : LinearGradient(
                            colors: [
                              AppTheme.harvestGold.withValues(alpha: 0.2),
                              AppTheme.harvestGold.withValues(alpha: 0.1),
                            ],
                          ),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isCompleted
                          ? AppTheme.primaryGreen
                          : AppTheme.harvestGold,
                      width: 1.5,
                    ),
                  ),
                  child: Center(
                    child: Text(
                      'M$month',
                      style: TextStyle(
                        color: isCompleted ? Colors.white : AppTheme.harvestGold,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
                if (!isLast)
                  Container(
                    width: 2,
                    height: 30,
                    color: AppTheme.dividerColor,
                  ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.only(right: 20, bottom: 16),
              child: Text(
                step,
                style: const TextStyle(
                  fontSize: 14,
                  color: AppTheme.subtitleColor,
                  height: 1.5,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// PROFIT CALCULATOR CARD (Hackathon feature)
// ─────────────────────────────────────────────
class _ProfitCalculatorCard extends StatefulWidget {
  final String marketTrend;
  const _ProfitCalculatorCard({required this.marketTrend});

  @override
  State<_ProfitCalculatorCard> createState() => _ProfitCalculatorCardState();
}

class _ProfitCalculatorCardState extends State<_ProfitCalculatorCard> {
  double _yieldPerAcre = 20.0; // quintals
  double _price = 2500.0; // per quintal
  double _landSize = 1.0;
  double _cost = 15000.0;

  @override
  void initState() {
    super.initState();
    _loadData();
    _extractPrice();
  }

  void _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    if (mounted) {
      setState(() {
        _landSize = prefs.getDouble('land_size') ?? 1.0;
      });
    }
  }

  void _extractPrice() {
    // Try to parse price from market trend string like "Rice price: ₹2500/quintal"
    final match = RegExp(r'₹(\d+)').firstMatch(widget.marketTrend);
    if (match != null) {
      final parsed = double.tryParse(match.group(1) ?? '');
      if (parsed != null && mounted) setState(() => _price = parsed);
    }
  }

  double get _grossRevenue => _yieldPerAcre * _price * _landSize;
  double get _profit => _grossRevenue - (_cost * _landSize);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF4A2800), Color(0xFF8B4513)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Text('💰', style: TextStyle(fontSize: 24)),
                SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Profit Calculator',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        'लाभ कैलकुलेटर',
                        style: TextStyle(color: AppTheme.harvestGold, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Sliders
            _buildSliderRow(
              '🌾 Yield (qtl/acre)',
              _yieldPerAcre,
              5,
              60,
              (v) => setState(() => _yieldPerAcre = v),
              '${_yieldPerAcre.toInt()} qtl',
            ),
            const SizedBox(height: 12),
            _buildSliderRow(
              '💵 Price (₹/qtl)',
              _price,
              500,
              8000,
              (v) => setState(() => _price = v),
              '₹${_price.toInt()}',
            ),
            const SizedBox(height: 12),
            _buildSliderRow(
              '🏗️ Cost (₹/acre)',
              _cost,
              5000,
              50000,
              (v) => setState(() => _cost = v),
              '₹${_cost.toInt()}',
            ),

            const SizedBox(height: 20),
            const Divider(color: Colors.white24),
            const SizedBox(height: 12),

            // Result
            Row(
              children: [
                Expanded(
                  child: _buildResultTile(
                    'Revenue',
                    '₹${_grossRevenue.toStringAsFixed(0)}',
                    Colors.amber,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildResultTile(
                    _profit >= 0 ? '✅ Profit' : '⚠️ Loss',
                    '₹${_profit.abs().toStringAsFixed(0)}',
                    _profit >= 0 ? Colors.greenAccent : Colors.redAccent,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSliderRow(String label, double value, double min, double max,
      ValueChanged<double> onChanged, String display) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label,
                style: const TextStyle(color: Colors.white70, fontSize: 12)),
            Text(display,
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold)),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 3,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
            activeTrackColor: AppTheme.harvestGold,
            inactiveTrackColor: Colors.white24,
            thumbColor: AppTheme.harvestGold,
          ),
          child: Slider(
            value: value.clamp(min, max),
            min: min,
            max: max,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _buildResultTile(String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
