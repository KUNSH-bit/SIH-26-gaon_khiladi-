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

class GaonKhiladiApp extends StatelessWidget {
  const GaonKhiladiApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GaonKhiladi',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFF0F5132),
        scaffoldBackgroundColor: const Color(0xFFF8F9FA),
        useMaterial3: true,
      ),
      home: const OnboardingScreen(),
    );
  }
}

// ==========================================
// 1. ONBOARDING SCREEN (Role-Based Routing)
// ==========================================
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _currentStep = 0;
  String? _selectedRole = 'athlete'; // 'athlete' or 'coach'
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final List<String> _selectedSports = ['100m Sprint'];

  void _nextStep() async {
    if (_currentStep < 3) {
      setState(() => _currentStep++);
    } else {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool('isFirstLaunch', false);
      await prefs.setString('userRole', _selectedRole ?? 'athlete');

      if (!mounted) return;

      if (_selectedRole == 'coach') {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => CoachNavigationScreen(
              coachName: _nameController.text.isNotEmpty
                  ? _nameController.text
                  : "Coach Pranab Sarma",
            ),
          ),
        );
      } else {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (context) => MainNavigationScreen(
              initialName: _nameController.text.isNotEmpty
                  ? _nameController.text
                  : "Rahul Kalita",
              initialSports: _selectedSports,
              initialHeight: _heightController.text.isNotEmpty
                  ? _heightController.text
                  : "172 cm",
              initialWeight: _weightController.text.isNotEmpty
                  ? _weightController.text
                  : "65 kg",
            ),
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Setup Your Profile'),
        backgroundColor: const Color(0xFF0F5132),
        foregroundColor: Colors.white,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Expanded(
              child: IndexedStack(
                index: _currentStep,
                children: [
                  // Step 0: Role Selection
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Select Your Role',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      RadioListTile<String>(
                        title: const Text('Athlete / Player'),
                        subtitle: const Text(
                          'Submit records, join trials & camps',
                        ),
                        value: 'athlete',
                        groupValue: _selectedRole,
                        onChanged: (val) => setState(() => _selectedRole = val),
                      ),
                      RadioListTile<String>(
                        title: const Text('Coach / Selector'),
                        subtitle: const Text(
                          'Monitor trainees, review video & filter codes',
                        ),
                        value: 'coach',
                        groupValue: _selectedRole,
                        onChanged: (val) => setState(() => _selectedRole = val),
                      ),
                    ],
                  ),

                  // Step 1: Personal Details
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Personal Information',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),

                  // Step 2: Biometrics
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Biometric Details',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _heightController,
                        decoration: const InputDecoration(
                          labelText: 'Height (cm)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 12),
                      TextField(
                        controller: _weightController,
                        decoration: const InputDecoration(
                          labelText: 'Weight (kg)',
                          border: OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),

                  // Step 3: Confirmation
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.check_circle_outline,
                        size: 80,
                        color: Color(0xFF0F5132),
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Profile Setup Complete!',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text('Proceeding as ${_selectedRole?.toUpperCase()}'),
                    ],
                  ),
                ],
              ),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F5132),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 48),
              ),
              onPressed: _nextStep,
              child: Text(_currentStep == 3 ? 'Get Started' : 'Continue'),
            ),
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 2. COACH NAVIGATION SHELL & TABS
// ==========================================
class CoachNavigationScreen extends StatefulWidget {
  final String coachName;

  const CoachNavigationScreen({
    super.key,
    this.coachName = "Coach Pranab Sarma",
  });

  @override
  State<CoachNavigationScreen> createState() => _CoachNavigationScreenState();
}

