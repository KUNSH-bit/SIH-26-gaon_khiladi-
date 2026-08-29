import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart' as path_helper;
import 'package:fl_chart/fl_chart.dart';

// --- Local SQLite Helper ---
class PerformanceDatabase {
  static Database? _db;

  static Future<Database> get database async {
    if (_db != null) return _db!;
    _db = await _initDB();
    return _db!;
  }

  static Future<Database> _initDB() async {
    String dbPath = await getDatabasesPath();
    String path = path_helper.join(dbPath, 'performance_data.db');
    return await openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE metrics (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            sportMetric TEXT,
            score REAL,
            date TEXT
          )
        ''');
        // Initial Mock Data insertion
        await db.insert('metrics', {
          'sportMetric': '100m Sprint',
          'score': 12.2,
          'date': '2026-01-10',
        });
        await db.insert('metrics', {
          'sportMetric': '100m Sprint',
          'score': 12.0,
          'date': '2026-02-01',
        });
        await db.insert('metrics', {
          'sportMetric': '100m Sprint',
          'score': 11.88,
          'date': '2026-02-20',
        });
        await db.insert('metrics', {
          'sportMetric': 'Vertical Jump',
          'score': 52.0,
          'date': '2026-01-15',
        });
        await db.insert('metrics', {
          'sportMetric': 'Vertical Jump',
          'score': 58.0,
          'date': '2026-02-18',
        });
      },
    );
  }

  static Future<List<Map<String, dynamic>>> getMetricHistory(
    String metric,
  ) async {
    final db = await database;
    return await db.query(
      'metrics',
      where: 'sportMetric = ?',
      whereArgs: [metric],
      orderBy: 'id ASC',
    );
  }

  static Future<int> insertMetric(String metric, double score) async {
    final db = await database;
    return await db.insert('metrics', {
      'sportMetric': metric,
      'score': score,
      'date': DateTime.now().toIso8601String().split('T').first,
    });
  }
}

class PerformanceLeaderboardTab extends StatefulWidget {
  final String athleteName;
  final String athleteDistrict;

  const PerformanceLeaderboardTab({
    super.key,
    required this.athleteName,
    required this.athleteDistrict,
  });

  @override
  State<PerformanceLeaderboardTab> createState() =>
      _PerformanceLeaderboardTabState();
}

class _PerformanceLeaderboardTabState extends State<PerformanceLeaderboardTab> {
  String _selectedGraphMetric = '100m Sprint';
  List<FlSpot> _chartData = [];

  @override
  void initState() {
    super.initState();
    _loadMetricGraphData();
  }

  Future<void> _loadMetricGraphData() async {
    final data = await PerformanceDatabase.getMetricHistory(
      _selectedGraphMetric,
    );
    setState(() {
      _chartData = data.asMap().entries.map((entry) {
        return FlSpot(
          entry.key.toDouble(),
          (entry.value['score'] as num).toDouble(),
        );
      }).toList();
    });
  }

  void _showAddDataDialog(BuildContext context) {
    String selectedMetric = '100m Sprint';
    final TextEditingController scoreController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Add Performance Entry'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: selectedMetric,
              decoration: const InputDecoration(labelText: 'Select Test'),
              items: [
                '100m Sprint',
                'Vertical Jump',
                'Endurance (1000m)',
              ].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (val) {
                if (val != null) selectedMetric = val;
              },
            ),
            TextField(
              controller: scoreController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: const InputDecoration(
                labelText: 'Score / Time (e.g. 11.75)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F5132),
            ),
            onPressed: () async {
              double? parsedScore = double.tryParse(scoreController.text);
              if (parsedScore != null) {
                await PerformanceDatabase.insertMetric(
                  selectedMetric,
                  parsedScore,
                );
                Navigator.pop(ctx);
                _loadMetricGraphData();
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Metric saved to SQLite DB successfully!'),
                  ),
                );
              }
            },
            child: const Text(
              'Save Data',
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  void _showVideoUploadDialog(BuildContext context) {
    String selectedMetric = '100m Sprint';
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
                    items:
                        [
                              '100m Sprint',
                              'Vertical Jump',
                              'Endurance (1000m)',
                              'Agility Drill',
                            ]
                            .map(
                              (e) => DropdownMenuItem(value: e, child: Text(e)),
                            )
                            .toList(),
                    onChanged: (val) {
                      if (val != null)
                        setStateModal(() => selectedMetric = val);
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
                              'Captured 100m Sprint clip. Compressed to 4.2 MB for rural network upload.',
                            );
                          },
                          icon: const Icon(Icons.videocam),
                          label: const Text('Record'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: ElevatedButton.icon(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF0F5132),
                            foregroundColor: Colors.white,
                          ),
                          onPressed: () {
                            Navigator.pop(context);
                            _showSuccessDialog(
                              context,
                              'Video Selected',
                              'Selected sprint_trial_v1.mp4. Uploading to SAI Guwahati verification server...',
                            );
                          },
                          icon: const Icon(Icons.folder_open),
                          label: const Text('Browse File'),
                        ),
                      ),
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

  void _showSuccessDialog(BuildContext context, String title, String desc) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Text(desc),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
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
                  const Text(
                    'Full Assam State Leaderboard',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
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
                  children: [
                    _buildLeaderboardTile(
                      context,
                      1,
                      'Bishal Boro',
                      'Guwahati',
                      '11.3s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      2,
                      'Rahul Gogoi',
                      'Dibrugarh',
                      '11.5s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      3,
                      'Deepak Saikia',
                      'Silchar',
                      '11.7s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      4,
                      'Rupam Das',
                      'Tezpur',
                      '11.72s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      5,
                      'Manash Hazarika',
                      'Nagaon',
                      '11.75s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      6,
                      'Anurag Phukan',
                      'Jorhat',
                      '11.78s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      7,
                      'Pranjal Baruah',
                      'Golaghat',
                      '11.82s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      8,
                      'Nilav Kalita',
                      'Barpeta',
                      '11.84s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      9,
                      '${widget.athleteName} (You)',
                      widget.athleteDistrict,
                      '11.88s',
                      isUser: true,
                    ),
                    _buildLeaderboardTile(
                      context,
                      10,
                      'Biju Chetia',
                      'Tinsukia',
                      '11.90s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      11,
                      'Kangkan Sarma',
                      'Darrang',
                      '11.94s',
                    ),
                    _buildLeaderboardTile(
                      context,
                      12,
                      'Jyoti Kumar',
                      'Bongaigaon',
                      '11.98s',
                    ),
                  ],
                ),
              ),
            ],
          ),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'SAI Benchmark Metrics',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0F5132),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                      ),
                      onPressed: () => _showAddDataDialog(context),
                      icon: const Icon(Icons.add, size: 16),
                      label: const Text(
                        'Add Entry',
                        style: TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
                const Divider(),
                _buildMetricRow(
                  '100m Sprint',
                  '11.88s',
                  'SAI State Standard: 11.5s',
                  0.81,
                ),
                _buildMetricRow(
                  'Vertical Jump',
                  '58 cm',
                  'SAI State Standard: 60 cm',
                  0.92,
                ),
                _buildMetricRow(
                  'Endurance (1000m)',
                  '3m 12s',
                  'SAI State Standard: 3m 05s',
                  0.88,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        // Progress Line Chart Card
        Card(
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
                      'Improvement Graph',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    DropdownButton<String>(
                      value: _selectedGraphMetric,
                      onChanged: (String? val) {
                        if (val != null) {
                          setState(() {
                            _selectedGraphMetric = val;
                          });
                          _loadMetricGraphData();
                        }
                      },
                      items:
                          ['100m Sprint', 'Vertical Jump', 'Endurance (1000m)']
                              .map(
                                (m) => DropdownMenuItem(
                                  value: m,
                                  child: Text(
                                    m,
                                    style: const TextStyle(fontSize: 12),
                                  ),
                                ),
                              )
                              .toList(),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                SizedBox(
                  height: 150,
                  child: _chartData.isEmpty
                      ? const Center(
                          child: Text('No historical data available'),
                        )
                      : LineChart(
                          LineChartData(
                            gridData: const FlGridData(show: true),
                            titlesData: const FlTitlesData(
                              rightTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                              topTitles: AxisTitles(
                                sideTitles: SideTitles(showTitles: false),
                              ),
                            ),
                            borderData: FlBorderData(show: true),
                            lineBarsData: [
                              LineChartBarData(
                                spots: _chartData,
                                isCurved: true,
                                color: const Color(0xFF0F5132),
                                barWidth: 3,
                                dotData: const FlDotData(show: true),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ),
        ),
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
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: const [
            Text(
              'Assam Leaderboard (Athletics)',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            Text('U-17 Boys', style: TextStyle(color: Colors.grey)),
          ],
        ),
        const SizedBox(height: 12),
        _buildLeaderboardTile(context, 1, 'Bishal Boro', 'Guwahati', '11.30s'),
        _buildLeaderboardTile(context, 2, 'Rahul Gogoi', 'Dibrugarh', '11.50s'),
        _buildLeaderboardTile(context, 3, 'Deepak Saikia', 'Silchar', '11.70s'),
        _buildLeaderboardTile(context, 4, 'Rupam Das', 'Tezpur', '11.72s'),
        _buildLeaderboardTile(
          context,
          5,
          'Manash Hazarika',
          'Nagaon',
          '11.75s',
        ),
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
        _buildLeaderboardTile(context, 8, 'Nilav Kalita', 'Barpeta', '11.84s'),
        _buildLeaderboardTile(
          context,
          9,
          '${widget.athleteName} (You)',
          widget.athleteDistrict,
          '11.88s',
          isUser: true,
        ),
        _buildLeaderboardTile(context, 10, 'Biju Chetia', 'Tinsukia', '11.90s'),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF0F5132),
            side: const BorderSide(color: Color(0xFF0F5132)),
            minimumSize: const Size(double.infinity, 44),
          ),
          onPressed: () => _showFullLeaderboardModal(context),
          icon: const Icon(Icons.format_list_bulleted),
          label: const Text(
            'View Entire Assam Leaderboard',
            style: TextStyle(fontWeight: FontWeight.bold),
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
          LinearProgressIndicator(
            value: pct,
            color: const Color(0xFF0F5132),
            backgroundColor: Colors.grey[300],
          ),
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
    bool isOfflineSelected = rank <= 5;
    Color? medalColor;

    if (rank == 1) {
      medalColor = const Color(0xFFFFD700);
    } else if (rank == 2) {
      medalColor = const Color(0xFFC0C0C0);
    } else if (rank == 3) {
      medalColor = const Color(0xFFCD7F32);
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
                      Text('Watch Video Clip'),
                    ],
                  ),
                ),
                const PopupMenuItem<String>(
                  value: 'profile',
                  child: Row(
                    children: [
                      Icon(Icons.person_outline, size: 18),
                      SizedBox(width: 8),
                      Text('View Details'),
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
