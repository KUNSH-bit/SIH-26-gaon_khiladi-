import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path_helper;
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await DatabaseHelper.instance.database; // Initialize SQLite Database
  runApp(const GaonKhiladiApp());
}

// ============================================================================
// SQLITE LOCAL DATABASE HELPER
// ============================================================================
class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB('gaon_khiladi_full.db');
    return _database!;
  }

  Future<Database> _initDB(String filePath) async {
    final dbPath = await getDatabasesPath();
    final path = path_helper.join(dbPath, filePath);

    return await openDatabase(
      path,
      version: 2,
      onCreate: _createDB,
      onUpgrade: _upgradeDB,
    );
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE performance_metrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        metric_name TEXT NOT NULL,
        metric_value TEXT NOT NULL,
        target_value TEXT NOT NULL,
        progress REAL NOT NULL,
        entry_date TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Seed Initial Local Benchmarks
    await db.insert('performance_metrics', {
      'metric_name': '100m Sprint',
      'metric_value': '11.88s',
      'target_value': 'SAI State Standard: 11.5s',
      'progress': 0.81,
      'entry_date': '2026-08-12',
      'is_synced': 1,
    });
    await db.insert('performance_metrics', {
      'metric_name': 'Vertical Jump',
      'metric_value': '55 cm',
      'target_value': 'SAI State Standard: 60 cm',
      'progress': 0.92,
      'entry_date': '2026-08-12',
      'is_synced': 1,
    });
    await db.insert('performance_metrics', {
      'metric_name': 'Endurance (1000m)',
      'metric_value': '3m 15s',
      'target_value': 'SAI State Standard: 3m 05s',
      'progress': 0.88,
      'entry_date': '2026-08-12',
      'is_synced': 1,
    });
  }

  Future<void> _upgradeDB(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute(
        'ALTER TABLE performance_metrics ADD COLUMN entry_date TEXT',
      );
      await db.update('performance_metrics', {
        'entry_date': '2026-08-12',
      }, where: 'entry_date IS NULL');
    }
  }

  Future<List<Map<String, dynamic>>> getMetrics({String? metricName}) async {
    final db = await instance.database;
    if (metricName != null && metricName.isNotEmpty) {
      return await db.query(
        'performance_metrics',
        where: 'metric_name = ?',
        whereArgs: [metricName],
        orderBy: 'id ASC',
      );
    }
    return await db.query('performance_metrics', orderBy: 'id ASC');
  }

  Future<int> insertMetric(
    String name,
    String val,
    String target,
    double pct,
  ) async {
    final db = await instance.database;
    return await db.insert('performance_metrics', {
      'metric_name': name,
      'metric_value': val,
      'target_value': target,
      'progress': pct,
      'entry_date': DateTime.now().toIso8601String(),
      'is_synced': 0, // Mark local unsynced record
    });
  }

  Future<int> syncPendingData() async {
    final db = await instance.database;
    return await db.update(
      'performance_metrics',
      {'is_synced': 1},
      where: 'is_synced = ?',
      whereArgs: [0],
    );
  }
}

// ============================================================================
// APP ENTRY POINT & THEME SETUP
// ============================================================================
class GaonKhiladiApp extends StatelessWidget {
  const GaonKhiladiApp({super.key});

  Future<Map<String, dynamic>> _getStartupState() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'isFirstLaunch': prefs.getBool('isFirstLaunch') ?? true,
      'userRole': prefs.getString('userRole') ?? 'athlete',
      'selectedSports':
          prefs.getStringList('selectedSports') ?? <String>['Athletics'],
    };
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GaonKhiladi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF0F5132),
          primary: const Color(0xFF0F5132),
          secondary: const Color(0xFFFFB703),
        ),
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
      ),
      home: FutureBuilder<Map<String, dynamic>>(
        future: _getStartupState(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(color: Color(0xFF0F5132)),
              ),
            );
          }
          final state =
              snapshot.data ?? {'isFirstLaunch': true, 'userRole': 'athlete'};
          final isFirstLaunch = state['isFirstLaunch'] as bool? ?? true;
          final userRole = state['userRole'] as String? ?? 'athlete';
          final selectedSports = List<String>.from(
            (state['selectedSports'] as List?) ?? <String>['Athletics'],
          );
          if (isFirstLaunch) return const OnboardingScreen();
          if (userRole == 'coach') return const CoachNavigationScreen();
          return MainNavigationScreen(initialSports: selectedSports);
        },
      ),
    );
  }
}

