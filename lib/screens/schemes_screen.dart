import 'package:flutter/material.dart';
import '../theme/app_theme.dart';

class SchemesScreen extends StatefulWidget {
  const SchemesScreen({super.key});

  @override
  State<SchemesScreen> createState() => _SchemesScreenState();
}

class _SchemesScreenState extends State<SchemesScreen> {
  final _searchController = TextEditingController();
  String _search = '';

  final List<_GovernmentScheme> _schemes = const [
    _GovernmentScheme(
      emoji: '💰',
      name: 'PM Kisan Samman Nidhi',
      nameHindi: 'प्रधानमंत्री किसान सम्मान निधि',
      tag: 'Income Support',
      tagColor: Color(0xFF2ECC71),
      amount: '₹6,000/year',
      description:
          'Direct income support of ₹6,000 per year in 3 installments (₹2,000 each) to all landholder farmer families.',
      eligibility: [
        'Small & marginal farmers',
        'Land holding ≤ 2 hectares',
        'Valid bank account & Aadhaar',
      ],
      howToApply: 'Apply at CSC center, PM-Kisan portal, or local agriculture office.',
      category: 'income',
    ),
    _GovernmentScheme(
      emoji: '🛡️',
      name: 'PM Fasal Bima Yojana',
      nameHindi: 'प्रधानमंत्री फसल बीमा योजना',
      tag: 'Crop Insurance',
      tagColor: Color(0xFF3498DB),
      amount: 'Up to ₹2L claim',
      description:
          'Comprehensive crop insurance covering losses from natural calamities, pests & diseases, post-harvest losses.',
      eligibility: [
        'All farmers (loanee & non-loanee)',
        'All food crops, oilseeds, annual commercial crops',
        'Enroll before sowing season',
      ],
      howToApply: 'Apply via bank, insurance company, or pmfby.gov.in portal.',
      category: 'insurance',
    ),
    _GovernmentScheme(
      emoji: '💳',
      name: 'Kisan Credit Card (KCC)',
      nameHindi: 'किसान क्रेडिट कार्ड',
      tag: 'Credit',
      tagColor: Color(0xFFF39C12),
      amount: 'Up to ₹3L @ 7% interest',
      description:
          'Short-term credit for cultivation expenses, allied activities, non-farm activities at subsidized interest rates.',
      eligibility: [
        'All farmers including tenant farmers',
        'Self-help groups',
        'Joint liability groups',
      ],
      howToApply: 'Apply at nearest bank branch with land records & Aadhaar.',
      category: 'credit',
    ),
    _GovernmentScheme(
      emoji: '💧',
      name: 'PM Krishi Sinchai Yojana',
      nameHindi: 'प्रधानमंत्री कृषि सिंचाई योजना',
      tag: 'Irrigation',
      tagColor: Color(0xFF1ABC9C),
      amount: '55% subsidy on drip/sprinkler',
      description:
          'Provides subsidy on micro-irrigation (drip/sprinkler) to improve water use efficiency and expand irrigated area.',
      eligibility: [
        'All categories of farmers',
        'SC/ST/small farmers get 55% subsidy',
        'Other farmers get 45% subsidy',
      ],
      howToApply: 'Apply via state horticulture department or online portal.',
      category: 'irrigation',
    ),
    _GovernmentScheme(
      emoji: '🌱',
      name: 'Paramparagat Krishi Vikas',
      nameHindi: 'परम्परागत कृषि विकास योजना',
      tag: 'Organic Farming',
      tagColor: Color(0xFF2D5A27),
      amount: '₹50,000/hectare support',
      description:
          'Promotes organic farming through cluster-based approach. Financial assistance for organic certification, marketing, and input production.',
      eligibility: [
        'Cluster-based farming (20ha+ groups)',
        'Willing to adopt organic practices',
        'No chemical usage on registered land',
      ],
      howToApply: 'Contact local agriculture office or apply through state agriculture portal.',
      category: 'organic',
    ),
    _GovernmentScheme(
      emoji: '🚜',
      name: 'PM-KUSUM Scheme',
      nameHindi: 'पीएम कुसुम योजना',
      tag: 'Solar Pump',
      tagColor: Color(0xFFE67E22),
      amount: '90% subsidy on solar pump',
      description:
          'Solar pumps for irrigation with 60% central subsidy + 30% state subsidy. Farmers pay only 10%. Also earn by selling solar energy to grid.',
      eligibility: [
        'Individual farmers',
        'Groups of farmers',
        'FPOs, Panchayats, Cooperatives',
      ],
      howToApply: 'Apply through state nodal agencies. Check pmkusum.mnre.gov.in',
      category: 'solar',
    ),
    _GovernmentScheme(
      emoji: '🏭',
      name: 'Agriculture Infrastructure Fund',
      nameHindi: 'कृषि अवसंरचना कोष',
      tag: 'Infrastructure',
      tagColor: Color(0xFF8E44AD),
      amount: '₹2 Cr loan @ 3% interest',
      description:
          'Long-term financing for post-harvest management & community farming assets. Warehouses, cold storage, processing units.',
      eligibility: [
        'FPOs, FPCs, PACS',
        'Agri-entrepreneurs',
        'Startups in agriculture',
      ],
      howToApply: 'Apply at agriinfra.dac.gov.in or through scheduled banks.',
      category: 'infrastructure',
    ),
  ];