class _CoachNavigationScreenState extends State<CoachNavigationScreen> {
  int _currentIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> tabs = [
      CoachAthletesTab(coachName: widget.coachName),
      const CoachDirectoryTab(),
      const CoachesGatedTab(isSubscribed: true, onUpgrade: _doNothing),
      ProfileSettingsTab(
        athleteName: widget.coachName,
        athleteSport: "SAI Coach / Selector",
        athleteDistrict: "Kamrup Metropolitan",
        athleteHeight: "180 cm",
        athleteWeight: "78 kg",
        isSubscribed: true,
        onUpdateProfile: (name, district) {},
        onUpdateBiometrics: (h, w) {},
        onEditProfile: () {},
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
            icon: Icon(Icons.groups),
            label: 'My Athletes',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.filter_alt),
            label: 'Talent Directory',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.forum),
            label: 'Coaches Network',
          ),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Account'),
        ],
      ),
    );
  }

  static void _doNothing() {}
}

// --- Coach Tab 1: Coached Athletes & Performance ---
class CoachAthletesTab extends StatelessWidget {
  final String coachName;

  const CoachAthletesTab({super.key, required this.coachName});

  @override
  Widget build(BuildContext context) {
    final List<Map<String, String>> myAthletes = [
      {
        'name': 'Rahul Kalita',
        'district': 'Kamrup Rural',
        'sport': '100m Sprint',
        'metric': '11.88s',
        'status': 'Registered - Upcoming Aug 30 Trial',
        'rank': '9',
      },
      {
        'name': 'Bishal Boro',
        'district': 'Guwahati',
        'sport': '100m Sprint',
        'metric': '11.30s',
        'status': 'Qualified - SAI Camp',
        'rank': '1',
      },
      {
        'name': 'Manash Hazarika',
        'district': 'Nagaon',
        'sport': 'Vertical Jump',
        'metric': '58 cm',
        'status': 'Video Pending Review',
        'rank': '5',
      },
    ];

    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          color: const Color(0xFF0F5132),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16.0),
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
                        coachName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                      ),
                      const Text(
                        'Assigned Athletes: 3 Active Trainees',
                        style: TextStyle(color: Colors.white70, fontSize: 12),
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
          'Monitored Trainees & Performance Overview',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        ...myAthletes.map((athlete) {
          return Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.all(12.0),
              child: Column(
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE8F5E9),
                      child: Text(
                        '#${athlete['rank']}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF0F5132),
                        ),
                      ),
                    ),
                    title: Text(
                      athlete['name']!,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      '${athlete['sport']} • ${athlete['district']}',
                    ),
                    trailing: Text(
                      athlete['metric']!,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                        color: Color(0xFF0F5132),
                      ),
                    ),
                  ),
                  const Divider(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        athlete['status']!,
                        style: const TextStyle(
                          fontSize: 11,
                          color: Colors.orange,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      TextButton.icon(
                        onPressed: () =>
                            _showAthleteDetailModal(context, athlete),
                        icon: const Icon(
                          Icons.analytics,
                          size: 16,
                          color: Color(0xFF0F5132),
                        ),
                        label: const Text(
                          'View Performance Data',
                          style: TextStyle(
                            color: Color(0xFF0F5132),
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  void _showAthleteDetailModal(
    BuildContext context,
    Map<String, String> athlete,
  ) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${athlete['name']}\'s Trainee Overview',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text('District: ${athlete['district']}'),
            Text('Primary Discipline: ${athlete['sport']}'),
            Text('Current Best Metric: ${athlete['metric']}'),
            const SizedBox(height: 16),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F5132),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 44),
              ),
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Close Details'),
            ),
          ],
        ),
      ),
    );
  }
}

// --- Coach Tab 2: Talent Directory & Code Filtering ---
class CoachDirectoryTab extends StatefulWidget {
  const CoachDirectoryTab({super.key});

  @override
  State<CoachDirectoryTab> createState() => _CoachDirectoryTabState();
}

class _CoachDirectoryTabState extends State<CoachDirectoryTab> {
  String _selectedCodeFilter = 'All';
  final TextEditingController _searchController = TextEditingController();

