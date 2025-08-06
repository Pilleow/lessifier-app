import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sqflite/sqflite.dart';

import '../controllers/database.dart';
import '../constants/habit_constants.dart';

class HabitWithSummary {
  final BadHabit habit;
  final int totalSlips;
  final int recentSlips; // slips in last 7 days
  final int previousSlips; // slips in 7–14 days ago
  final String notes;

  HabitWithSummary({
    required this.habit,
    required this.totalSlips,
    required this.recentSlips,
    required this.previousSlips,
    required this.notes,
  });
}

class BadHabitsScreen extends StatefulWidget {
  const BadHabitsScreen({Key? key}) : super(key: key);

  @override
  _BadHabitsScreenState createState() => _BadHabitsScreenState();
}

class _BadHabitsScreenState extends State<BadHabitsScreen> {
  late Future<List<HabitWithSummary>> _habitsFuture;
  final _nameController = TextEditingController();
  String? _selectedIconKey;
  Color? _selectedColor;

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  void _loadHabits() {
    _habitsFuture = _fetchHabitsWithSummary();
  }

  Future<List<HabitWithSummary>> _fetchHabitsWithSummary() async {
    final dbClient = await HabitDatabase().db;
    final today = DateTime.now();
    final startOfToday = DateTime(today.year, today.month, today.day);
    final day7Ago = startOfToday.subtract(Duration(days: 7));
    final day14Ago = startOfToday.subtract(Duration(days: 14));

    final habitMaps = await dbClient.query(
      'bad_habits',
      orderBy: 'created_at DESC',
    );

    List<HabitWithSummary> summaryList = [];
    for (var h in habitMaps) {
      final habit = BadHabit.fromMap(h);
      final id = habit.id!;

      // total slips
      final totRes = await dbClient.rawQuery(
        'SELECT COUNT(*) AS cnt FROM habit_instances WHERE habit_id = ?',
        [id],
      );
      final totalSlips = Sqflite.firstIntValue(totRes) ?? 0;

      // recent slips (last 7 days)
      final recRes = await dbClient.rawQuery(
        'SELECT COUNT(*) AS cnt FROM habit_instances WHERE habit_id = ? AND date(timestamp) >= ?',
        [id, DateFormat('yyyy-MM-dd').format(day7Ago)],
      );
      final recentSlips = Sqflite.firstIntValue(recRes) ?? 0;

      // previous slips (7–14 days ago)
      final prevRes = await dbClient.rawQuery(
        '''
        SELECT COUNT(*) AS cnt
        FROM habit_instances
        WHERE habit_id = ?
          AND date(timestamp) >= ?
          AND date(timestamp) < ?
        ''',
        [
          id,
          DateFormat('yyyy-MM-dd').format(day14Ago),
          DateFormat('yyyy-MM-dd').format(day7Ago),
        ],
      );
      final previousSlips = Sqflite.firstIntValue(prevRes) ?? 0;

      summaryList.add(
        HabitWithSummary(
          habit: habit,
          totalSlips: totalSlips,
          recentSlips: recentSlips,
          previousSlips: previousSlips,
          notes: habit.notes != null ? habit.notes! : "",
        ),
      );
    }
    return summaryList;
  }