  List<_GovernmentScheme> get _filtered {
    if (_search.isEmpty) return _schemes;
    final q = _search.toLowerCase();
    return _schemes.where((s) {
      return s.name.toLowerCase().contains(q) ||
          s.nameHindi.contains(q) ||
          s.tag.toLowerCase().contains(q) ||
          s.description.toLowerCase().contains(q);
    }).toList();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.backgroundColor,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'सरकारी योजनाएं',
                          style: TextStyle(
                            color: AppTheme.primaryGreen,
                            fontWeight: FontWeight.w600,
                            fontSize: 13,
                          ),
                        ),
                        const Text(
                          'Government Schemes',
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryGreen.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Text(
                      '7 Schemes',
                      style: TextStyle(
                        color: AppTheme.primaryGreen,
                        fontWeight: FontWeight.bold,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Search bar
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: AppTheme.dividerColor),
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (v) => setState(() => _search = v),
                  decoration: const InputDecoration(
                    hintText: 'Search schemes... योजना खोजें',
                    prefixIcon:
                        Icon(Icons.search_rounded, color: AppTheme.primaryGreen),
                    border: InputBorder.none,
                    contentPadding:
                        EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  ),
                ),
              ),
            ),

            // Eligibility checker banner
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
              child: _EligibilityBanner(),
            ),

            // Scheme list
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                itemCount: _filtered.length,
                itemBuilder: (context, i) =>
                    _SchemeCard(scheme: _filtered[i]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ELIGIBILITY BANNER (Hackathon feature)
// ─────────────────────────────────────────────
class _EligibilityBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        showModalBottomSheet(
          context: context,
          isScrollControlled: true,
          backgroundColor: Colors.transparent,
          builder: (_) => const _EligibilityChecker(),
        );
      },
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1A3A5C), Color(0xFF1565C0)],
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: const Row(
          children: [
            Text('🎯', style: TextStyle(fontSize: 26)),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Check Your Eligibility',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  Text(
                    'पात्रता जांचें — Find all schemes you qualify for',
                    style: TextStyle(color: Colors.white70, fontSize: 11),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios, color: Colors.white60, size: 16),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// ELIGIBILITY CHECKER BOTTOM SHEET
// ─────────────────────────────────────────────
class _EligibilityChecker extends StatefulWidget {
  const _EligibilityChecker();

  @override
  State<_EligibilityChecker> createState() => _EligibilityCheckerState();
}

class _EligibilityCheckerState extends State<_EligibilityChecker> {
  double _landSize = 1.0;
  bool _hasLoan = false;
  bool _isOrganic = false;
  bool _hasIrrigation = false;
  bool _checked = false;

  List<String> get _eligible {
    final list = <String>[];
    // PM Kisan: land <= 2 hectares (5 acres)
    if (_landSize <= 5) list.add('PM Kisan Samman Nidhi');
    // PMFBY: all farmers
    list.add('PM Fasal Bima Yojana');
    // KCC: all farmers
    list.add('Kisan Credit Card (KCC)');
    // PMKSY: if no drip irrigation
    if (!_hasIrrigation) list.add('PM Krishi Sinchai Yojana');
    // Organic
    if (_isOrganic) list.add('Paramparagat Krishi Vikas Yojana');
    // Solar pump: all farmers
    list.add('PM-KUSUM Solar Pump');
    return list;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          // Handle
          Container(
            margin: const EdgeInsets.only(top: 12),
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '🎯 पात्रता जांचें',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const Text(
                    'Answer a few questions to find your eligible schemes',
                    style: TextStyle(color: AppTheme.subtitleColor),
                  ),
                  const SizedBox(height: 28),

                  _buildQuestion('📐 Land size (acres)?', '${_landSize.toStringAsFixed(1)} acres'),
                  Slider(
                    value: _landSize,
                    min: 0.5,
                    max: 20,
                    activeColor: AppTheme.primaryGreen,
                    onChanged: (v) => setState(() => _landSize = v),
                  ),
                  const SizedBox(height: 16),

                  _buildToggle('🏦 Have any crop loan?', _hasLoan,
                      (v) => setState(() => _hasLoan = v)),
                  _buildToggle('🌱 Practicing organic farming?', _isOrganic,
                      (v) => setState(() => _isOrganic = v)),
                  _buildToggle(
                      '💧 Already have drip/sprinkler irrigation?',
                      _hasIrrigation,
                      (v) => setState(() => _hasIrrigation = v)),

                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: () => setState(() => _checked = true),
                    child: const Text('Check Eligibility — पात्रता जांचें'),
                  ),

                  if (_checked) ...[
                    const SizedBox(height: 24),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.green.shade50,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.green.shade200),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '🎉 You qualify for ${_eligible.length} schemes!',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                              color: AppTheme.primaryGreen,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ..._eligible.map((s) => Padding(
                                padding: const EdgeInsets.only(bottom: 8),
                                child: Row(
                                  children: [
                                    const Icon(Icons.check_circle,
                                        color: AppTheme.primaryGreen, size: 18),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: Text(s,
                                          style: const TextStyle(fontSize: 14)),
                                    ),
                                  ],
                                ),
                              )),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuestion(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        Text(value,
            style: const TextStyle(
                color: AppTheme.primaryGreen, fontWeight: FontWeight.bold)),
      ],
    );
  }

  Widget _buildToggle(String label, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontWeight: FontWeight.w500)),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: AppTheme.primaryGreen,
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────
// SCHEME CARD
// ─────────────────────────────────────────────
class _SchemeCard extends StatefulWidget {
  final _GovernmentScheme scheme;
  const _SchemeCard({required this.scheme});