// ============================================================================
// ONBOARDING SCREEN
// ============================================================================
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentStep = 1;

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();

  String? _selectedRole;
  final List<String> _selectedSports = [];
  final Map<String, String> _selectedPositions = {};
  String? _selectedStyle;

  final List<String> _sports = [
    'Athletics',
    'Badminton',
    'Football',
    'Cricket',
    'Kabaddi',
    'Taekwondo',
  ];

  static const Map<String, List<String>> _teamSportPositions = {
    'Football': ['Goalkeeper', 'Defender', 'Midfielder', 'Attacker'],
    'Cricket': ['Batsman', 'Bowler', 'All-rounder', 'Wicketkeeper'],
    'Kabaddi': ['Raider', 'Defender', 'All-rounder'],
  };

  bool _isTeamSport(String sport) => _teamSportPositions.containsKey(sport);

  bool _allRequiredTeamPositionsSelected() {
    if (_selectedRole != 'athlete') return true;
    for (final sport in _selectedSports) {
      if (_isTeamSport(sport) && !_selectedPositions.containsKey(sport)) {
        return false;
      }
    }
    return true;
  }

  final List<String> _styles = [
    'Aggressive Attacker',
    'Tactical Counter-Pacer',
    'Defensive Anchor',
    'All-Rounder',
  ];

  void _nextStep() async {
    if (_currentStep < 4) {
      setState(() => _currentStep++);
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isFirstLaunch', false);
      await prefs.setString('userRole', _selectedRole ?? 'athlete');
      await prefs.setStringList(
        'selectedSports',
        List<String>.from(_selectedSports),
      );
      await prefs.setString(
        'userPositions',
        _selectedPositions.entries
            .map((entry) => '${entry.key}: ${entry.value}')
            .join(' | '),
      );

      if (!mounted) return;

      if (_selectedRole == 'coach') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => CoachNavigationScreen(
              coachName: _nameController.text.isNotEmpty
                  ? _nameController.text
                  : 'Coach Pranab Sarma',
            ),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => MainNavigationScreen(
              initialName: _nameController.text.isNotEmpty
                  ? _nameController.text
                  : 'Rahul Kalita',
              initialSports: _selectedSports,
              initialHeight: _heightController.text.isNotEmpty
                  ? _heightController.text
                  : 'Not Provided',
              initialWeight: _weightController.text.isNotEmpty
                  ? _weightController.text
                  : 'Not Provided',
            ),
          ),
        );
      }
    }
  }

  void _previousStep() {
    if (_currentStep > 1) {
      setState(() => _currentStep--);
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color.fromARGB(255, 236, 237, 238),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24.0),
            child: Container(
              constraints: const BoxConstraints(maxWidth: 420),
              padding: const EdgeInsets.all(24.0),
              decoration: BoxDecoration(
                color: const Color(0xFF0F5132),
                borderRadius: BorderRadius.circular(24.0),
                border: Border.all(color: Colors.white10),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 20,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8.0),
                    child: LinearProgressIndicator(
                      value: _currentStep / 4,
                      minHeight: 6,
                      backgroundColor: Colors.white12,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF0F5132),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  if (_currentStep > 1) ...[
                    GestureDetector(
                      onTap: _previousStep,
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.arrow_back_ios,
                            size: 14,
                            color: const Color(0xFF0F5132),
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Back',
                            style: TextStyle(color: Colors.grey, fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                  ],
                  if (_currentStep == 1) _buildStep1(),
                  if (_currentStep == 2) _buildHeightWeightStep(),
                  if (_currentStep == 3) _buildStep2Role(),
                  if (_currentStep == 4) _buildStep3Athletic(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Create Account',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Start your athletic profile setup',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 24),
        _buildTextField(
          label: 'FULL NAME',
          icon: Icons.person_outline,
          controller: _nameController,
          hint: 'e.g. Rahul Kalita',
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'EMAIL ADDRESS',
          icon: Icons.email_outlined,
          controller: _emailController,
          hint: 'gaonkhiladi@example.com',
        ),
        const SizedBox(height: 28),
        _buildActionButton(
          text: 'Continue',
          onPressed:
              (_nameController.text.isNotEmpty &&
                  _emailController.text.isNotEmpty)
              ? _nextStep
              : null,
        ),
      ],
    );
  }

  Widget _buildHeightWeightStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Physical Stats',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Add your height and weight for athletic tracking',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 24),
        _buildTextField(
          label: 'HEIGHT',
          icon: Icons.height,
          controller: _heightController,
          hint: 'e.g., 175 cm',
        ),
        const SizedBox(height: 16),
        _buildTextField(
          label: 'WEIGHT',
          icon: Icons.fitness_center,
          controller: _weightController,
          hint: 'e.g., 68 kg',
        ),
        const SizedBox(height: 28),
        _buildActionButton(text: 'Continue', onPressed: _nextStep),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: TextButton(
            onPressed: () {
              _heightController.clear();
              _weightController.clear();
              _nextStep();
            },
            child: const Text(
              'Skip for now',
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2Role() {
    final roles = [
      {
        'id': 'athlete',
        'title': 'Athlete',
        'desc': 'Track performance & connect with scouts',
        'icon': Icons.fitness_center,
      },
      {
        'id': 'coach',
        'title': 'Coach / Recruiter',
        'desc': 'Discover talent and build team rosters',
        'icon': Icons.track_changes,
      },
      {
        'id': 'guardian',
        'title': 'Parent / Guardian',
        'desc': 'Manage profiles for young athletes',
        'icon': Icons.people_outline,
      },
      {
        'id': 'organization',
        'title': 'Club / Organization',
        'desc': 'Host events & manage league data',
        'icon': Icons.shield_outlined,
      },
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Choose Your Role',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'How will you be using the app?',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 20),
        ...roles.map((role) {
          final isSelected = _selectedRole == role['id'];
          return Container(
            margin: const EdgeInsets.only(bottom: 12),
            child: InkWell(
              onTap: () => setState(() => _selectedRole = role['id'] as String),
              borderRadius: BorderRadius.circular(16),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isSelected
                      ? const Color(0xFF0F5132).withOpacity(0.25)
                      : Colors.black12,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: isSelected
                        ? const Color(0xFF0F5132)
                        : Colors.white10,
                  ),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? const Color(0xFF0F5132).withOpacity(0.3)
                            : Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(
                        role['icon'] as IconData,
                        color: isSelected
                            ? const Color(0xFFFFB703)
                            : Colors.grey,
                        size: 20,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            role['title'] as String,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            role['desc'] as String,
                            style: const TextStyle(
                              color: Colors.grey,
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Icon(
                      isSelected ? Icons.check_circle : Icons.radio_button_off,
                      color: isSelected ? const Color(0xFFFFB703) : Colors.grey,
                      size: 20,
                    ),
                  ],
                ),
              ),
            ),
          );
        }),
        const SizedBox(height: 16),
        _buildActionButton(
          text: 'Continue',
          onPressed: _selectedRole != null ? _nextStep : null,
        ),
      ],
    );
  }

  Widget _buildStep3Athletic() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Athletic Details',
          style: TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 4),
        const Text(
          'Customize your sports preferences',
          style: TextStyle(fontSize: 14, color: Colors.grey),
        ),
        const SizedBox(height: 20),
        const Text(
          'CHOOSE A SPORT',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: _sports.map((sport) {
            final isSelected = _selectedSports.contains(sport);
            return FilterChip(
              label: Text(
                sport,
                style: TextStyle(
                  fontSize: 12,
                  color: isSelected ? Colors.white : Colors.grey,
                ),
              ),
              selected: isSelected,
              selectedColor: const Color(0xFF0F5132),
              backgroundColor: Colors.black12,
              onSelected: (selected) {
                setState(() {
                  if (selected) {
                    _selectedSports.add(sport);
                  } else {
                    _selectedSports.remove(sport);
                    _selectedPositions.remove(sport);
                  }
                });
              },
            );
          }).toList(),
        ),
        if (_selectedRole == 'athlete') ...[
          const SizedBox(height: 16),
          ..._selectedSports.where(_isTeamSport).map((sport) {
            final positions = _teamSportPositions[sport]!;
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$sport POSITION',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  _buildSelectableList(
                    positions,
                    _selectedPositions[sport],
                    (val) => setState(() => _selectedPositions[sport] = val),
                  ),
                ],
              ),
            );
          }),
        ],
        const Text(
          'PLAY STYLE',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        _buildSelectableList(
          _styles,
          _selectedStyle,
          (val) => setState(() => _selectedStyle = val),
        ),
        const SizedBox(height: 24),
        _buildActionButton(
          text: 'Complete Setup',
          onPressed:
              (_selectedSports.isNotEmpty &&
                  _allRequiredTeamPositionsSelected() &&
                  _selectedStyle != null)
              ? _nextStep
              : null,
        ),
      ],
    );
  }

  Widget _buildTextField({
    required String label,
    required IconData icon,
    required TextEditingController controller,
    required String hint,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: Colors.grey,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          style: const TextStyle(color: Colors.white),
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(color: Colors.grey, fontSize: 14),
            prefixIcon: Icon(icon, color: Colors.grey, size: 20),
            filled: true,
            fillColor: Colors.black12,
            contentPadding: const EdgeInsets.symmetric(
              vertical: 14,
              horizontal: 16,
            ),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white10),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Colors.white10),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: Color(0xFF0F5132)),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSelectableList(
    List<String> items,
    String? selectedValue,
    Function(String) onSelect,
  ) {
    return Column(
      children: items.map((item) {
        final isSelected = selectedValue == item;
        return Padding(
          padding: const EdgeInsets.only(bottom: 6.0),
          child: InkWell(
            onTap: () => onSelect(item),
            borderRadius: BorderRadius.circular(10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF0F5132).withOpacity(0.2)
                    : Colors.black12,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isSelected ? const Color(0xFF0F5132) : Colors.white10,
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    item,
                    style: TextStyle(
                      fontSize: 13,
                      color: isSelected ? Colors.white : Colors.grey,
                    ),
                  ),
                  if (isSelected)
                    const Icon(Icons.check, size: 16, color: Color(0xFFFFB703)),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildActionButton({
    required String text,
    required VoidCallback? onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 48,
      child: ElevatedButton(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0F5132),
          disabledBackgroundColor: Colors.white10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 0,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              text,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 15,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(Icons.arrow_forward, size: 18, color: Colors.white),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// BADGE COMPONENT
// ============================================================================
class SubscriptionBadge extends StatelessWidget {
  final bool isSubscribed;

  const SubscriptionBadge({super.key, required this.isSubscribed});

  @override
  Widget build(BuildContext context) {
    final String level = isSubscribed ? 'PRO' : 'FREE';
    final Color backgroundColor = isSubscribed
        ? const Color(0xFFFFB703)
        : Colors.white24;
    final Color textColor = isSubscribed ? Colors.black : Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        level,
        style: TextStyle(
          color: textColor,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }
}

// ============================================================================
// MAIN NAVIGATION & ROOT STATE
// ============================================================================
class MainNavigationScreen extends StatefulWidget {
  final String initialName;
  final List<String> initialSports;
  final String initialHeight;
  final String initialWeight;

  const MainNavigationScreen({
    super.key,
    this.initialName = "e.g. Rahul Kalita",
    this.initialSports = const ["Athletics"],
    this.initialHeight = "e.g. 175 cm",
    this.initialWeight = "e.g. 68 kg",
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

  // late String _athleteHeight;
  // late String _athleteWeight;

  late String _athleteName;
  late List<String> _athleteSports;
  String _athleteDistrict = "Kamrup Rural";
  late String _athleteHeight;
  late String _athleteWeight;
  bool _isSubscribed = false;

  @override
  void initState() {
    super.initState();
    _athleteName = widget.initialName;
    _athleteSports = List.from(widget.initialSports);
    _athleteHeight = widget.initialHeight;
    _athleteWeight = widget.initialWeight;
  }

  void _updateProfile(String newName, String newDistrict) {
    setState(() {
      _athleteName = newName;
      _athleteDistrict = newDistrict;
    });
  }

  void _updateBiometrics(String newHeight, String newWeight) {
    setState(() {
      _athleteHeight = newHeight.isNotEmpty ? newHeight : "Not Provided";
      _athleteWeight = newWeight.isNotEmpty ? newWeight : "Not Provided";
    });
  }

  void _activateSubscription() {
    setState(() {
      _isSubscribed = true;
    });
  }

  void _onTabTapped(int index) {
    setState(() {
      _currentIndex = index;
    });
  }

  void _showSubscriptionBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return _SubscriptionModalContent(onSubscribe: _activateSubscription);
      },
    );
  }

  void _openEditProfileModal() {
    final nameController = TextEditingController(text: _athleteName);
    final districtController = TextEditingController(text: _athleteDistrict);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Edit Profile',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: 'Athlete Name',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: districtController,
                decoration: const InputDecoration(
                  labelText: 'District',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F5132),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: () {
                  _updateProfile(
                    nameController.text.trim(),
                    districtController.text.trim(),
                  );
                  Navigator.pop(context);
                  _showSuccessDialog(
                    context,
                    'Profile Updated',
                    'Your profile details have been saved successfully.',
                  );
                },
                child: const Text('Save Changes'),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final String displaySport = _athleteSports.isEmpty
        ? 'Athletics'
        : _athleteSports.join(', ');

    final List<Widget> tabs = [
      HomeOpportunitiesTab(
        athleteDistrict: _athleteDistrict,
        athleteSports: _athleteSports,
      ),
      PerformanceLeaderboardTab(
        athleteName: _athleteName,
        athleteDistrict: _athleteDistrict,
        athleteSports: _athleteSports,
      ),
      CoachesGatedTab(
        isSubscribed: _isSubscribed,
        onUpgrade: _showSubscriptionBottomSheet,
      ),
      ProfileSettingsTab(
        athleteName: _athleteName,
        athleteSport: displaySport,
        athleteDistrict: _athleteDistrict,
        athleteHeight: _athleteHeight,
        athleteWeight: _athleteWeight,
        isSubscribed: _isSubscribed,
        onUpdateProfile: _updateProfile,
        onUpdateBiometrics: _updateBiometrics,
        onEditProfile: _openEditProfileModal,
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F5132),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'GaonKhiladi',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 20,
              ),
            ),
            Text(
              'Rural Sports Talent Portal • Assam',
              style: TextStyle(
                color: Colors.white.withAlpha(204),
                fontSize: 11,
              ),
            ),
          ],
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Center(
              child: SubscriptionBadge(isSubscribed: _isSubscribed),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.sync_outlined, color: Colors.white),
            tooltip: 'Sync Offline SQLite Data',
            onPressed: () async {
              int count = await DatabaseHelper.instance.syncPendingData();
              if (mounted) {
                _showSuccessDialog(
                  context,
                  'SQLite Database Synced',
                  'Synced $count local offline performance metrics to the remote server.',
                );
              }
            },
          ),
          IconButton(
            icon: const Icon(Icons.language, color: Colors.white),
            tooltip: 'Change Language',
            onPressed: () {
              _showLanguageDialog(context);
            },
          ),
        ],
      ),
      body: tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: _onTabTapped,
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF0F5132),
        unselectedItemColor: Colors.grey[600],
        items: [
          const BottomNavigationBarItem(
            icon: Icon(Icons.newspaper),
            label: 'News & Trials',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.leaderboard),
            label: 'Performance',
          ),
          BottomNavigationBarItem(
            icon: Stack(
              clipBehavior: Clip.none,
              children: [
                const Icon(Icons.forum),
                if (!_isSubscribed)
                  const Positioned(
                    right: -4,
                    top: -4,
                    child: Icon(Icons.lock, size: 12, color: Colors.orange),
                  ),
              ],
            ),
            label: 'Coaches',
          ),
          const BottomNavigationBarItem(
            icon: Icon(Icons.person),
            label: 'Account Details',
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 1: OPPORTUNITIES & TRIALS FEED
// ============================================================================
class HomeOpportunitiesTab extends StatefulWidget {
  final String athleteDistrict;
  final List<String> athleteSports;

  const HomeOpportunitiesTab({
    super.key,
    required this.athleteDistrict,
    required this.athleteSports,
  });

  @override
  State<HomeOpportunitiesTab> createState() => _HomeOpportunitiesTabState();
}

class _HomeOpportunitiesTabState extends State<HomeOpportunitiesTab> {
  // The highlighted registration belongs to this State, so registering a
  // tournament immediately updates this Opportunities page.
  Map<String, String>? _selectedTournament;
  bool _isReminderDismissed = false;

  String get athleteDistrict => widget.athleteDistrict;
  List<String> get athleteSports => widget.athleteSports;

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        if (_selectedTournament != null && !_isReminderDismissed)
          _buildUpcomingTournamentReminder(context),

        if (_selectedTournament != null && !_isReminderDismissed)
          const SizedBox(height: 20),

        // Featured athletics opportunity. It uses the same registration flow
        // as every tournament below and never claims registration in advance.
        if (athleteSports.contains('Athletics')) ...[
          _buildFeaturedAthleticsTrial(context),
          const SizedBox(height: 20),
        ],

        const Text(
          'Active District Tournaments',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 6),
        Text(
          athleteSports.isEmpty
              ? 'No sport-specific opportunities are currently available.'
              : 'Showing opportunities for: ${athleteSports.join(', ')}',
          style: const TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 8),

        if (athleteSports.contains('Taekwondo'))
          _buildInteractiveTournamentCard(
            context,
            'Assam State Taekwondo Cup',
            'Guwahati Indoor Stadium',
            'Sep 02 - Sep 04',
            'Categories: Sub-Junior, Cadet, Junior. Winners receive SAI kit sponsorship.',
            'Taekwondo',
          ),
        if (athleteSports.contains('Kabaddi'))
          _buildInteractiveTournamentCard(
            context,
            'Brahmaputra Valley Kabaddi League',
            'Dibrugarh Sports Complex',
            'Sep 10 - Sep 12',
            'Block level tournament open for rural athletes under 19.',
            'Kabaddi',
          ),
        if (athleteSports.contains('Athletics'))
          _buildInteractiveTournamentCard(
            context,
            'All-Assam Sprint & Relays Championship',
            'Jorhat Stadium',
            'Sep 20 - Sep 22',
            'Official trial event for regional athletic academy admission.',
            'Athletics',
          ),
        if (athleteSports.contains('Football'))
          _buildInteractiveTournamentCard(
            context,
            'Assam Youth Football Championship',
            'Guwahati Sports Complex',
            'Sep 06 - Sep 08',
            'Under-17 football competition for registered district teams.',
            'Football',
          ),
        if (athleteSports.contains('Cricket'))
          _buildInteractiveTournamentCard(
            context,
            'Assam Junior Cricket Trials',
            'Nehru Stadium, Guwahati',
            'Sep 14 - Sep 16',
            'Open trials for junior batsmen, bowlers, all-rounders and wicketkeepers.',
            'Cricket',
          ),
        if (athleteSports.contains('Badminton'))
          _buildInteractiveTournamentCard(
            context,
            'All-Assam Badminton Open',
            'Guwahati Indoor Stadium',
            'Sep 18 - Sep 20',
            'District-level badminton competition for junior athletes.',
            'Badminton',
          ),

        if (athleteSports.isEmpty ||
            !athleteSports.any(
              (sport) => const [
                'Taekwondo',
                'Kabaddi',
                'Athletics',
                'Football',
                'Cricket',
                'Badminton',
              ].contains(sport),
            ))
          _buildNoMatchingTournamentMessage(),

        const SizedBox(height: 24),
        const Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Grassroots Sports News Feed',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text(
              'Live Updates',
              style: TextStyle(
                color: Color(0xFF0F5132),
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildRichNewsCard(
          context,
          title:
              'Assam Government Announces ₹50 Cr Rural Sports Grant & Equipment Guidelines',
          category: 'GOVT SCHEME',
          time: '2 hrs ago',
          imageUrl:
              'https://images.unsplash.com/photo-1461896836934-ffe607ba8211?auto=format&fit=crop&w=600&q=80',
          snippet:
              'Block coaches across Assam will receive monthly equipment packages. Download official PDF guidelines.',
          downloadFileName: 'Assam_Rural_Sports_Grant_2026.pdf',
        ),
        _buildRichNewsCard(
          context,
          title:
              'Khelo India Youth Games Scouting Team Arriving in Sonitpur Next Month',
          category: 'SCOUTING',
          time: '5 hrs ago',
          imageUrl:
              'https://images.unsplash.com/photo-1517649763962-0c623266010b?auto=format&fit=crop&w=600&q=80',
          snippet:
              'National track and field scouts will conduct open physical evaluation tests at Tezpur Stadium.',
          downloadFileName: 'Tezpur_Scouting_Schedule.pdf',
        ),
      ],
    );
  }

  Widget _buildFeaturedAthleticsTrial(BuildContext context) {
    final isRegistered =
        _selectedTournament?['title'] == 'SAI Athletics Selection Trial (U-17)';

    return Card(
      elevation: 3,
      color: const Color(0xFF0F5132),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(18.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0A3622),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on,
                        color: Color(0xFF00FF87),
                        size: 14,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        athleteDistrict,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFFB703),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text(
                    'SAI ASSAM',
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 11),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Text(
              'SAI Athletics Selection Trial (U-17)',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 4),
            const Text(
              'Sarusajai Sports Complex, Guwahati',
              style: TextStyle(color: Color(0xFFE2E8F0)),
            ),
            const Text(
              'Date: Aug 30, 2026 | 07:00 AM',
              style: TextStyle(color: Color(0xFFCBD5E1)),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFFB703),
                foregroundColor: Colors.black,
              ),
              onPressed: () {
                if (isRegistered) {
                  _showAlreadyRegisteredMessage(context);
                  return;
                }
                _showTournamentDialog(
                  context,
                  title: 'SAI Athletics Selection Trial (U-17)',
                  venue: 'Sarusajai Sports Complex, Guwahati',
                  dates: 'Aug 30, 2026 | 07:00 AM',
                  details:
                      'U-17 athletics selection trial. Please arrive before the scheduled reporting time.',
                  sport: 'Athletics',
                );
              },
              icon: Icon(
                isRegistered ? Icons.how_to_reg : Icons.app_registration,
              ),
              label: Text(
                isRegistered ? 'Registered' : 'View & Register',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildUpcomingTournamentReminder(BuildContext context) {
    final tournament = _selectedTournament!;
    final title = tournament['title']!;
    final venue = tournament['venue']!;
    final dates = tournament['dates']!;
    final details = tournament['details']!;
    final sport = tournament['sport']!;

    return Card(
      elevation: 6,
      shadowColor: const Color(0xFF0F5132).withOpacity(0.35),
      color: const Color(0xFF0F5132),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 16, 12, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(
                  Icons.emoji_events,
                  color: Color(0xFFFFB703),
                  size: 24,
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'UPCOMING TOURNAMENT',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 13,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                const Icon(
                  Icons.notifications_active,
                  color: Color(0xFFFFB703),
                  size: 21,
                ),
                IconButton(
                  tooltip: 'Dismiss reminder',
                  onPressed: () => setState(() => _isReminderDismissed = true),
                  icon: const Icon(
                    Icons.close,
                    color: Colors.white70,
                    size: 20,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            const Padding(
              padding: EdgeInsets.only(left: 32),
              child: Text(
                'You are registered',
                style: TextStyle(
                  color: Color(0xFFB7E4C7),
                  fontWeight: FontWeight.w600,
                  fontSize: 12,
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            _reminderInfoRow(Icons.calendar_month, dates),
            _reminderInfoRow(Icons.location_on, venue),
            _reminderInfoRow(Icons.directions_run, sport),
            const SizedBox(height: 8),
            Text(
              details,
              style: const TextStyle(
                color: Color(0xFFE2E8F0),
                fontSize: 12.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.10),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.check_circle, color: Color(0xFFB7E4C7), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Registration confirmed',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => setState(() => _isReminderDismissed = true),
                style: TextButton.styleFrom(foregroundColor: Colors.white70),
                child: const Text('Dismiss'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _reminderInfoRow(IconData icon, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: const Color(0xFFFFB703), size: 17),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(color: Colors.white, fontSize: 12.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNoMatchingTournamentMessage() {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: const Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, color: Color(0xFF0F5132)),
            SizedBox(width: 10),
            Expanded(
              child: Text(
                'No matching competitions are currently available for your selected sports.',
                style: TextStyle(color: Colors.grey, fontSize: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showTournamentDialog(
    BuildContext pageContext, {
    required String title,
    required String venue,
    required String dates,
    required String details,
    required String sport,
  }) {
    final isRegistered = _selectedTournament?['title'] == title;

    showDialog<void>(
      context: pageContext,
      builder: (dialogContext) => AlertDialog(
        title: Text(title),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _dialogInfoRow(Icons.sports, 'Sport', sport),
              _dialogInfoRow(Icons.location_on, 'Venue', venue),
              _dialogInfoRow(Icons.calendar_month, 'Date', dates),
              const SizedBox(height: 8),
              const Text(
                'Important details',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 4),
              Text(details),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Close'),
          ),
          ElevatedButton.icon(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F5132),
              foregroundColor: Colors.white,
            ),
            onPressed: isRegistered
                ? null
                : () {
                    Navigator.of(dialogContext).pop();
                    _registerTournament(
                      title: title,
                      venue: venue,
                      dates: dates,
                      details: details,
                      sport: sport,
                      pageContext: pageContext,
                    );
                  },
            icon: Icon(
              isRegistered ? Icons.check_circle : Icons.app_registration,
            ),
            label: Text(isRegistered ? 'Registered' : 'Register'),
          ),
        ],
      ),
    );
  }

  Widget _dialogInfoRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: const Color(0xFF0F5132)),
          const SizedBox(width: 8),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '$label: ',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  TextSpan(text: value),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _registerTournament({
    required String title,
    required String venue,
    required String dates,
    required String details,
    required String sport,
    required BuildContext pageContext,
  }) {
    if (_selectedTournament?['title'] == title) {
      _showAlreadyRegisteredMessage(pageContext);
      return;
    }

    setState(() {
      _selectedTournament = {
        'title': title,
        'venue': venue,
        'dates': dates,
        'details': details,
        'sport': sport,
      };
      _isReminderDismissed = false;
    });

    _showSuccessDialog(
      pageContext,
      'Registration Successful',
      'You are now registered for "$title".\n\nIt has been added to your upcoming tournament reminder.',
    );
  }

  void _showAlreadyRegisteredMessage(BuildContext context) {
    _showSuccessDialog(
      context,
      'Already Registered',
      'You are already registered for this competition. No duplicate registration was created.',
    );
  }

  String _sportFromTournament(String title) {
    if (title.toLowerCase().contains('taekwondo')) return 'Taekwondo';
    if (title.toLowerCase().contains('kabaddi')) return 'Kabaddi';
    if (title.toLowerCase().contains('football')) return 'Football';
    if (title.toLowerCase().contains('cricket')) return 'Cricket';
    if (title.toLowerCase().contains('badminton')) return 'Badminton';
    return 'Athletics';
  }

  String _athletesForTournament(String title) {
    if (title.toLowerCase().contains('vertical')) return 'Manash';
    if (title.toLowerCase().contains('football')) return 'Rahul, Bishal';
    if (title.toLowerCase().contains('cricket')) return 'Rahul, Bishal';
    if (title.toLowerCase().contains('kabaddi')) return 'Rahul, Bishal';
    return 'Rahul, Bishal, Manash';
  }

  Widget _buildInteractiveTournamentCard(
    BuildContext context,
    String title,
    String venue,
    String dates,
    String details,
    String sport,
  ) {
    final isRegistered = _selectedTournament?['title'] == title;

    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: const Color(0xFFE8F5E9),
          child: Icon(
            isRegistered ? Icons.check_circle : Icons.emoji_events,
            color: const Color(0xFF0F5132),
          ),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text('$venue • $dates'),
        trailing: isRegistered
            ? const Chip(
                label: Text('Registered', style: TextStyle(fontSize: 10)),
                avatar: Icon(Icons.check, size: 15),
              )
            : const Icon(Icons.arrow_forward_ios, size: 16),
        onTap: () => _showTournamentDialog(
          context,
          title: title,
          venue: venue,
          dates: dates,
          details: details,
          sport: sport,
        ),
      ),
    );
  }

  static Widget _buildRichNewsCard(
    BuildContext context, {
    required String title,
    required String category,
    required String time,
    required String imageUrl,
    required String snippet,
    required String downloadFileName,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Image.network(
            imageUrl,
            height: 140,
            width: double.infinity,
            fit: BoxFit.cover,
            errorBuilder: (context, error, stackTrace) => Container(
              height: 140,
              color: Colors.grey[300],
              child: const Center(
                child: Icon(Icons.image, size: 48, color: Colors.grey),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        category,
                        style: const TextStyle(
                          color: Color(0xFF0F5132),
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(color: Colors.grey, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  snippet,
                  style: const TextStyle(color: Colors.black87, fontSize: 13),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F5132),
                    side: const BorderSide(color: Color(0xFF0F5132)),
                  ),
                  onPressed: () {
                    _showSuccessDialog(
                      context,
                      'Document Downloaded',
                      'Saved "$downloadFileName" to local device storage.',
                    );
                  },
                  icon: const Icon(Icons.file_download, size: 18),
                  label: const Text('Download Guidelines (PDF)'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 2: PERFORMANCE METRICS & LEADERBOARD (SQLITE INTEGRATED)
// ============================================================================
class PerformanceLeaderboardTab extends StatefulWidget {
  final String athleteName;
  final String athleteDistrict;
  final List<String> athleteSports;

  const PerformanceLeaderboardTab({
    super.key,
    required this.athleteName,
    required this.athleteDistrict,
    required this.athleteSports,
  });

  @override
  State<PerformanceLeaderboardTab> createState() =>
      _PerformanceLeaderboardTabState();
}

class _PerformanceLeaderboardTabState extends State<PerformanceLeaderboardTab> {
  String _selectedMetricCategory = '100m Sprint';
  late String _selectedLeaderboardSport;
  String _selectedLeaderboardScope = 'State';

  static const List<String> _allLeaderboardSports = [
    'Athletics',
    'Kabaddi',
    'Cricket',
    'Taekwondo',
    'Football',
    'Badminton',
  ];

  List<String> get _leaderboardSports => widget.athleteSports
      .where((sport) => _allLeaderboardSports.contains(sport))
      .toList();

  @override
  void initState() {
    super.initState();
    _selectedLeaderboardSport = _leaderboardSports.isNotEmpty
        ? _leaderboardSports.first
        : 'Athletics';
    _selectedMetricCategory = _defaultMetricForSport(_selectedLeaderboardSport);
  }

  static const List<String> _leaderboardScopes = ['District', 'State'];

  List<String> _metricsForSport(String sport) {
    switch (sport) {
      case 'Athletics':
        return ['100m Sprint', 'Vertical Jump', 'Endurance (1000m)'];
      case 'Football':
        return ['Sprint', 'Agility', 'Endurance'];
      case 'Cricket':
        return ['Bowling Speed', 'Batting Score', 'Throwing Distance'];
      case 'Kabaddi':
        return ['Raid Points', 'Tackle Points', 'Agility'];
      case 'Taekwondo':
        return ['Match Score', 'Kick Speed', 'Agility'];
      case 'Badminton':
        return ['Match Score', 'Smash Speed', 'Agility'];
      default:
        return ['Performance'];
    }
  }

  String _defaultMetricForSport(String sport) {
    final metrics = _metricsForSport(sport);
    return metrics.first;
  }

  void _showSportsMetricSelectorDialog() {
    final metrics = _metricsForSport(_selectedLeaderboardSport);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$_selectedLeaderboardSport Performance Metric'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: metrics.map((metric) {
            return ListTile(
              title: Text(metric),
              trailing: _selectedMetricCategory == metric
                  ? const Icon(Icons.check, color: Color(0xFF0F5132))
                  : null,
              onTap: () {
                setState(() => _selectedMetricCategory = metric);
                Navigator.pop(context);
              },
            );
          }).toList(),
        ),
      ),
    );
  }

  String _formatEntryDate(dynamic rawDate) {
    if (rawDate == null || rawDate.toString().isEmpty) return '';
    final parsed = DateTime.tryParse(rawDate.toString());
    if (parsed == null) return rawDate.toString();
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${parsed.day} ${months[parsed.month - 1]}';
  }

  void _showAddDataModal() {
    final valueController = TextEditingController();
    String metricType = _selectedMetricCategory;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Add New Performance Entry',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: metricType,
                    decoration: const InputDecoration(
                      labelText: 'Sport Event / Metric',
                      border: OutlineInputBorder(),
                    ),
                    items: _metricsForSport(_selectedLeaderboardSport)
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) setModalState(() => metricType = val);
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: valueController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: InputDecoration(
                      labelText: metricType == 'Vertical Jump'
                          ? 'Value (e.g. 60 cm)'
                          : 'Time (e.g. 11.5s)',
                      border: const OutlineInputBorder(),
                      hintText: metricType == 'Vertical Jump' ? '60' : '11.5',
                    ),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F5132),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    onPressed: () async {
                      if (valueController.text.trim().isEmpty) return;

                      String formattedVal = valueController.text.trim();
                      if (metricType == 'Vertical Jump' &&
                          !formattedVal.contains('cm')) {
                        formattedVal = '$formattedVal cm';
                      } else if (metricType != 'Vertical Jump' &&
                          !formattedVal.contains('s')) {
                        formattedVal = '${formattedVal}s';
                      }

                      await DatabaseHelper.instance.insertMetric(
                        metricType,
                        formattedVal,
                        'SAI Benchmark',
                        0.85,
                      );

                      if (mounted) {
                        setState(() {
                          _selectedMetricCategory = metricType;
                        });
                        Navigator.pop(context);
                        _showSuccessDialog(
                          context,
                          'Metric Added',
                          'Data successfully updated!',
                        );
                      }
                    },
                    child: const Text('Add Your latest data'),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildUserPerformanceChart() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: DatabaseHelper.instance.getMetrics(
        metricName: _selectedMetricCategory,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final data = snapshot.data!;
        List<BarChartGroupData> barGroups = [];

        for (int i = 0; i < data.length; i++) {
          final rawVal = data[i]['metric_value'].toString().replaceAll(
            RegExp(r'[^0-9.]'),
            '',
          );
          final double val = double.tryParse(rawVal) ?? 0.0;

          barGroups.add(
            BarChartGroupData(
              x: i + 1,
              barRods: [
                BarChartRodData(
                  toY: val,
                  color: const Color(0xFF0F5132),
                  width: 16,
                  borderRadius: const BorderRadius.only(
                    topLeft: Radius.circular(4),
                    topRight: Radius.circular(4),
                  ),
                ),
              ],
            ),
          );
        }

        return Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '$_selectedMetricCategory History',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const Text(
                          'SQLite Data dynamic visualization',
                          style: TextStyle(fontSize: 11, color: Colors.grey),
                        ),
                      ],
                    ),
                    IconButton(
                      icon: const Icon(Icons.tune, color: Color(0xFF0F5132)),
                      tooltip: 'Select Sports Metric',
                      onPressed: _showSportsMetricSelectorDialog,
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  height: 180,
                  child: barGroups.isEmpty
                      ? const Center(
                          child: Text('No data entered for this sport yet.'),
                        )
                      : BarChart(
                          BarChartData(
                            gridData: const FlGridData(
                              show: true,
                              drawVerticalLine: false,
                            ),
                            titlesData: FlTitlesData(
                              rightTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              topTitles: const AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              leftTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  reservedSize: 36,
                                  getTitlesWidget: (val, meta) => Text(
                                    _selectedLeaderboardSport == 'Athletics'
                                        ? (_selectedMetricCategory ==
                                                  'Vertical Jump'
                                              ? '${val.toInt()}cm'
                                              : '${val.toStringAsFixed(1)}s')
                                        : val.toStringAsFixed(1),
                                    style: const TextStyle(fontSize: 10),
                                  ),
                                ),
                              ),
                              bottomTitles: AxisTitles(
                                sideTitles: SideTitles(
                                  showTitles: true,
                                  getTitlesWidget: (val, meta) {
                                    final index = val.toInt() - 1;
                                    if (index < 0 || index >= data.length) {
                                      return const SizedBox.shrink();
                                    }
                                    return Text(
                                      _formatEntryDate(
                                        data[index]['entry_date'],
                                      ),
                                      style: const TextStyle(fontSize: 10),
                                    );
                                  },
                                ),
                              ),
                            ),
                            borderData: FlBorderData(show: false),
                            barGroups: barGroups,
                          ),
                        ),
                ),
                const SizedBox(height: 12),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0F5132),
                    foregroundColor: Colors.white,
                    minimumSize: const Size(double.infinity, 40),
                  ),
                  onPressed: _showAddDataModal,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add Time / Distance Entry'),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDynamicBenchmarkSection() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: DatabaseHelper.instance.getMetrics(
        metricName: _selectedMetricCategory,
      ),
      builder: (context, snapshot) {
        if (!snapshot.hasData || snapshot.data!.isEmpty) {
          return Card(
            elevation: 2,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$_selectedMetricCategory Benchmark Metric',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Divider(),
                  const Text(
                    'No data available for this metric yet.',
                    style: TextStyle(color: Colors.grey, fontSize: 13),
                  ),
                ],
              ),
            ),
          );
        }

        final latestEntry = snapshot.data!.last;
        final val = latestEntry['metric_value'] ?? 'N/A';
        final target = latestEntry['target_value'] ?? 'SAI Standard';
        final pct = (latestEntry['progress'] as num?)?.toDouble() ?? 0.8;

        return Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SAI Benchmark Metric',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8F5E9),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        _selectedMetricCategory,
                        style: const TextStyle(
                          color: Color(0xFF0F5132),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(),
                _buildMetricRow(
                  _selectedMetricCategory,
                  val.toString(),
                  target.toString(),
                  pct,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showVideoUploadDialog(BuildContext context) {
    String selectedMetric = _selectedMetricCategory;
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.video_call,
                        color: Color(0xFF0F5132),
                        size: 28,
                      ),
                      SizedBox(width: 8),
                      Text(
                        'Upload Verification Video',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Select performance test and upload video for SAI scout review.',
                    style: TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                  const SizedBox(height: 16),
                  DropdownButtonFormField<String>(
                    value: selectedMetric,
                    decoration: const InputDecoration(
                      labelText: 'Performance Test',
                      border: OutlineInputBorder(),
                    ),
                    items: _metricsForSport(_selectedLeaderboardSport)
                        .map((e) => DropdownMenuItem(value: e, child: Text(e)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setStateModal(() => selectedMetric = val);
                      }
                    },
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () {
                            Navigator.pop(context);
                            _showSuccessDialog(
                              context,
                              'Camera Opened',
                              'Captured video clip. Compressed for rural network upload.',
                            );
                          },
                          icon: const Icon(Icons.videocam),
                          label: const Text('Record'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      // Expanded(
                      //   child: ElevatedButton.icon(
                      //     style: ElevatedButton.styleFrom(
                      //       backgroundColor: const Color(0xFF0F5132),
                      //       foregroundColor: Colors.white,
                      //     ),
                      //     onPressed: () {
                      //       Navigator.pop(context);
                      //       _showSuccessDialog(
                      //         context,
                      //         'Video Selected',
                      //         'Selected trial_v1.mp4. Uploading to SAI Guwahati verification server...',
                      //       );
                      //     },
                      //     icon: const Icon(Icons.folder_open),
                      //     label: const Text('Browse File'),
                      //   ),
                      // ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _showFullLeaderboardModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height * 0.75,
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '$_selectedLeaderboardScope $_selectedLeaderboardSport Leaderboard',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                ],
              ),
              const Text(
                'Top 5 qualifies for Offline SAI Camp',
                style: TextStyle(
                  color: Color(0xFF0F5132),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const Divider(),
              Expanded(
                child: ListView(
                  children: _getLeaderboardEntries().asMap().entries.map((
                    entry,
                  ) {
                    final rank = entry.key + 1;
                    final data = entry.value;
                    return _buildLeaderboardTile(
                      context,
                      rank,
                      data['name']!,
                      data['district']!,
                      data['metric']!,
                      isUser: data['name'] == widget.athleteName,
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  List<Map<String, String>> _getLeaderboardEntries() {
    final Map<String, List<Map<String, String>>> data = {
      'Athletics': [
        {'name': 'Bishal Boro', 'district': 'Guwahati', 'metric': '11.30s'},
        {'name': 'Rahul Gogoi', 'district': 'Dibrugarh', 'metric': '11.50s'},
        {'name': 'Deepak Saikia', 'district': 'Silchar', 'metric': '11.70s'},
        {'name': 'Rupam Das', 'district': 'Tezpur', 'metric': '11.72s'},
        {'name': 'Manash Hazarika', 'district': 'Nagaon', 'metric': '11.75s'},
        {'name': 'Anurag Phukan', 'district': 'Jorhat', 'metric': '11.78s'},
        {'name': 'Pranjal Baruah', 'district': 'Golaghat', 'metric': '11.82s'},
        {'name': 'Nilav Kalita', 'district': 'Barpeta', 'metric': '11.84s'},
        {'name': 'Biju Chetia', 'district': 'Tinsukia', 'metric': '11.90s'},
        {'name': 'Kangkan Sarma', 'district': 'Darrang', 'metric': '11.94s'},
      ],
      'Kabaddi': [
        {'name': 'Arjun Das', 'district': 'Kamrup Rural', 'metric': '92 pts'},
        {'name': 'Rohit Boro', 'district': 'Nagaon', 'metric': '89 pts'},
        {'name': 'Milan Saikia', 'district': 'Dibrugarh', 'metric': '87 pts'},
        {'name': 'Pritam Nath', 'district': 'Sonitpur', 'metric': '84 pts'},
        {'name': 'Debajit Bora', 'district': 'Jorhat', 'metric': '82 pts'},
        {'name': 'Amit Kalita', 'district': 'Barpeta', 'metric': '80 pts'},
        {'name': 'Nayan Das', 'district': 'Darrang', 'metric': '78 pts'},
        {'name': 'Bikash Boro', 'district': 'Golaghat', 'metric': '76 pts'},
        {'name': 'Rahul Nath', 'district': 'Tinsukia', 'metric': '74 pts'},
        {'name': 'Suman Das', 'district': 'Cachar', 'metric': '72 pts'},
      ],
      'Cricket': [
        {'name': 'Riyan Das', 'district': 'Kamrup Rural', 'metric': '78 pts'},
        {'name': 'Arup Boro', 'district': 'Guwahati', 'metric': '74 pts'},
        {'name': 'Nitul Saikia', 'district': 'Dibrugarh', 'metric': '71 pts'},
        {'name': 'Rohan Nath', 'district': 'Nagaon', 'metric': '68 pts'},
        {'name': 'Debu Bora', 'district': 'Jorhat', 'metric': '65 pts'},
        {'name': 'Amit Das', 'district': 'Sonitpur', 'metric': '62 pts'},
        {'name': 'Kishan Boro', 'district': 'Barpeta', 'metric': '59 pts'},
        {'name': 'Rahul Nath', 'district': 'Darrang', 'metric': '56 pts'},
        {'name': 'Milan Das', 'district': 'Golaghat', 'metric': '53 pts'},
        {'name': 'Sahil Bora', 'district': 'Cachar', 'metric': '50 pts'},
      ],
      'Taekwondo': [
        {'name': 'Ananya Das', 'district': 'Kamrup Rural', 'metric': '9.4'},
        {'name': 'Priya Boro', 'district': 'Guwahati', 'metric': '9.1'},
        {'name': 'Riya Saikia', 'district': 'Jorhat', 'metric': '8.9'},
        {'name': 'Moumita Nath', 'district': 'Nagaon', 'metric': '8.7'},
        {'name': 'Nandita Bora', 'district': 'Sonitpur', 'metric': '8.5'},
        {'name': 'Ishita Das', 'district': 'Dibrugarh', 'metric': '8.3'},
        {'name': 'Pallavi Boro', 'district': 'Barpeta', 'metric': '8.1'},
        {'name': 'Sneha Nath', 'district': 'Darrang', 'metric': '7.9'},
        {'name': 'Monika Das', 'district': 'Golaghat', 'metric': '7.7'},
        {'name': 'Neha Saikia', 'district': 'Cachar', 'metric': '7.5'},
      ],
      'Football': [
        {'name': 'Abhishek Boro', 'district': 'Kamrup Rural', 'metric': '8.9'},
        {'name': 'Kunal Das', 'district': 'Guwahati', 'metric': '8.7'},
        {'name': 'Sahil Saikia', 'district': 'Dibrugarh', 'metric': '8.5'},
        {'name': 'Rohan Boro', 'district': 'Nagaon', 'metric': '8.3'},
        {'name': 'Ayan Das', 'district': 'Jorhat', 'metric': '8.1'},
        {'name': 'Manish Nath', 'district': 'Sonitpur', 'metric': '7.9'},
        {'name': 'Rituraj Bora', 'district': 'Golaghat', 'metric': '7.7'},
        {'name': 'Dikshant Boro', 'district': 'Barpeta', 'metric': '7.5'},
        {'name': 'Parth Das', 'district': 'Darrang', 'metric': '7.3'},
        {'name': 'Aman Saikia', 'district': 'Cachar', 'metric': '7.1'},
      ],
      'Badminton': [
        {'name': 'Ritik Das', 'district': 'Kamrup Rural', 'metric': '21-17'},
        {'name': 'Aditya Boro', 'district': 'Guwahati', 'metric': '21-18'},
        {'name': 'Vivek Saikia', 'district': 'Jorhat', 'metric': '21-19'},
        {'name': 'Ankit Bora', 'district': 'Dibrugarh', 'metric': '21-20'},
        {'name': 'Harsh Das', 'district': 'Nagaon', 'metric': '20-18'},
        {'name': 'Dev Boro', 'district': 'Sonitpur', 'metric': '20-19'},
        {'name': 'Aryan Nath', 'district': 'Barpeta', 'metric': '19-17'},
        {'name': 'Rishav Das', 'district': 'Golaghat', 'metric': '19-18'},
        {'name': 'Karan Saikia', 'district': 'Darrang', 'metric': '18-16'},
        {'name': 'Yash Bora', 'district': 'Cachar', 'metric': '18-17'},
      ],
    };

    final all = data[_selectedLeaderboardSport] ?? [];
    if (_selectedLeaderboardScope == 'State') return all;

    final districtEntries = all
        .where((entry) => entry['district'] == widget.athleteDistrict)
        .toList();

    return districtEntries.isNotEmpty ? districtEntries : all.take(5).toList();
  }

  List<Widget> _buildFilteredLeaderboardTiles(BuildContext context) {
    final entries = _getLeaderboardEntries();
    final widgets = <Widget>[];
    bool userShown = false;

    for (int i = 0; i < entries.length; i++) {
      final entry = entries[i];
      final isUser = entry['name'] == widget.athleteName;
      if (isUser) userShown = true;
      widgets.add(
        _buildLeaderboardTile(
          context,
          i + 1,
          isUser ? '${widget.athleteName} (You)' : entry['name']!,
          entry['district']!,
          entry['metric']!,
          isUser: isUser,
        ),
      );
    }

    if (!userShown) {
      widgets.add(
        const Padding(
          padding: EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            children: [
              Expanded(child: Divider()),
              Padding(
                padding: EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  'Your Position',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.grey,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Expanded(child: Divider()),
            ],
          ),
        ),
      );
      widgets.add(
        _buildLeaderboardTile(
          context,
          entries.length + 1,
          '${widget.athleteName} (You)',
          widget.athleteDistrict,
          _selectedLeaderboardSport == 'Athletics' ? '11.88s' : 'Current',
          isUser: true,
        ),
      );
    }

    return widgets;
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        _buildUserPerformanceChart(),
        const SizedBox(height: 16),
        _buildDynamicBenchmarkSection(),
        const SizedBox(height: 16),
        Card(
          color: const Color(0xFFE8F5E9),
          child: ListTile(
            leading: const Icon(
              Icons.video_call,
              color: Color(0xFF0F5132),
              size: 36,
            ),
            title: const Text(
              'Upload Verification Video',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('Low-bandwidth mode enabled for Assam 3G/4G.'),
            trailing: ElevatedButton(
              onPressed: () => _showVideoUploadDialog(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F5132),
                foregroundColor: Colors.white,
              ),
              child: const Text('Upload'),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedLeaderboardSport,
                decoration: const InputDecoration(
                  labelText: 'Sport',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: _leaderboardSports
                    .map(
                      (sport) =>
                          DropdownMenuItem(value: sport, child: Text(sport)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() {
                      _selectedLeaderboardSport = value;
                      _selectedMetricCategory = _defaultMetricForSport(value);
                    });
                  }
                },
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: DropdownButtonFormField<String>(
                value: _selectedLeaderboardScope,
                decoration: const InputDecoration(
                  labelText: 'Scope',
                  border: OutlineInputBorder(),
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 8,
                  ),
                ),
                items: _leaderboardScopes
                    .map(
                      (scope) =>
                          DropdownMenuItem(value: scope, child: Text(scope)),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value != null) {
                    setState(() => _selectedLeaderboardScope = value);
                  }
                },
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              _selectedLeaderboardScope == 'State'
                  ? 'Assam State Leaderboard ($_selectedLeaderboardSport)'
                  : '${widget.athleteDistrict} District Leaderboard ($_selectedLeaderboardSport)',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const Text('U-17 Boys', style: TextStyle(color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 12),
        ..._buildFilteredLeaderboardTiles(context),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF0F5132),
            side: const BorderSide(color: Color(0xFF0F5132)),
            minimumSize: const Size(double.infinity, 44),
          ),
          onPressed: () => _showFullLeaderboardModal(context),
          icon: const Icon(Icons.format_list_bulleted),
          label: Text(
            'View Entire $_selectedLeaderboardScope Leaderboard',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  static Widget _buildMetricRow(
    String title,
    String val,
    String target,
    double pct,
  ) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
              Text(
                val,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF0F5132),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: pct >= 0.95
                      ? Colors.green
                      : pct >= 0.80
                      ? Colors.amber
                      : Colors.red,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 8),
              Text(
                pct >= 0.95
                    ? 'Top 5 / National Standard'
                    : pct >= 0.80
                    ? 'Around Average'
                    : 'Below Average',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: pct >= 0.95
                      ? Colors.green
                      : pct >= 0.80
                      ? Colors.amber.shade800
                      : Colors.red,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            target,
            style: const TextStyle(fontSize: 11, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  static Widget _buildLeaderboardTile(
    BuildContext context,
    int rank,
    String name,
    String district,
    String metric, {
    bool isUser = false,
  }) {
    return LeaderboardTile(
      rank: rank,
      name: name,
      district: district,
      metric: metric,
      isUser: isUser,
    );
  }
}

// ============================================================================
// TAB 3: CONTACT COACHES & GATED PRO SUBSCRIPTION ACCESS
// ============================================================================
class CoachesGatedTab extends StatelessWidget {
  final bool isSubscribed;
  final VoidCallback onUpgrade;

  const CoachesGatedTab({
    super.key,
    required this.isSubscribed,
    required this.onUpgrade,
  });

  @override
  Widget build(BuildContext context) {
    if (!isSubscribed) {
      return ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Card(
            color: const Color(0xFFFFFBEB),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: Color(0xFFFFB703), width: 1.5),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                children: [
                  const Icon(Icons.lock, size: 48, color: Color(0xFFFFB703)),
                  const SizedBox(height: 12),
                  const Text(
                    'Unlock Direct Coach & Scout Access',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'You are currently on the Free Plan. Upgrading to Pro Athlete Pass unlocks direct messaging, video reviews, and official SAI scout referrals.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.black87, fontSize: 13),
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF0F5132),
                      foregroundColor: Colors.white,
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    onPressed: onUpgrade,
                    icon: const Icon(Icons.star, color: Color(0xFFFFB703)),
                    label: const Text(
                      'Upgrade to Pro Pass (₹49/mo)',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'Features Included with Pro Pass:',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          _buildFeaturePreviewTile(
            icon: Icons.chat_bubble_outline,
            title: '1-on-1 Direct Scout Messaging',
            description:
                'Chat directly with verified Sports Authority of India (SAI) coaches and state talent selectors.',
          ),
          _buildFeaturePreviewTile(
            icon: Icons.video_library_outlined,
            title: 'Sprint Form & Technique Breakdown',
            description:
                'Get individual video analyses and custom drill feedback from senior athletic trainers.',
          ),
          _buildFeaturePreviewTile(
            icon: Icons.verified_outlined,
            title: 'Priority Selection Referral',
            description:
                'Your performance metrics and video trials get highlighted at the top of coach dashboards.',
          ),
        ],
      );
    }

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          color: const Color(0xFF0F5132),
          child: const Padding(
            padding: EdgeInsets.all(16.0),
            child: Row(
              children: [
                Icon(Icons.ondemand_video, color: Color(0xFFFFB703), size: 32),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Pro Athlete Vault Active',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        'Direct scout messaging and 14 video modules unlocked.',
                        style: TextStyle(color: Colors.white70, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Assam District Coaches & SAI Scouts',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: const Text('Coach Pranab Sarma'),
            subtitle: const Text(
              'SAI Athletics Coach • Guwahati Sports Complex',
            ),
            trailing: const Icon(Icons.message, color: Color(0xFF0F5132)),
            onTap: () {
              _showSuccessDialog(
                context,
                'Messaging Coach Pranab',
                'Chat window initialized. Connected to official SAI channel.',
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: const Text('Jiten Das (Scout)'),
            subtitle: const Text('State Selector • Assam Olympic Association'),
            trailing: const Icon(Icons.message, color: Color(0xFF0F5132)),
            onTap: () {
              _showSuccessDialog(
                context,
                'Messaging Scout Jiten Das',
                'Chat window initialized. Official Assam Olympic Association portal.',
              );
            },
          ),
        ),
        Card(
          child: ListTile(
            leading: const CircleAvatar(child: Icon(Icons.person)),
            title: const Text('Coach Manoranjan Bezbaruah'),
            subtitle: const Text('District Sports Officer • Kamrup Rural'),
            trailing: const Icon(Icons.message, color: Color(0xFF0F5132)),
            onTap: () {
              _showSuccessDialog(
                context,
                'Messaging Officer Manoranjan',
                'Chat window initialized. Connected to DSO Kamrup Rural desk.',
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturePreviewTile({
    required IconData icon,
    required String title,
    required String description,
  }) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            CircleAvatar(
              backgroundColor: const Color(0xFFE8F5E9),
              child: Icon(icon, color: const Color(0xFF0F5132)),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: const TextStyle(color: Colors.grey, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// PRO SUBSCRIPTION BOTTOM SHEET MODAL
// ============================================================================
class _SubscriptionModalContent extends StatelessWidget {
  final VoidCallback onSubscribe;

  const _SubscriptionModalContent({required this.onSubscribe});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Pro Athlete Pass',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const Text(
            'Get discovered by national level selectors and receive targeted athletic coaching.',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 16),
          const ListTile(
            leading: Icon(Icons.check_circle, color: Color(0xFF0F5132)),
            title: Text('Direct chat with SAI District Coaches'),
          ),
          const ListTile(
            leading: Icon(Icons.check_circle, color: Color(0xFF0F5132)),
            title: Text('Video performance review by trainers'),
          ),
          const ListTile(
            leading: Icon(Icons.check_circle, color: Color(0xFF0F5132)),
            title: Text('Verified Badge on District Leaderboards'),
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F5132),
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 48),
            ),
            onPressed: () {
              Navigator.pop(context);
              onSubscribe();
              _showSuccessDialog(
                context,
                'Pro Pass Activated!',
                'Welcome to GaonKhiladi Pro. You can now direct message coaches and scouts.',
              );
            },
            child: const Text('Proceed to Payment (₹49/mo)'),
          ),
        ],
      ),
    );
  }
}

// ============================================================================
// TAB 4: ACCOUNT DETAILS & PROFILE SETTINGS
// ============================================================================
class ProfileSettingsTab extends StatelessWidget {
  final String athleteName;
  final String athleteSport;
  final String athleteDistrict;
  final String athleteHeight;
  final String athleteWeight;
  final bool isSubscribed;
  final Function(String, String) onUpdateProfile;
  final Function(String, String) onUpdateBiometrics;
  final VoidCallback onEditProfile;

  const ProfileSettingsTab({
    super.key,
    required this.athleteName,
    required this.athleteSport,
    required this.athleteDistrict,
    required this.athleteHeight,
    required this.athleteWeight,
    required this.isSubscribed,
    required this.onUpdateProfile,
    required this.onUpdateBiometrics,
    required this.onEditProfile,
  });

  void _openEditBiometricsModal(BuildContext context) {
    final heightController = TextEditingController(
      text: athleteHeight == "Not Provided" ? "" : athleteHeight,
    );
    final weightController = TextEditingController(
      text: athleteWeight == "Not Provided" ? "" : athleteWeight,
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(context).viewInsets.bottom + 24,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Update Height & Weight',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: heightController,
                decoration: const InputDecoration(
                  labelText: 'Height',
                  hintText: 'e.g. 175 cm',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: weightController,
                decoration: const InputDecoration(
                  labelText: 'Weight',
                  hintText: 'e.g. 68 kg',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0F5132),
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 44),
                ),
                onPressed: () {
                  onUpdateBiometrics(
                    heightController.text.trim(),
                    weightController.text.trim(),
                  );
                  Navigator.pop(context);
                  _showSuccessDialog(
                    context,
                    'Stats Updated',
                    'Height and weight updated successfully.',
                  );
                },
                child: const Text('Save Details'),
              ),
            ],
          ),
        );
      },
    );
  }

  void _openSubMenu(BuildContext context, String type) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setStateModal) {
            bool switch1 = true;
            bool switch2 = false;

            Widget content;
            switch (type) {
              case 'account':
                content = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Account & Security',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    const ListTile(
                      leading: Icon(Icons.badge, color: Color(0xFF0F5132)),
                      title: Text('SAI Registration Number'),
                      subtitle: Text('GAON-AS-88219 (Verified)'),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.phone,
                        color: Color(0xFF0F5132),
                      ),
                      title: const Text('Linked Phone Number'),
                      subtitle: const Text('+91 98*** ***10'),
                      trailing: TextButton(
                        onPressed: () {},
                        child: const Text('Change'),
                      ),
                    ),
                    const ListTile(
                      leading: Icon(
                        Icons.verified_user,
                        color: Color(0xFF0F5132),
                      ),
                      title: Text('Age Verification'),
                      subtitle: Text('Verified by District Sports Officer'),
                    ),
                  ],
                );
                break;
              case 'privacy':
                content = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Privacy & Video Visibility',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Public Video Visibility'),
                      subtitle: const Text(
                        'Allow certified scouts across India to view trial videos',
                      ),
                      value: switch1,
                      activeColor: const Color(0xFF0F5132),
                      onChanged: (val) => setStateModal(() => switch1 = val),
                    ),
                    SwitchListTile(
                      title: const Text('Hide Phone Number'),
                      subtitle: const Text(
                        'Only show messaging option to verified SAI coaches',
                      ),
                      value: switch2,
                      activeColor: const Color(0xFF0F5132),
                      onChanged: (val) => setStateModal(() => switch2 = val),
                    ),
                  ],
                );
                break;
              case 'data':
                content = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Data & Compression Settings',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Low-Bandwidth Mode (Assam 3G/4G)'),
                      subtitle: const Text(
                        'Automatically compresses video uploads to < 5MB',
                      ),
                      value: switch1,
                      activeColor: const Color(0xFF0F5132),
                      onChanged: (val) => setStateModal(() => switch1 = val),
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.cleaning_services,
                        color: Color(0xFF0F5132),
                      ),
                      title: const Text('Clear Video Cache'),
                      subtitle: const Text('Frees 45 MB of storage'),
                      onTap: () {
                        Navigator.pop(context);
                        _showSuccessDialog(
                          context,
                          'Cache Cleared',
                          'App cache cleared successfully.',
                        );
                      },
                    ),
                  ],
                );
                break;
              case 'notifications':
                content = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Notifications & Alerts',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SwitchListTile(
                      title: const Text('Guwahati Trial Alerts'),
                      subtitle: const Text(
                        'Receive instant notifications for local trials',
                      ),
                      value: switch1,
                      activeColor: const Color(0xFF0F5132),
                      onChanged: (val) => setStateModal(() => switch1 = val),
                    ),
                    SwitchListTile(
                      title: const Text('SMS Backup Alerts'),
                      subtitle: const Text(
                        'Send trial invites via SMS when offline',
                      ),
                      value: switch1,
                      activeColor: const Color(0xFF0F5132),
                      onChanged: (val) => setStateModal(() => switch1 = val),
                    ),
                  ],
                );
                break;
              case 'help':
              default:
                content = Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Help & Support',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    ListTile(
                      leading: const Icon(
                        Icons.question_answer,
                        color: Color(0xFF0F5132),
                      ),
                      title: const Text('How to get verified by SAI?'),
                      onTap: () {},
                    ),
                    ListTile(
                      leading: const Icon(
                        Icons.contact_support,
                        color: Color(0xFF0F5132),
                      ),
                      title: const Text('Contact Guwahati District Officer'),
                      subtitle: const Text('dso-guwahati@assam.gov.in'),
                      onTap: () {},
                    ),
                  ],
                );
                break;
            }

            return Padding(padding: const EdgeInsets.all(24.0), child: content);
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          elevation: 2,
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 32,
                  backgroundColor: Color(0xFF0F5132),
                  child: Icon(Icons.person, size: 36, color: Colors.white),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        athleteName,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '$athleteSport • $athleteDistrict',
                        style: const TextStyle(color: Colors.grey),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'SAI Verified ID: #GAON-AS-882',
                        style: TextStyle(
                          fontSize: 11,
                          color: Color(0xFF0F5132),
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Color(0xFF0F5132)),
                  onPressed: onEditProfile,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Card component in build():
        Card(
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildBiometricCol('Height', athleteHeight),
                    _buildBiometricCol('Weight', athleteWeight),
                    _buildBiometricCol('District', athleteDistrict),
                  ],
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => _openEditBiometricsModal(context),
                    icon: const Icon(
                      Icons.edit,
                      size: 16,
                      color: Color(0xFF0F5132),
                    ),
                    label: const Text(
                      'Edit Height & Weight',
                      style: TextStyle(color: Color(0xFF0F5132), fontSize: 12),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static Widget _buildBiometricCol(String label, String val) {
    return Column(
      children: [
        Text(
          val,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
        ),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
      ],
    );
  }

  static Widget _buildSettingsTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon, color: const Color(0xFF0F5132)),
      title: Text(
        title,
        style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14),
      ),
      subtitle: Text(subtitle, style: const TextStyle(fontSize: 12)),
      trailing: const Icon(Icons.chevron_right, size: 20),
      onTap: onTap,
    );
  }
}