  Future<void> _showAddHabitDialog() async {
    _nameController.clear();
    _selectedIconKey = null;
    _selectedColor = null;
    final added = await showDialog<bool>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) {
          final maxHeight = MediaQuery.of(context).size.height * 0.6;
          return AlertDialog(
            insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            content: Container(
              width: double.maxFinite,
              constraints: BoxConstraints(maxHeight: maxHeight),
              child: Column(
                children: [
                  Text(
                    'Add new habit to break',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 16),
                  Expanded(
                    child: Scrollbar(
                      thumbVisibility: true,
                      child: GridView.builder(
                        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 4,
                          crossAxisSpacing: 12,
                          mainAxisSpacing: 12,
                        ),
                        itemCount: habitIconMap.length,
                        itemBuilder: (ctx, idx) {
                          final entry = habitIconMap.entries.elementAt(idx);
                          final key = entry.key;
                          final iconData = entry.value;
                          final isSel = _selectedIconKey == key;
                          return GestureDetector(
                            onTap: () => setState(() => _selectedIconKey = key),
                            child: Container(
                              padding: EdgeInsets.all(6),
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: isSel
                                      ? Theme.of(context).colorScheme.primary
                                      : Colors.transparent,
                                  width: 2,
                                ),
                              ),
                              child: Icon(
                                iconData,
                                size: 32,
                                color: isSel
                                    ? Theme.of(context).colorScheme.primary
                                    : null,
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  SizedBox(height: 16),
                  Wrap(
                    spacing: 12,
                    children: presetColors.map((c) {
                      final isSel = _selectedColor == c;
                      return GestureDetector(
                        onTap: () => setState(() => _selectedColor = c),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: c,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: isSel ? c : Colors.transparent,
                              width: 5,
                              strokeAlign: BorderSide.strokeAlignOutside,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  SizedBox(height: 16),
                  TextField(
                    controller: _nameController,
                    autofocus: true,
                    decoration: InputDecoration(
                      labelText: 'Habit name',
                      hintText: 'e.g. Bite Nails',
                      border: OutlineInputBorder(),
                    ),
                    onChanged: (_) => setState(() {}),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(false),
                child: Text('Cancel'),
              ),
              ElevatedButton(
                onPressed:
                    (_nameController.text.trim().isEmpty ||
                        _selectedIconKey == null ||
                        _selectedColor == null)
                    ? null
                    : () async {
                        await HabitDatabase().insertHabit(
                          BadHabit(
                            name: _nameController.text.trim(),
                            icon: _selectedIconKey!,
                            color:
                                '#${_selectedColor!.value.toRadixString(16).padLeft(8, '0')}',
                          ),
                        );
                        Navigator.of(context).pop(true);
                      },
                child: Text('Add'),
              ),
            ],
          );
        },
      ),
    );

    if (added == true) setState(_loadHabits);
  }

  Future<void> _showEditNotesDialog(HabitWithSummary summary) async {
    final notesController = TextEditingController(
      text: summary.habit.notes ?? '',
    );
    _selectedColor = summary.habit.color != null
        ? Color(int.parse(summary.habit.color!.substring(1), radix: 16))
        : null;

    final saved = await showDialog<bool>(
      context: context,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              title: Text('Edit "${summary.habit.name}"'),
              insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              content: Container(
                width: double.maxFinite,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: notesController,
                      maxLines: 4,
                      decoration: InputDecoration(
                        labelText: 'Notes',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      children: presetColors.map((c) {
                        final isSel = _selectedColor == c;
                        return GestureDetector(
                          onTap: () => dialogSetState(() => _selectedColor = c),
                          child: Container(
                            width: 30,
                            height: 30,
                            decoration: BoxDecoration(
                              color: c,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: isSel ? c : Colors.transparent,
                                width: 5,
                                strokeAlign: BorderSide.strokeAlignOutside,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(context).pop(false),
                  child: Text('Cancel'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    await HabitDatabase().updateHabitNotes(
                      summary.habit.id!,
                      notesController.text.trim(),
                      '#${_selectedColor!.value.toRadixString(16).padLeft(8, '0')}',
                    );
                    Navigator.of(context).pop(true);
                  },
                  child: Text('Save'),
                ),
              ],
            );
          },
        );
      },
    );

    if (saved == true) setState(_loadHabits);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Manage Bad Habits')),
      body: Column(
        children: [
          Expanded(
            child: FutureBuilder<List<HabitWithSummary>>(
              future: _habitsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting)
                  return Center(child: CircularProgressIndicator());
                if (snapshot.hasError)
                  return Center(child: Text('Error: ${snapshot.error}'));

                final habits = snapshot.data!;
                if (habits.isEmpty) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 32.0),
                      child: Text(
                        'Every journey begins with a single step.\nTap + to start tracking your first habit!',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(16),
                  itemCount: habits.length,
                  separatorBuilder: (_, __) => Divider(height: 1),
                  itemBuilder: (context, index) {
                    final summary = habits[index];
                    final diff = summary.recentSlips - summary.previousSlips;
                    final diffIcon = diff <= 0
                        ? Icon(
                            Icons.check_circle,
                            color: Colors.green,
                            size: 16,
                          )
                        : Icon(Icons.error, color: Colors.red, size: 16);

                    return Card(
                      elevation: 2,
                      child: Column(
                        children: [
                          Row(
                            children: [
                              SizedBox(width: 16),
                              summary.habit.icon != null &&
                                      habitIconMap.containsKey(
                                        summary.habit.icon,
                                      )
                                  ? Icon(
                                      habitIconMap[summary.habit.icon],
                                      color: summary.habit.color != null
                                          ? Color(
                                              int.parse(
                                                summary.habit.color!.substring(
                                                  1,
                                                ),
                                                radix: 16,
                                              ),
                                            )
                                          : null,
                                    )
                                  : Icon(Icons.flag_outlined),
                              SizedBox(width: 16),
                              Text(
                                summary.habit.name,
                                style: TextStyle(fontWeight: FontWeight.bold),
                              ),
                              Spacer(),
                              IconButton(
                                icon: Icon(Icons.edit, color: Colors.grey[600]),
                                onPressed: () => _showEditNotesDialog(summary),
                              ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete,
                                  color: Colors.grey[600],
                                ),
                                onPressed: () async {
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      title: Text(
                                        'Delete "${summary.habit.name}"?',
                                      ),
                                      content: Text(
                                        'All slips of this habit will be permanently deleted.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(false),
                                          child: Text('Cancel'),
                                        ),
                                        ElevatedButton(
                                          onPressed: () =>
                                              Navigator.of(ctx).pop(true),
                                          child: Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true) {
                                    await HabitDatabase().deleteHabit(
                                      summary.habit.id!,
                                    );
                                    setState(_loadHabits);
                                  }
                                },
                              ),
                            ],
                          ),
                          Padding(
                            padding: const EdgeInsets.only(bottom: 12.0),
                            child: Row(
                              children: [
                                SizedBox(width: 18),
                                Text(
                                  'Total slips: ${summary.totalSlips}',
                                  style: TextStyle(color: Colors.grey),
                                ),
                                Spacer(),
                                Text(
                                  'Last 7d: ${summary.recentSlips}',
                                  style: TextStyle(color: Colors.grey),
                                ),
                                Spacer(),
                                Text(
                                  'Prev 7d: ${summary.previousSlips}',
                                  style: TextStyle(color: Colors.grey),
                                ),
                                Spacer(),
                                diffIcon,
                                SizedBox(width: 4),
                                Text(
                                  '${diff.abs()}',
                                  style: TextStyle(fontWeight: FontWeight.bold),
                                ),
                                SizedBox(width: 18),
                              ],
                            ),
                          ),
                          if (summary.notes != "")
                            Padding(
                              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                              child: Container(
                                width: double.infinity,
                                child: Text(
                                  summary.notes,
                                  textAlign: TextAlign.left,
                                  style: TextStyle(
                                    fontFamily: "Caveat",
                                    height: 0.9,
                                    fontSize: 20,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    );
                  },
                );
              },
            ),
          ),
          Container(
            color: Color(0xFF6C584C),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: ElevatedButton.icon(
                  onPressed: _showAddHabitDialog,
                  icon: Icon(Icons.add),
                  label: Text('Add Habit'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: Size.fromHeight(48),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }
}
