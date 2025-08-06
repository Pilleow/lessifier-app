import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lessifier/models/addinstance.dart';
import 'package:lessifier/models/settings.dart';
import 'package:lessifier/theme.dart';
import 'package:lessifier/models/summary.dart';

// import your database helper
import 'controllers/database.dart';
import 'models/badhabitscreen.dart';
import 'constants/habit_constants.dart';

void main() => runApp(MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Habit Tracker',
      theme: appTheme,
      home: HomeScreen(),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late Future<List<Map<String, dynamic>>> _instancesFuture;

  @override
  void initState() {
    super.initState();
    _instancesFuture = _fetchInstances();
  }

  Future<List<Map<String, dynamic>>> _fetchInstances() async {
    final dbClient = await HabitDatabase().db;
    return dbClient.rawQuery('''
      SELECT hi.id,
             hi.habit_id,
             hi.timestamp,
             hi.note,
             bh.name AS habit_name,
             bh.icon AS habit_icon,
             bh.color AS habit_color
      FROM habit_instances hi
      JOIN bad_habits bh ON hi.habit_id = bh.id
      ORDER BY hi.timestamp DESC
      ''');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Lessifier'),
        actions: [
          IconButton(
            icon: Icon(Icons.settings),
            onPressed: () async {
              await Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => SettingsScreen()),
              );
              setState(() {
                _instancesFuture = _fetchInstances();
              });
            },
          ),
        ],
      ),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _instancesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          // 1) pull out your raw data
          final rawData = snapshot.data ?? [];

          // 2) if empty, show your placeholder
          if (rawData.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32.0),
                child: Text(
                  'You haven’t logged anything yet. Catch yourself in the act and press Add Slip when it happens.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          // 3) convert maps → HabitInstance list for the summary widget
          final habitInstances = rawData
              .map((row) => HabitInstance.fromMap(row))
              .toList();

          // 4) build list with summary at index 0
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: rawData.length + 1, // +1 for header
            itemBuilder: (context, index) {
              if (index == 0) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    SummaryWidget(
                      instances: habitInstances,
                      onDaySelected: (date) {
                        // optional: scroll to a particular day
                      },
                    ),

                    const SizedBox(height: 16),
                    Text(
                      'Recent slips',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                );
              }

              // your existing list‐item code, shifted by –1
              final row = rawData[index - 1];
              final instanceId = row['id'] as int;
              final ts = DateTime.parse(row['timestamp'] as String).toLocal();
              final formatted = DateFormat.yMMMd().add_Hm().format(ts);
              final note = (row['note'] as String).trim();
              final iconWidget = habitIconMap.containsKey(row["habit_icon"])
                  ? Icon(
                      habitIconMap[row["habit_icon"]],
                      color: row["habit_color"] != null
                          ? Color(
                              int.parse(
                                row["habit_color"]!.substring(1),
                                radix: 16,
                              ),
                            )
                          : null,
                    )
                  : Icon(Icons.flag_outlined);

              return Dismissible(
                key: ValueKey(instanceId),
                direction: DismissDirection.endToStart,
                background: Container(
                  color: Colors.red,
                  alignment: Alignment.centerRight,
                  padding: EdgeInsets.only(right: 20),
                  child: Icon(Icons.delete, color: Colors.white),
                ),
                confirmDismiss: (direction) async {
                  return await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: Text('Delete this entry?'),
                          content: Text(
                            'This will permanently remove the logged slip.',
                          ),
                          actions: [
                            TextButton(
                              child: Text('Cancel'),
                              onPressed: () => Navigator.of(ctx).pop(false),
                            ),
                            ElevatedButton(
                              child: Text('Delete'),
                              onPressed: () => Navigator.of(ctx).pop(true),
                            ),
                          ],
                        ),
                      ) ==
                      true;
                },
                onDismissed: (direction) async {
                  await HabitDatabase().deleteInstance(instanceId);
                  setState(() {
                    _instancesFuture = _fetchInstances();
                  });
                },
                child: ListTile(
                  leading: iconWidget,
                  title: Text(note),
                  subtitle: Text("${row['habit_name']} on $formatted"),
                ),
              );
            },
          );
        },
      ),
      bottomNavigationBar: Container(
        color: Color(0xFF6C584C),
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  flex: 9,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final didAdd = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (_) => AddInstanceScreen()),
                      );
                      if (didAdd == true) {
                        setState(() {
                          _instancesFuture = _fetchInstances();
                        });
                      }
                    },
                    icon: Icon(Icons.add),
                    label: Text('Add Slip'),
                  ),
                ),

                SizedBox(width: 12),

                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final didChange = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(builder: (_) => BadHabitsScreen()),
                      );
                      if (didChange == true) {
                        setState(() {
                          _instancesFuture = _fetchInstances();
                        });
                      }
                    },
                    icon: Icon(Icons.list_alt),
                    label: Text(''),
                    style: ElevatedButton.styleFrom(
                      padding: EdgeInsets.fromLTRB(8, 14, 0, 14),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