  final List<Map<String, String>> _allAthletes = [
    {
      'name': 'Rahul Kalita',
      'code': 'ATH-100M',
      'district': 'Kamrup Rural',
      'metric': '11.88s',
    },
    {
      'name': 'Bishal Boro',
      'code': 'ATH-100M',
      'district': 'Guwahati',
      'metric': '11.30s',
    },
    {
      'name': 'Deepak Saikia',
      'code': 'ATH-VJUMP',
      'district': 'Silchar',
      'metric': '62 cm',
    },
    {
      'name': 'Rupam Das',
      'code': 'KBD-DEF',
      'district': 'Tezpur',
      'metric': '8 Tackle Pts',
    },
    {
      'name': 'Manash Hazarika',
      'code': 'TKD-CAD',
      'district': 'Nagaon',
      'metric': 'Cadet Gold',
    },
    {
      'name': 'Anurag Phukan',
      'code': 'ATH-100M',
      'district': 'Jorhat',
      'metric': '11.78s',
    },
  ];

  @override
  Widget build(BuildContext context) {
    final filtered = _allAthletes.where((a) {
      final matchesCode =
          _selectedCodeFilter == 'All' || a['code'] == _selectedCodeFilter;
      final matchesQuery =
          a['name']!.toLowerCase().contains(
            _searchController.text.toLowerCase(),
          ) ||
          a['district']!.toLowerCase().contains(
            _searchController.text.toLowerCase(),
          );
      return matchesCode && matchesQuery;
    }).toList();

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TextField(
            controller: _searchController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              hintText: 'Search by athlete name or district...',
              prefixIcon: const Icon(Icons.search, color: Color(0xFF0F5132)),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 12),
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: ['All', 'ATH-100M', 'ATH-VJUMP', 'KBD-DEF', 'TKD-CAD']
                  .map((code) {
                    final isSelected = _selectedCodeFilter == code;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8.0),
                      child: FilterChip(
                        label: Text(code),
                        selected: isSelected,
                        selectedColor: const Color(0xFF0F5132),
                        labelStyle: TextStyle(
                          color: isSelected ? Colors.white : Colors.black,
                        ),
                        onSelected: (selected) {
                          setState(() {
                            _selectedCodeFilter = selected ? code : 'All';
                          });
                        },
                      ),
                    );
                  })
                  .toList(),
            ),
          ),
          const SizedBox(height: 16),
          Expanded(
            child: filtered.isEmpty
                ? const Center(
                    child: Text('No athletes match the selected filter code.'),
                  )
                : ListView.builder(
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final item = filtered[index];
                      return Card(
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: const Color(0xFFE8F5E9),
                            child: Text(
                              item['code']!.split('-').last,
                              style: const TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF0F5132),
                              ),
                            ),
                          ),
                          title: Text(
                            item['name']!,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Text(
                            'Code: ${item['code']} • District: ${item['district']}',
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFFBEB),
                              border: Border.all(
                                color: const Color(0xFFFFB703),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              item['metric']!,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

// --- Coach Tab 3: Coaches Network ---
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
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        const Text(
          'Coaches & Talent Selectors Network',
          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 12),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF0F5132),
              child: Icon(Icons.person, color: Colors.white),
            ),
            title: const Text('Coach Devajit Saikia'),
            subtitle: const Text('Senior Athletics Selector • SAI Guwahati'),
            trailing: IconButton(
              icon: const Icon(
                Icons.chat_bubble_outline,
                color: Color(0xFF0F5132),
              ),
              onPressed: () {},
            ),
          ),
        ),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF0F5132),
              child: Icon(Icons.person, color: Colors.white),
            ),
            title: const Text('Coach Nabaneeta Gogoi'),
            subtitle: const Text('District Coordinator • Kamrup'),
            trailing: IconButton(
              icon: const Icon(
                Icons.chat_bubble_outline,
                color: Color(0xFF0F5132),
              ),
              onPressed: () {},
            ),
          ),
        ),
      ],
    );
  }
}

