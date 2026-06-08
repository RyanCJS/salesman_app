import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Supabase.initialize(
    url: 'SUPABASE_URL',
    anonKey: 'YOUR_ANON_KEY_HERE',
  );

  runApp(const SalesGapApp());
}

class SalesGapApp extends StatelessWidget {
  const SalesGapApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Sales Gap Analytics',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0F172A), // Slate 900
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF6366F1),    // Indigo 500
          secondary: Color(0xFF10B981),  // Emerald 500
          surface: Color(0xFF1E293B),    // Slate 800
          error: Color(0xFFEF4444),      // Rose 500
        ),
        textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      ),
      home: const AuthGate(),
    );
  }
}

// ==========================================
// AUTHENTICATION & ROUTING GATEKEEPER
// ==========================================
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  String? _sessionStaffCode;

  void _onLoginSuccess(String staffCode) {
    setState(() {
      _sessionStaffCode = staffCode;
    });
  }

  void _onLogout() {
    setState(() {
      _sessionStaffCode = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_sessionStaffCode != null) {
      return DashboardScreen(
        staffCode: _sessionStaffCode!,
        onLogout: _onLogout,
      );
    }
    return LoginScreen(onLoginSuccess: _onLoginSuccess);
  }
}

// ==========================================
// SCREEN 1: MODERN MINIMALIST LOGIN SCREEN
// ==========================================
class LoginScreen extends StatefulWidget {
  final Function(String) onLoginSuccess;
  const LoginScreen({super.key, required this.onLoginSuccess});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _codeController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _obscurePassword = true;

  Future<void> _handleLogin() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    final staffCode = _codeController.text.trim();
    final password = _passwordController.text;