  @override
  State<_SchemeCard> createState() => _SchemeCardState();
}

class _SchemeCardState extends State<_SchemeCard> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final s = widget.scheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.dividerColor),
        ),
        child: Column(
          children: [
            // Header row
            Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Container(
                    width: 52,
                    height: 52,
                    decoration: BoxDecoration(
                      color: s.tagColor.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Center(
                      child: Text(s.emoji, style: const TextStyle(fontSize: 26)),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.name,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: AppTheme.textColor,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.nameHindi,
                          style: const TextStyle(
                            fontSize: 10,
                            color: AppTheme.subtitleColor,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: s.tagColor.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                s.tag,
                                style: TextStyle(
                                  color: s.tagColor,
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              s.amount,
                              style: const TextStyle(
                                color: AppTheme.primaryGreen,
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: AnimatedRotation(
                      turns: _expanded ? 0.5 : 0,
                      duration: const Duration(milliseconds: 200),
                      child: const Icon(Icons.keyboard_arrow_down_rounded),
                    ),
                    onPressed: () => setState(() => _expanded = !_expanded),
                  ),
                ],
              ),
            ),

            // Expanded details
            AnimatedCrossFade(
              firstChild: const SizedBox.shrink(),
              secondChild: Container(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Divider(),
                    const SizedBox(height: 8),
                    Text(
                      s.description,
                      style: const TextStyle(
                        color: AppTheme.subtitleColor,
                        height: 1.6,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      '✅ Eligibility',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...s.eligibility.map((e) => Padding(
                          padding: const EdgeInsets.only(bottom: 4),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('• ',
                                  style:
                                      TextStyle(color: AppTheme.primaryGreen)),
                              Expanded(
                                  child: Text(e,
                                      style:
                                          const TextStyle(fontSize: 13))),
                            ],
                          ),
                        )),
                    const SizedBox(height: 12),
                    const Text(
                      '📝 How to Apply',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: AppTheme.primaryGreen,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.howToApply,
                      style: const TextStyle(
                        color: AppTheme.subtitleColor,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton.icon(
                      onPressed: () {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text('Opening ${s.name} information...'),
                            backgroundColor: AppTheme.primaryGreen,
                          ),
                        );
                      },
                      icon: const Icon(Icons.open_in_new, size: 16),
                      label: const Text('Apply Now — आवेदन करें'),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size(double.infinity, 44),
                        textStyle: const TextStyle(fontSize: 13),
                      ),
                    ),
                  ],
                ),
              ),
              crossFadeState: _expanded
                  ? CrossFadeState.showSecond
                  : CrossFadeState.showFirst,
              duration: const Duration(milliseconds: 250),
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────
// DATA MODEL
// ─────────────────────────────────────────────
class _GovernmentScheme {
  final String emoji;
  final String name;
  final String nameHindi;
  final String tag;
  final Color tagColor;
  final String amount;
  final String description;
  final List<String> eligibility;
  final String howToApply;
  final String category;

  const _GovernmentScheme({
    required this.emoji,
    required this.name,
    required this.nameHindi,
    required this.tag,
    required this.tagColor,
    required this.amount,
    required this.description,
    required this.eligibility,
    required this.howToApply,
    required this.category,
  });
}