// ============================================================================
// SHARED DIALOG UTILITIES
// ============================================================================
void _showSuccessDialog(BuildContext context, String title, String message) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      content: Text(message),
      actions: [
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF0F5132),
            foregroundColor: Colors.white,
          ),
          onPressed: () => Navigator.pop(context),
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

void _showLanguageDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Select App Language'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
            title: const Text('English'),
            trailing: const Icon(Icons.check_circle, color: Color(0xFF0F5132)),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            title: const Text('অসমীয়া (Assamese)'),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            title: const Text('हिंदी (Hindi)'),
            onTap: () => Navigator.pop(context),
          ),
        ],
      ),
    ),
  );
}

// ============================================================================
// EXTRACTED REUSABLE LEADERBOARD TILE WIDGET
// ============================================================================
class LeaderboardTile extends StatelessWidget {
  final int rank;
  final String name;
  final String district;
  final String metric;
  final bool isUser;

  const LeaderboardTile({
    super.key,
    required this.rank,
    required this.name,
    required this.district,
    required this.metric,
    this.isUser = false,
  });

  @override
  Widget build(BuildContext context) {
    bool isOfflineSelected = rank <= 5;

    Color? medalColor;
    if (rank == 1) {
      medalColor = const Color(0xFFFFD700); // Gold
    } else if (rank == 2) {
      medalColor = const Color(0xFFC0C0C0); // Silver
    } else if (rank == 3) {
      medalColor = const Color(0xFFCD7F32); // Bronze
    }

    return Card(
      elevation: isOfflineSelected ? 2 : 1,
      color: isUser
          ? const Color(0xFFE8F5E9)
          : (isOfflineSelected ? const Color(0xFFFFFBEB) : Colors.white),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isUser
              ? const Color(0xFF0F5132)
              : (isOfflineSelected
                    ? const Color(0xFFFFB703)
                    : Colors.transparent),
          width: isUser || isOfflineSelected ? 1.5 : 0,
        ),
      ),
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor:
              medalColor ??
              (isUser
                  ? const Color(0xFF0F5132)
                  : (isOfflineSelected
                        ? const Color(0xFFFFB703)
                        : Colors.grey[200])),
          child: medalColor != null
              ? Icon(
                  Icons.workspace_premium,
                  color: rank == 2 ? Colors.black87 : Colors.white,
                )
              : Text(
                  '#$rank',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isUser ? Colors.white : Colors.black,
                  ),
                ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                name,
                style: TextStyle(
                  fontWeight: isUser || isOfflineSelected
                      ? FontWeight.bold
                      : FontWeight.normal,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (isOfflineSelected)
              Container(
                margin: const EdgeInsets.only(left: 4),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: const Color(0xFF0F5132),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.verified, color: Color(0xFFFFB703), size: 10),
                    SizedBox(width: 2),
                    Text(
                      'OFFLINE SELECTION QUALIFIED',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 8,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        subtitle: Text('District: $district'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(metric, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(width: 4),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, size: 20, color: Colors.grey),
              onSelected: (String result) {
                if (result == 'video') {
                  showDialog(
                    context: context,
                    builder: (ctx) => AlertDialog(
                      title: Text('$name Verification Clip'),
                      content: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            height: 180,
                            color: Colors.black12,
                            child: const Center(
                              child: Icon(
                                Icons.play_circle_fill,
                                size: 50,
                                color: Color(0xFF0F5132),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Text('100m Sprint Record: $metric'),
                        ],
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(ctx),
                          child: const Text('Close'),
                        ),
                      ],
                    ),
                  );
                } else if (result == 'profile') {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Opening $name\'s profile...')),
                  );
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                const PopupMenuItem<String>(
                  value: 'video',
                  child: Row(
                    children: [
                      Icon(
                        Icons.play_circle_outline,
                        color: Color(0xFF0F5132),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text('Watch Video Proof'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'profile',
                  child: Row(
                    children: [
                      Icon(
                        Icons.person_outline,
                        color: Color(0xFF0F5132),
                        size: 18,
                      ),
                      SizedBox(width: 8),
                      Text('View Full Profile'),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================================
// COACH APPLICATION
// Integrated into the same Dart file as the athlete application.
// ============================================================================

class _CoachAthleteRecord {
  final String name;
  final String district;
  final String sport;
  final String metric;
  final String status;
  final int rank;
  final List<double> performanceValues;
  final List<String> performanceDates;

  const _CoachAthleteRecord({
    required this.name,
    required this.district,
    required this.sport,
    required this.metric,
    required this.status,
    required this.rank,
    required this.performanceValues,
    required this.performanceDates,
  });
}

class CoachNavigationScreen extends StatefulWidget {
  final String coachName;

  const CoachNavigationScreen({
    super.key,
    this.coachName = 'Coach Pranab Sarma',
  });

  @override
  State<CoachNavigationScreen> createState() => _CoachNavigationScreenState();
}

class _CoachNavigationScreenState extends State<CoachNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final tabs = [
      CoachCompetitionsTab(coachName: widget.coachName),
      const CoachAthletesPerformanceTab(),
      const CoachesNetworkTab(),
      CoachAccountTab(coachName: widget.coachName),
    ];

    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F5132),
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'GaonKhiladi • Coach Desk',
              style: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 18,
              ),
            ),
            Text(
              'Assam Sports Authority • Talent Portal',
              style: TextStyle(
                color: Colors.white.withOpacity(0.8),
                fontSize: 11,
              ),
            ),
          ],
        ),
      ),
      body: tabs[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        type: BottomNavigationBarType.fixed,
        selectedItemColor: const Color(0xFF0F5132),
        unselectedItemColor: Colors.grey[600],
        items: const [
          BottomNavigationBarItem(
            icon: Icon(Icons.emoji_events),
            label: 'Competitions',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.groups), label: 'Athletes'),
          BottomNavigationBarItem(icon: Icon(Icons.forum), label: 'Network'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }
}

class CoachCompetitionsTab extends StatefulWidget {
  final String coachName;

  const CoachCompetitionsTab({super.key, required this.coachName});

  @override
  State<CoachCompetitionsTab> createState() => _CoachCompetitionsTabState();
}

class _CoachCompetitionsTabState extends State<CoachCompetitionsTab> {
  static const List<_CoachAthleteRecord> _athletes = [
    _CoachAthleteRecord(
      name: 'Rahul Kalita',
      district: 'Kamrup Rural',
      sport: 'Athletics',
      metric: '11.88s',
      status: 'Registered - Upcoming Aug 30 Trial',
      rank: 9,
      performanceValues: [12.12, 12.02, 11.88],
      performanceDates: ['2026-08-12', '2026-08-20', '2026-08-26'],
    ),
    _CoachAthleteRecord(
      name: 'Bishal Boro',
      district: 'Guwahati',
      sport: 'Athletics',
      metric: '11.30s',
      status: 'Qualified - SAI Camp',
      rank: 1,
      performanceValues: [11.72, 11.48, 11.30],
      performanceDates: ['2026-08-10', '2026-08-18', '2026-08-26'],
    ),
    _CoachAthleteRecord(
      name: 'Manash Hazarika',
      district: 'Nagaon',
      sport: 'Athletics',
      metric: '58 cm',
      status: 'Video Pending Review',
      rank: 5,
      performanceValues: [52, 55, 58],
      performanceDates: ['2026-08-11', '2026-08-19', '2026-08-26'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final competitions = [
      {
        'title': 'SAI Athletics Selection Trial (U-17)',
        'date': '30 Aug 2026',
        'venue': 'Sarusajai Sports Complex, Guwahati',
        'athletes': 'Rahul, Bishal',
        'sport': 'Athletics',
        'details':
            'SAI selection trial. Coaches should ensure athletes arrive early with registration documents.',
        'status': 'Upcoming',
      },
      {
        'title': 'Assam State Athletics Championship',
        'date': '20–22 Sep 2026',
        'venue': 'Jorhat Stadium',
        'athletes': 'Rahul, Bishal, Manash',
        'sport': 'Athletics',
        'details':
            'State-level championship. Review athlete readiness and confirm participation before the event.',
        'status': 'Upcoming',
      },
      {
        'title': 'District Vertical Jump Meet',
        'date': '18 Aug 2026',
        'venue': 'Nagaon Sports Complex',
        'athletes': 'Manash',
        'sport': 'Athletics',
        'details':
            'Completed district competition. Results can be reviewed in the athlete performance history.',
        'status': 'Completed',
      },
    ];

    final selectedTournament = _selectedTournament;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          color: const Color(0xFF0F5132),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                const CircleAvatar(
                  radius: 28,
                  backgroundColor: Color(0xFFFFB703),
                  child: Icon(Icons.sports, color: Colors.black, size: 30),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.coachName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      Text(
                        '${_athletes.length} athletes under your roster',
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 20),
        const Text(
          'Upcoming Tournaments',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        if (selectedTournament != null)
          _buildUpcomingTournamentCard(selectedTournament)
        else
          Card(
            elevation: 1,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_note,
                    color: Color(0xFF0F5132),
                    size: 30,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Select an active district tournament below to add it to your upcoming tournaments.',
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 22),
        const Text(
          'Competitions & Trials',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        ...competitions.map(
          (competition) => Card(
            margin: const EdgeInsets.only(bottom: 10),
            child: ListTile(
              contentPadding: const EdgeInsets.all(12),
              leading: CircleAvatar(
                backgroundColor: competition['status'] == 'Upcoming'
                    ? const Color(0xFFE8F5E9)
                    : Colors.grey[200],
                child: Icon(
                  competition['status'] == 'Upcoming'
                      ? Icons.event_available
                      : Icons.check_circle_outline,
                  color: const Color(0xFF0F5132),
                ),
              ),
              title: Text(
                competition['title']!,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: 5),
                child: Text(
                  '${competition['date']} • ${competition['venue']}\n'
                  'Athletes: ${competition['athletes']}',
                ),
              ),
              isThreeLine: true,
              trailing: Text(
                competition['status']!,
                style: TextStyle(
                  color: competition['status'] == 'Upcoming'
                      ? const Color(0xFF0F5132)
                      : Colors.grey[700],
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        const Text(
          'Sports World News',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        _buildNewsCard(
          'National athletics selection season enters its final phase',
          'Athletics',
          'Review upcoming trials and athlete readiness.',
        ),
        _buildNewsCard(
          'Grassroots sports programs expand district-level scouting',
          'Grassroots',
          'New opportunities are opening for developing athletes.',
        ),
        _buildNewsCard(
          'Assam sports calendar adds more youth competitions',
          'Assam Sports',
          'Keep track of dates and plan athlete participation early.',
        ),
      ],
    );
  }

  Map<String, String>? _selectedTournament;

  Widget _buildUpcomingTournamentCard(Map<String, String> tournament) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE8F5E9),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: const Icon(
                    Icons.emoji_events,
                    color: Color(0xFF0F5132),
                    size: 30,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    tournament['title']!,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            _buildTournamentInfoRow(Icons.calendar_today, tournament['dates']!),
            const SizedBox(height: 8),
            _buildTournamentInfoRow(Icons.location_on, tournament['venue']!),
            const SizedBox(height: 8),
            _buildTournamentInfoRow(Icons.sports, tournament['sport']!),
            const SizedBox(height: 8),
            _buildTournamentInfoRow(Icons.groups, 'District Tournament'),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                tournament['details']!,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.people, size: 18, color: Color(0xFF0F5132)),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Your athletes: ${tournament['athletes']!}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                TextButton(
                  onPressed: () => setState(() => _selectedTournament = null),
                  child: const Text('Remove'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTournamentInfoRow(IconData icon, String text) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 18, color: const Color(0xFF0F5132)),
        const SizedBox(width: 8),
        Expanded(child: Text(text, style: const TextStyle(fontSize: 13))),
      ],
    );
  }

  static Widget _buildNewsCard(String title, String category, String snippet) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFFFFFBEB),
          child: Icon(Icons.newspaper, color: Color(0xFF0F5132)),
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text('$category • $snippet'),
        ),
      ),
    );
  }
}

class CoachAthletesPerformanceTab extends StatefulWidget {
  const CoachAthletesPerformanceTab({super.key});

  @override
  State<CoachAthletesPerformanceTab> createState() =>
      _CoachAthletesPerformanceTabState();
}

class _CoachAthletesPerformanceTabState
    extends State<CoachAthletesPerformanceTab> {
  int _selectedIndex = 0;

  static const List<_CoachAthleteRecord> _athletes = [
    _CoachAthleteRecord(
      name: 'Rahul Kalita',
      district: 'Kamrup Rural',
      sport: 'Athletics • 100m Sprint',
      metric: '11.88s',
      status: 'Registered - Upcoming Aug 30 Trial',
      rank: 9,
      performanceValues: [12.12, 12.02, 11.88],
      performanceDates: ['2026-08-12', '2026-08-20', '2026-08-26'],
    ),
    _CoachAthleteRecord(
      name: 'Bishal Boro',
      district: 'Guwahati',
      sport: 'Athletics • 100m Sprint',
      metric: '11.30s',
      status: 'Qualified - SAI Camp',
      rank: 1,
      performanceValues: [11.72, 11.48, 11.30],
      performanceDates: ['2026-08-10', '2026-08-18', '2026-08-26'],
    ),
    _CoachAthleteRecord(
      name: 'Manash Hazarika',
      district: 'Nagaon',
      sport: 'Athletics • Vertical Jump',
      metric: '58 cm',
      status: 'Video Pending Review',
      rank: 5,
      performanceValues: [52, 55, 58],
      performanceDates: ['2026-08-11', '2026-08-19', '2026-08-26'],
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final athlete = _athletes[_selectedIndex];
    final firstNames = _athletes.map((a) => a.name.split(' ').first).toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'My Athletes',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        const Text(
          'Select an athlete to view their performance data.',
          style: TextStyle(color: Colors.grey, fontSize: 12),
        ),
        const SizedBox(height: 14),
        SizedBox(
          height: 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: firstNames.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final selected = index == _selectedIndex;
              return ChoiceChip(
                label: Text(firstNames[index]),
                selected: selected,
                selectedColor: const Color(0xFF0F5132),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                  fontWeight: FontWeight.w600,
                ),
                onSelected: (_) => setState(() => _selectedIndex = index),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const CircleAvatar(
                      radius: 28,
                      backgroundColor: Color(0xFFE8F5E9),
                      child: Icon(Icons.person, color: Color(0xFF0F5132)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            athlete.name,
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Text(
                            '${athlete.sport} • ${athlete.district}',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '#${athlete.rank}',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0F5132),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Row(
                  children: [
                    Expanded(child: _stat('Current Best', athlete.metric)),
                    Expanded(child: _stat('Status', athlete.status)),
                  ],
                ),
                const SizedBox(height: 18),
                const Text(
                  'Performance Trend',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 210,
                  child: LineChart(
                    LineChartData(
                      gridData: const FlGridData(show: true),
                      borderData: FlBorderData(show: false),
                      minX: 0,
                      maxX: (athlete.performanceValues.length - 1).toDouble(),
                      minY:
                          athlete.performanceValues.reduce(
                            (a, b) => a < b ? a : b,
                          ) -
                          1,
                      maxY:
                          athlete.performanceValues.reduce(
                            (a, b) => a > b ? a : b,
                          ) +
                          1,
                      titlesData: FlTitlesData(
                        topTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        rightTitles: const AxisTitles(
                          sideTitles: SideTitles(showTitles: false),
                        ),
                        leftTitles: const AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            reservedSize: 42,
                          ),
                        ),
                        bottomTitles: AxisTitles(
                          sideTitles: SideTitles(
                            showTitles: true,
                            getTitlesWidget: (value, meta) {
                              final index = value.toInt();
                              if (index < 0 ||
                                  index >= athlete.performanceDates.length) {
                                return const SizedBox.shrink();
                              }
                              return Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  _formatDate(athlete.performanceDates[index]),
                                  style: const TextStyle(fontSize: 10),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                      lineBarsData: [
                        LineChartBarData(
                          spots: List.generate(
                            athlete.performanceValues.length,
                            (index) => FlSpot(
                              index.toDouble(),
                              athlete.performanceValues[index],
                            ),
                          ),
                          isCurved: true,
                          barWidth: 3,
                          dotData: const FlDotData(show: true),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                const Text(
                  'Competition History',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                _history(
                  'SAI Athletics Selection Trial',
                  '30 Aug 2026',
                  athlete.name == 'Bishal Boro' ? 'Qualified' : 'Registered',
                ),
                _history(
                  'District Athletics Meet',
                  '18 Aug 2026',
                  athlete.name == 'Bishal Boro' ? '1st' : 'Participated',
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  static Widget _stat(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F9FA),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(fontSize: 10, color: Colors.grey),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  static Widget _history(String title, String date, String result) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        dense: true,
        leading: const Icon(Icons.emoji_events, color: Color(0xFF0F5132)),
        title: Text(title),
        subtitle: Text(date),
        trailing: Text(
          result,
          style: const TextStyle(
            fontWeight: FontWeight.bold,
            color: Color(0xFF0F5132),
          ),
        ),
      ),
    );
  }

  static String _formatDate(String value) {
    final date = DateTime.tryParse(value);
    if (date == null) return value;
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${date.day} ${months[date.month - 1]}';
  }
}

class CoachesNetworkTab extends StatelessWidget {
  const CoachesNetworkTab({super.key});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'Coaches & Talent Selectors Network',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        _personCard(
          'Coach Devajit Saikia',
          'Senior Athletics Selector • SAI Guwahati',
        ),
        _personCard('Coach Nabaneeta Gogoi', 'District Coordinator • Kamrup'),
        _personCard(
          'Coach Manoranjan Bezbaruah',
          'District Sports Officer • Kamrup Rural',
        ),
      ],
    );
  }

  static Widget _personCard(String name, String subtitle) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      child: ListTile(
        leading: const CircleAvatar(
          backgroundColor: Color(0xFF0F5132),
          child: Icon(Icons.person, color: Colors.white),
        ),
        title: Text(name, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: const Icon(
          Icons.chat_bubble_outline,
          color: Color(0xFF0F5132),
        ),
      ),
    );
  }
}

class CoachAccountTab extends StatelessWidget {
  final String coachName;

  const CoachAccountTab({super.key, required this.coachName});

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: Color(0xFF0F5132),
                  child: Icon(Icons.person, size: 40, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  coachName,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Coach / Recruiter',
                  style: TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                const Chip(
                  label: Text('Assam Sports Authority • Coach Desk'),
                  backgroundColor: Color(0xFFE8F5E9),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: const [
              ListTile(
                leading: Icon(Icons.groups, color: Color(0xFF0F5132)),
                title: Text('Athletes Under Coach'),
                trailing: Text(
                  '3',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              Divider(height: 1),
              ListTile(
                leading: Icon(Icons.location_on, color: Color(0xFF0F5132)),
                title: Text('Primary Area'),
                trailing: Text('Assam'),
              ),
              Divider(height: 1),
              ListTile(
                leading: Icon(Icons.verified, color: Color(0xFF0F5132)),
                title: Text('Account Status'),
                trailing: Text('Verified'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