// --- Coach Tab 4: Account & Profile Settings ---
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

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16.0),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 36,
                  backgroundColor: Color(0xFF0F5132),
                  child: Icon(Icons.person, size: 40, color: Colors.white),
                ),
                const SizedBox(height: 12),
                Text(
                  athleteName,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(athleteSport, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 8),
                Chip(
                  label: Text('District: $athleteDistrict'),
                  backgroundColor: const Color(0xFFE8F5E9),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Card(
          child: Column(
            children: [
              ListTile(
                leading: const Icon(Icons.height),
                title: const Text('Height'),
                trailing: Text(
                  athleteHeight,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(height: 1),
              ListTile(
                leading: const Icon(Icons.fitness_center),
                title: const Text('Weight'),
                trailing: Text(
                  athleteWeight,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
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

    return await openDatabase(path, version: 1, onCreate: _createDB);
  }

  Future<void> _createDB(Database db, int version) async {
    await db.execute('''
      CREATE TABLE performance_metrics (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        metric_name TEXT NOT NULL,
        metric_value TEXT NOT NULL,
        target_value TEXT NOT NULL,
        progress REAL NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0
      )
    ''');

    // Seed Initial Local Benchmarks
    await db.insert('performance_metrics', {
      'metric_name': '100m Sprint',
      'metric_value': '11.88s',
      'target_value': 'SAI State Standard: 11.5s',
      'progress': 0.81,
      'is_synced': 1,
    });
    await db.insert('performance_metrics', {
      'metric_name': 'Vertical Jump',
      'metric_value': '55 cm',
      'target_value': 'SAI State Standard: 60 cm',
      'progress': 0.92,
      'is_synced': 1,
    });
    await db.insert('performance_metrics', {
      'metric_name': 'Endurance (1000m)',
      'metric_value': '3m 15s',
      'target_value': 'SAI State Standard: 3m 05s',
      'progress': 0.88,
      'is_synced': 1,
    });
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
    this.initialName = "Rahul Kalita",
    this.initialSports = const ["Athletics"],
    this.initialHeight = "175 cm",
    this.initialWeight = "68 kg",
  });

  @override
  State<MainNavigationScreen> createState() => _MainNavigationScreenState();
}

class _MainNavigationScreenState extends State<MainNavigationScreen> {
  int _currentIndex = 0;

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
      HomeOpportunitiesTab(athleteDistrict: _athleteDistrict),
      PerformanceLeaderboardTab(
        athleteName: _athleteName,
        athleteDistrict: _athleteDistrict,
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
        const SizedBox(height: 20),
        const Text(
          'Settings',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Card(
          child: Column(
            children: [
              _buildSettingsTile(
                context,
                icon: Icons.key,
                title: 'Account & Security',
                subtitle: 'SAI registration, Phone number, Verification',
                onTap: () => _openSubMenu(context, 'account'),
              ),
              const Divider(height: 1),
              _buildSettingsTile(
                context,
                icon: Icons.lock,
                title: 'Privacy & Video Visibility',
                subtitle: 'Control who can view your trial videos',
                onTap: () => _openSubMenu(context, 'privacy'),
              ),
              const Divider(height: 1),
              _buildSettingsTile(
                context,
                icon: Icons.data_saver_on,
                title: 'Data & Video Compression',
                subtitle: 'Low-bandwidth mode active for rural networks',
                onTap: () => _openSubMenu(context, 'data'),
              ),
              const Divider(height: 1),
              _buildSettingsTile(
                context,
                icon: Icons.notifications,
                title: 'Notifications & Alerts',
                subtitle: 'SMS alerts for local Guwahati trials',
                onTap: () => _openSubMenu(context, 'notifications'),
              ),
              const Divider(height: 1),
              _buildSettingsTile(
                context,
                icon: Icons.help_outline,
                title: 'Help & Coach Support',
                subtitle: 'FAQ, Contact District Sports Officer',
                onTap: () => _openSubMenu(context, 'help'),
              ),
              const Divider(height: 1),
              _buildSettingsTile(
                context,
                icon: Icons.refresh,
                title: 'Reset First Launch Flag',
                subtitle: 'Re-run onboarding flow',
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('isFirstLaunch');
                  if (!context.mounted) return;
                  Navigator.of(context).pushReplacement(
                    MaterialPageRoute(
                      builder: (context) => const OnboardingScreen(),
                    ),
                  );
                },
              ),
            ],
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