    try {
      final response = await Supabase.instance.client
          .from('staff_profiles')
          .select()
          .eq('staff_code', staffCode)
          .maybeSingle();

      if (response == null) {
        throw 'Staff code profile not found in system.';
      }

      if (response['password'] != password) {
        throw 'Invalid secure password combination.';
      }

      widget.onLoginSuccess(staffCode);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Authentication Failed: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(32.0),
          child: Form(
            key: _formKey,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Icon(Icons.analytics_outlined, size: 64, color: Color(0xFF6366F1)),
                const SizedBox(height: 24),
                Text(
                  'Sales Tracking Engine',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white),
                ),
                const SizedBox(height: 8),
                Text(
                  'Enter operational staff credentials to synchronize dashboard.',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.inter(fontSize: 14, color: const Color(0xFF94A3B8)),
                ),
                const SizedBox(height: 48),
                TextFormField(
                  controller: _codeController,
                  decoration: InputDecoration(
                    labelText: 'Staff Allocation Code',
                    hintText: 'e.g., S015',
                    prefixIcon: const Icon(Icons.badge_outlined),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  validator: (val) => val == null || val.isEmpty ? 'Staff registration code required' : null,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Secure Gateway Password',
                    prefixIcon: const Icon(Icons.lock_outlined),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility_off : Icons.visibility),
                      onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                    ),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                  validator: (val) => val == null || val.isEmpty ? 'Password authentication required' : null,
                ),
                const SizedBox(height: 32),
                ElevatedButton(
                  onPressed: _isLoading ? null : _handleLogin,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF6366F1),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white))
                      : const Text('Access Data Matrices', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ==========================================
// SCREEN 2: HIGH PERFORMANCE REAL-TIME DASHBOARD
// ==========================================
class DashboardScreen extends StatefulWidget {
  final String staffCode;
  final VoidCallback onLogout;
  const DashboardScreen({super.key, required this.staffCode, required this.onLogout});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final List<Map<String, String>> _monthsConfig = [
    {'label': 'May 2026', 'table': 'sales_may'},
    {'label': 'April 2026', 'table': 'sales_april'},
    {'label': 'March 2026', 'table': 'sales_march'},
    {'label': 'February 2026', 'table': 'sales_february'},
    {'label': 'January 2026', 'table': 'sales_january'},
  ];

  late Map<String, String> _selectedMonth;
  String _activeTab = 'ALL';
  String _searchQuery = '';
  List<dynamic> _rawData = [];
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _selectedMonth = _monthsConfig.first;
    _fetchHistoricalDataMatrix();
  }

  Future<void> _fetchHistoricalDataMatrix() async {
    setState(() => _isLoading = true);
    try {
      final String currentMonthLabel = _selectedMonth['label']!;

      final salesData = await Supabase.instance.client
          .from(_selectedMonth['table']!)
          .select()
          .ilike('last_sales_group_info', '%${widget.staffCode}%');

      final remarksData = await Supabase.instance.client
          .from('item_remarks')
          .select()
          .eq('staff_code', widget.staffCode)
          .eq('month_year', currentMonthLabel);

      final List<dynamic> fetchedRows = salesData as List<dynamic>;
      final List<dynamic> fetchedRemarks = remarksData as List<dynamic>;

      // Map reference using structural composite keys
      final Map<String, String> remarksLookup = {};
      for (var rem in fetchedRemarks) {
        final mYear = rem['month_year']?.toString() ?? '';
        final cCode = rem['customer_code']?.toString() ?? '';
        final bCode = rem['branch_code']?.toString() ?? '';
        final iCode = rem['item_code']?.toString() ?? '';

        final key = "${mYear}_${cCode}_${bCode}_${iCode}";
        remarksLookup[key] = rem['remark']?.toString() ?? '';
      }

      // Append row-specific remark mappings
      for (var row in fetchedRows) {
        final cCode = row['customer_code']?.toString() ?? '';
        final bCode = row['branch_code']?.toString() ?? '';
        final iCode = row['item_id']?.toString() ?? '';

        final lookupKey = "${currentMonthLabel}_${cCode}_${bCode}_${iCode}";
        row['app_linked_remark'] = remarksLookup[lookupKey] ?? '';
      }

      setState(() {
        _rawData = fetchedRows;
      });
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Database Synchronization Failure: $e'),
          backgroundColor: const Color(0xFFEF4444),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showRemarkDialog(Map<String, dynamic> item) {
    final textController = TextEditingController(text: item['app_linked_remark'] ?? '');
    final String currentMonthLabel = _selectedMonth['label']!;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1E293B),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          title: Text(
            'Operational Remark Config',
            style: GoogleFonts.inter(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item['item_name'] ?? 'Selected Item Record',
                style: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: textController,
                maxLines: 3,
                style: const TextStyle(color: Colors.white, fontSize: 14),
                decoration: InputDecoration(
                  hintText: 'Enter specific market feedback, remarks, or updates...',
                  hintStyle: const TextStyle(color: Color(0xFF64748B)),
                  filled: true,
                  fillColor: const Color(0xFF0F172A),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF334155)),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: const BorderSide(color: Color(0xFF6366F1)),
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Cancel', style: TextStyle(color: Color(0xFF94A3B8))),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF6366F1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onPressed: () async {
                final inputRemark = textController.text.trim();
                Navigator.pop(dialogContext);

                setState(() => _isLoading = true);
                try {
                  final cCode = item['customer_code']?.toString() ?? 'N/A';
                  final bCode = item['branch_code'] ?? 'N/A';
                  final iCode = item['item_id']?.toString() ?? 'N/A';

                  if (inputRemark.isEmpty) {
                    await Supabase.instance.client
                        .from('item_remarks')
                        .delete()
                        .eq('month_year', currentMonthLabel)
                        .eq('customer_code', cCode)
                        .eq('branch_code', bCode)
                        .eq('item_code', iCode)
                        .eq('staff_code', widget.staffCode);
                  } else {
                    await Supabase.instance.client.from('item_remarks').upsert({
                      'month_year': currentMonthLabel,
                      'customer_code': cCode,
                      'staff_code': widget.staffCode,
                      'branch_code': bCode,
                      'item_code': iCode,
                      'remark': inputRemark,
                      'updated_at': DateTime.now().toIso8601String(),
                    }, onConflict: 'month_year,customer_code,branch_code,item_code,staff_code');
                  }

                  await _fetchHistoricalDataMatrix();
                } catch (e) {
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Failed to update field remark: $e'),
                      backgroundColor: const Color(0xFFEF4444),
                      behavior: SnackBarBehavior.floating,
                    ),
                  );
                  setState(() => _isLoading = false);
                }
              },
              child: const Text('Submit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  List<dynamic> get _filteredData {
    return _rawData.where((row) {
      final matchesSearch =
          (row['item_id']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
              (row['item_name']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
              (row['customer_code']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false) ||
              (row['custname']?.toString().toLowerCase().contains(_searchQuery.toLowerCase()) ?? false);

      if (!matchesSearch) return false;

      if (_activeTab == 'NO SELL') return row['no_sell'] == 1;
      if (_activeTab == 'SELL IN') return row['sell_in'] == 1;
      return true;
    }).toList();
  }

  Map<String, List<dynamic>> get _groupedCustomerData {
    final Map<String, List<dynamic>> groupedMap = {};
    for (var item in _filteredData) {
      final String customerKey = item['customer_code']?.toString() ?? 'UNKNOWN_ACC';
      if (!groupedMap.containsKey(customerKey)) {
        groupedMap[customerKey] = [];
      }
      groupedMap[customerKey]!.add(item);
    }
    return groupedMap;
  }

  int get _countNoSell => _rawData.where((r) => r['no_sell'] == 1).length;
  int get _countSellIn => _rawData.where((r) => r['sell_in'] == 1).length;

  @override
  Widget build(BuildContext context) {
    final groupedData = _groupedCustomerData;
    final customerKeys = groupedData.keys.toList();

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F172A),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Operator Area', style: GoogleFonts.inter(fontSize: 12, color: const Color(0xFF94A3B8))),
            Text('Staff Unit: ${widget.staffCode}', style: GoogleFonts.inter(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white)),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF94A3B8)),
            onPressed: widget.onLogout,
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            height: 60,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _monthsConfig.length,
              itemBuilder: (context, idx) {
                final m = _monthsConfig[idx];
                final isSelected = _selectedMonth['table'] == m['table'];
                return Padding(
                  padding: const EdgeInsets.only(right: 8.0),
                  child: ChoiceChip(
                    label: Text(m['label']!),
                    selected: isSelected,
                    selectedColor: const Color(0xFF6366F1),
                    backgroundColor: const Color(0xFF1E293B),
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : const Color(0xFF94A3B8),
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (selected) {
                      if (selected) {
                        setState(() => _selectedMonth = m);
                        _fetchHistoricalDataMatrix();
                      }
                    },
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
            child: Row(
              children: [
                _buildMetricsCard('Gross Records', _rawData.length, const Color(0xFF6366F1)),
                const SizedBox(width: 12),
                _buildMetricsCard('No-Sell Gaps', _countNoSell, const Color(0xFFEF4444)),
                const SizedBox(width: 12),
                _buildMetricsCard('Active Sell-In', _countSellIn, const Color(0xFF10B981)),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  onChanged: (val) => setState(() => _searchQuery = val),
                  decoration: InputDecoration(
                    hintText: 'Filter by ID, Item, or Customer Code...',
                    prefixIcon: const Icon(Icons.search_rounded, size: 20),
                    filled: true,
                    fillColor: const Color(0xFF1E293B),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: ['ALL', 'NO SELL', 'SELL IN', 'FLOWCHART'].map((tab) {
                    final isCurrent = _activeTab == tab;
                    return Expanded(
                      child: GestureDetector(
                        onTap: () => setState(() => _activeTab = tab),
                        child: Container(
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            border: Border(
                              bottom: BorderSide(
                                color: isCurrent ? const Color(0xFF6366F1) : Colors.transparent,
                                width: 2,
                              ),
                            ),
                          ),
                          child: Text(
                            tab,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: isCurrent ? Colors.white : const Color(0xFF94A3B8),
                              fontWeight: isCurrent ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF6366F1)))
                : _activeTab == 'FLOWCHART'
                ? _buildHighDensityFlowchartView()
                : _filteredData.isEmpty
                ? _buildEmptyStateComponent()
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              itemCount: customerKeys.length,
              itemBuilder: (context, index) {
                final currentCustKey = customerKeys[index];
                final associatedItems = groupedData[currentCustKey]!;
                return _buildCustomerGroupAccordionCard(currentCustKey, associatedItems);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCard(String label, int value, Color metricAccent) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
            const SizedBox(height: 6),
            Text('$value', style: GoogleFonts.spaceGrotesk(fontSize: 22, fontWeight: FontWeight.bold, color: metricAccent)),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyStateComponent() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.folder_open_outlined, size: 48, color: Color(0xFF475569)),
          const SizedBox(height: 12),
          Text('Zero Items Identified', style: GoogleFonts.inter(color: const Color(0xFF64748B), fontWeight: FontWeight.w600)),
          Text('No rows match active slice configurations.', style: GoogleFonts.inter(color: const Color(0xFF475569), fontSize: 12)),
        ],
      ),
    );
  }

  // ===================================================
  // STRATEGIC REVENUE FUNNEL & GRAPH DESIGN VISUALIZER
  // ===================================================
  Widget _buildHighDensityFlowchartView() {
    double totalRevenueAtRisk = 0.0;
    double churnRiskValue = 0.0;
    double coreGapsValue = 0.0;
    double lowHangingValue = 0.0;

    int churnCount = 0;
    int coreCount = 0;
    int lowHangingCount = 0;

    final today = DateTime.now();
    final fortyFiveDaysAgo = today.subtract(const Duration(days: 45));

    for (var row in _rawData) {
      final double historicalAvg = double.tryParse(row['avg_sales_3m']?.toString() ?? '0') ?? 0.0;
      final bool isNoSell = row['no_sell'] == 1;
      final bool hasRemark = row['app_linked_remark'] != null && row['app_linked_remark'].toString().isNotEmpty;

      if (isNoSell) {
        totalRevenueAtRisk += historicalAvg;

        final String? invoiceDateStr = row['last_invoiced_date'];
        bool isSlipping = false;
        if (invoiceDateStr != null && invoiceDateStr.isNotEmpty) {
          final invoiceDate = DateTime.tryParse(invoiceDateStr);
          if (invoiceDate != null && invoiceDate.isBefore(fortyFiveDaysAgo)) {
            isSlipping = true;
          }
        }

        if (isSlipping) {
          churnCount++;
          churnRiskValue += historicalAvg;
        } else if (historicalAvg >= 400.0) {
          coreCount++;
          coreGapsValue += historicalAvg;
        } else {
          lowHangingCount++;
          lowHangingValue += historicalAvg;
        }
      } else if (hasRemark) {
        lowHangingCount++;
        lowHangingValue += historicalAvg;
      }
    }

    double safeDiv(double numerical, double total) => total > 0 ? (numerical / total) : 0.0;
    final double pctChurn = safeDiv(churnRiskValue, totalRevenueAtRisk);
    final double pctCore = safeDiv(coreGapsValue, totalRevenueAtRisk);
    final double pctLow = safeDiv(lowHangingValue, totalRevenueAtRisk);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'REVENUE EXPOSURE SHARE',
            style: GoogleFonts.spaceGrotesk(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF94A3B8), letterSpacing: 1.5),
          ),
          const SizedBox(height: 10),
          _buildRevenueDistributionGraph(pctChurn, pctCore, pctLow, churnRiskValue, coreGapsValue, lowHangingValue),

          const SizedBox(height: 32),
          const Divider(color: Color(0xFF334155), height: 1),
          const SizedBox(height: 24),

          Text(
            'OPERATIONAL DIAGNOSTIC FLOW',
            style: GoogleFonts.spaceGrotesk(fontSize: 12, fontWeight: FontWeight.bold, color: const Color(0xFF94A3B8), letterSpacing: 1.5),
          ),
          const SizedBox(height: 16),

          _buildPipelineIntakeNode(totalRevenueAtRisk),
          _buildFlowConnectorLine(label: 'EVALUATE ACCOUNT URGENCY'),

          _buildPipelineDecisionFork(
            title: 'CRITICAL CHURN CHECK',
            condition: 'Has the account failed to order any SKU for > 45 Days?',
            trueTargetTitle: 'RESCUE PIPELINE',
            trueTargetValue: '\$${churnRiskValue.toStringAsFixed(0)} ($churnCount Accounts)',
            falseTargetTitle: 'PROCEED TO VOLUME FILTER',
            accent: const Color(0xFFEF4444),
            isTriggered: churnRiskValue > 0,
          ),
          _buildFlowConnectorLine(label: 'PASSTHROUGH NON-CHURN VALUE'),

          _buildPipelineDecisionFork(
            title: 'VOLUME CEILING FILTER',
            condition: 'Does individual SKU historical baseline exceed \$400.00/mo?',
            trueTargetTitle: 'CORE RESTOCK STREAM',
            trueTargetValue: '\$${coreGapsValue.toStringAsFixed(0)} ($coreCount SKUs)',
            falseTargetTitle: 'CROSS-SELL / UPSELL STREAM',
            trueTargetColor: const Color(0xFF10B981),
            accent: const Color(0xFF10B981),
            isTriggered: coreGapsValue > 0,
          ),
          _buildFlowConnectorLine(label: 'CAPTURE QUICK WINS & FIELD NOTES'),

          _buildPipelineTerminalNode(
            title: 'AGILE OPPORTUNITY CAPTURE',
            subtitle: 'Low-impact gaps combined with active field service updates',
            valueString: '\$${lowHangingValue.toStringAsFixed(2)} Capture Vector',
            metaString: '$lowHangingCount micro-touchpoints prepared for routing.',
            accent: const Color(0xFF38BDF8),
          ),
        ],
      ),
    );
  }

  Widget _buildRevenueDistributionGraph(double pChurn, double pCore, double pLow, double vChurn, double vCore, double vLow) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 24,
              child: Row(
                children: [
                  if (pChurn > 0) Expanded(flex: (pChurn * 100).toInt(), child: Container(color: const Color(0xFFEF4444))),
                  if (pCore > 0) Expanded(flex: (pCore * 100).toInt(), child: Container(color: const Color(0xFF10B981))),
                  if (pLow > 0) Expanded(flex: (pLow * 100).toInt(), child: Container(color: const Color(0xFF38BDF8))),
                  if (pChurn == 0 && pCore == 0 && pLow == 0) Expanded(child: Container(color: const Color(0xFF475569))),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildLegendItem('Account Churn', vChurn, const Color(0xFFEF4444), pChurn),
              _buildLegendItem('Core Leakage', vCore, const Color(0xFF10B981), pCore),
              _buildLegendItem('Upsell Catalyst', vLow, const Color(0xFF38BDF8), pLow),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildLegendItem(String label, double value, Color color, double pct) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
          ],
        ),
        const SizedBox(height: 4),
        Text('\$${value.toStringAsFixed(0)}', style: GoogleFonts.spaceGrotesk(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white)),
        Text('${(pct * 100).toStringAsFixed(1)}%', style: TextStyle(fontSize: 10, color: color, fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildPipelineIntakeNode(double totalValue) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF6366F1), width: 1.5),
      ),
      child: Row(
        children: [
          const CircleAvatar(backgroundColor: Color(0xFF6366F1), child: Icon(Icons.hub_outlined, color: Colors.white)),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('FUNNEL INTAKE: RAW EXPOSURE MATRIX', style: TextStyle(fontSize: 10, color: Color(0xFF6366F1), fontWeight: FontWeight.bold)),
                Text('\$${totalValue.toStringAsFixed(2)} Unsecured Revenue', style: GoogleFonts.spaceGrotesk(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPipelineDecisionFork({
    required String title,
    required String condition,
    required String trueTargetTitle,
    required String trueTargetValue,
    required String falseTargetTitle,
    required Color accent,
    required bool isTriggered,
    Color trueTargetColor = const Color(0xFFEF4444),
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFF334155)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.alt_route_rounded, color: accent, size: 18),
              const SizedBox(width: 8),
              Text(title, style: GoogleFonts.spaceGrotesk(fontSize: 11, fontWeight: FontWeight.bold, color: accent, letterSpacing: 1)),
            ],
          ),
          const SizedBox(height: 6),
          Text(condition, style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w500)),
          const Padding(padding: EdgeInsets.symmetric(vertical: 10), child: Divider(color: Color(0xFF334155))),
          Row(
            children: [
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: trueTargetColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('YES → $trueTargetTitle', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: trueTargetColor)),
                      const SizedBox(height: 2),
                      Text(trueTargetValue, style: GoogleFonts.spaceGrotesk(fontSize: 12, fontWeight: FontWeight.bold, color: Colors.white)),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(8)),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('NO → ACTION BRANCH', style: TextStyle(fontSize: 10, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                      const SizedBox(height: 2),
                      Text(falseTargetTitle, style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8), overflow: TextOverflow.ellipsis)),
                    ],
                  ),
                ),
              ),
            ],
          )
        ],
      ),
    );
  }

  Widget _buildPipelineTerminalNode({
    required String title,
    required String subtitle,
    required String valueString,
    required String metaString,
    required Color accent,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: accent.withValues(alpha: 0.3), width: 1.0, style: BorderStyle.solid), // Fixed line 881 error
      ),
      child: Row(
        children: [
          Icon(Icons.assignment_turned_in_outlined, color: accent, size: 24),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: GoogleFonts.spaceGrotesk(fontSize: 11, fontWeight: FontWeight.bold, color: accent)),
                Text(subtitle, style: const TextStyle(fontSize: 13, color: Colors.white, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(valueString, style: GoogleFonts.spaceGrotesk(fontSize: 14, fontWeight: FontWeight.bold, color: accent)),
                Text(metaString, style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildFlowConnectorLine({String label = ''}) {
    return Center(
      child: Column(
        children: [
          Container(height: 20, width: 2, color: const Color(0xFF475569)),
          if (label.isNotEmpty) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
              decoration: BoxDecoration(color: const Color(0xFF1E293B), borderRadius: BorderRadius.circular(20), border: Border.all(color: const Color(0xFF334155))),
              child: Text(label, style: GoogleFonts.spaceGrotesk(fontSize: 8, fontWeight: FontWeight.bold, color: const Color(0xFF64748B))),
            ),
            Container(height: 20, width: 2, color: const Color(0xFF475569)),
          ],
        ],
      ),
    );
  }

  // ==========================================
  // CUSTOM UI COMPONENTS: DATA MATRICES LISTS
  // ==========================================
  Widget _buildCustomerGroupAccordionCard(String customerCode, List<dynamic> items) {
    final String customerName = items.first['custname'] ?? 'Generic Customer Profile';
    final int noSellGaps = items.where((i) => i['no_sell'] == 1).length;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF334155), width: 1),
      ),
      child: Theme(
        data: ThemeData.dark().copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          key: PageStorageKey<String>(customerCode),
          leading: const Icon(Icons.business_rounded, color: Color(0xFF6366F1)),
          title: Text(
            customerName,
            style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          subtitle: Text(
            'Account ID: $customerCode  •  ${items.length} Matriculated Items',
            style: const TextStyle(fontSize: 11, color: Color(0xFF94A3B8)),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (noSellGaps > 0)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEF4444).withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text('$noSellGaps GAPS', style: GoogleFonts.spaceGrotesk(fontSize: 9, fontWeight: FontWeight.bold, color: const Color(0xFFEF4444))),
                ),
              const Icon(Icons.expand_more_rounded, color: Color(0xFF64748B)),
            ],
          ),
          children: [
            Container(
              color: const Color(0xFF0F172A),
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: items.map((item) => _buildDataMatrixCard(item)).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDataMatrixCard(Map<String, dynamic> item) {
    final isNoSell = item['no_sell'] == 1;
    final statusColor = isNoSell ? const Color(0xFFEF4444) : const Color(0xFF10B981);
    final hasRemark = item['app_linked_remark'] != null && item['app_linked_remark'].toString().isNotEmpty;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B),
        borderRadius: BorderRadius.circular(14),
        border: Border(left: BorderSide(color: statusColor, width: 4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: const Color(0xFF0F172A), borderRadius: BorderRadius.circular(6)),
                child: Text(item['branch_code'] ?? 'N/A', style: GoogleFonts.spaceGrotesk(fontSize: 11, color: const Color(0xFF38BDF8))),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(color: statusColor.withValues(alpha: 0.1), borderRadius: BorderRadius.circular(6)),
                child: Text(
                  isNoSell ? 'NO SELL' : 'SELL IN',
                  style: GoogleFonts.inter(fontSize: 10, fontWeight: FontWeight.bold, color: statusColor),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(item['item_name'] ?? 'Unknown Item Variant', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Colors.white)),
          Text('ID: ${item['item_id']}  •  Group: ${item['item_group']}', style: const TextStyle(fontSize: 12, color: Color(0xFF94A3B8))),
          const Divider(height: 24, color: Color(0xFF334155)),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('CUSTOMER PROFILE', style: TextStyle(fontSize: 9, color: Color(0xFF64748B))),
                  const SizedBox(height: 2),
                  Text(item['custname'] ?? 'Generic Customer', style: const TextStyle(fontSize: 12, color: Colors.white, fontWeight: FontWeight.w500)),
                  Text('Acc: ${item['customer_code']}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
                ],
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text('3M HISTORICAL AVG', style: TextStyle(fontSize: 9, color: Color(0xFF64748B))),
                  const SizedBox(height: 2),
                  Text(
                    '${item['avg_sales_3m']}',
                    style: GoogleFonts.spaceGrotesk(fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFFF1F5F9)),
                  ),
                ],
              ),
            ],
          ),
          if (!isNoSell) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Current Amount: \$${item['sell_in_amount']}',
                style: GoogleFonts.spaceGrotesk(fontSize: 11, color: const Color(0xFF10B981), fontWeight: FontWeight.w500),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('Last Invoice: ${item['last_invoiced_date']}', style: const TextStyle(fontSize: 11, color: Color(0xFF64748B))),
              Expanded(
                child: Text(
                  item['last_sales_group_info'] ?? '',
                  textAlign: TextAlign.end,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(fontSize: 11, color: Color(0xFF475569), fontStyle: FontStyle.italic),
                ),
              ),
            ],
          ),
          const Divider(height: 24, color: Color(0xFF334155)),

          if (hasRemark) ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF0F172A),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFF334155)),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Padding(
                    padding: EdgeInsets.only(top: 2.0),
                    child: Icon(Icons.sticky_note_2_outlined, size: 14, color: Color(0xFF6366F1)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('OPERATIONAL FIELD REMARK', style: TextStyle(fontSize: 9, color: Color(0xFF64748B), fontWeight: FontWeight.bold)),
                        const SizedBox(height: 3),
                        Text(
                          item['app_linked_remark'],
                          style: const TextStyle(fontSize: 12, color: Color(0xFFE2E8F0)),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  IconButton(
                    icon: const Icon(Icons.edit_note_rounded, size: 18, color: Color(0xFF94A3B8)),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => _showRemarkDialog(item),
                  ),
                ],
              ),
            ),
          ] else ...[
            OutlinedButton.icon(
              onPressed: () => _showRemarkDialog(item),
              icon: const Icon(Icons.add_comment_outlined, size: 13, color: Color(0xFF94A3B8)),
              label: const Text('Add Operational Remark', style: TextStyle(fontSize: 11, color: Color(0xFF94A3B8))),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size.fromHeight(36),
                side: const BorderSide(color: Color(0xFF334155)),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}