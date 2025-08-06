// lib/screens/bad_habits_screen.dart

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../controllers/database.dart';
import '../constants/habit_constants.dart';

class BadHabitsScreen extends StatefulWidget {
  @override
  _BadHabitsScreenState createState() => _BadHabitsScreenState();
}

class _BadHabitsScreenState extends State<BadHabitsScreen> {
  late Future<List<BadHabit>> _habitsFuture;
  final _nameController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  void _loadHabits() {
    _habitsFuture = HabitDatabase().getAllHabits();
  }

  Future<void> _showAddHabitDialog() async {
    _nameController.clear();
    String? selectedIconKey;
    Color? selectedColor;

    final added = await showDialog<bool>(
      context: context,
      builder: (context) {
        // Wrap the whole thing in StatefulBuilder so we can setState() inside
        return StatefulBuilder(
          builder: (context, setState) {
            // cap dialog height to 60% of screen
            final maxDialogHeight = MediaQuery.of(context).size.height * 0.6;

            return AlertDialog(
              insetPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              content: Container(
                width: double.maxFinite,
                constraints: BoxConstraints(maxHeight: maxDialogHeight),
                child: Column(
                  children: [
                    // ── Header ──
                    Text(
                      'Add new habit to break',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    SizedBox(height: 16),

                    // ── Scrollable grid that fills remaining space ──
                    Expanded(
                      child: Scrollbar(
                        thumbVisibility: true,
                        child: GridView.builder(
                          gridDelegate:
                              SliverGridDelegateWithFixedCrossAxisCount(
                                crossAxisCount: 4,
                                crossAxisSpacing: 12,
                                mainAxisSpacing: 12,
                              ),
                          itemCount: habitIconMap.length,
                          itemBuilder: (ctx, idx) {
                            final entry = habitIconMap.entries.elementAt(idx);
                            final key = entry.key;
                            final iconData = entry.value;
                            final isSelected = selectedIconKey == key;
                            return GestureDetector(
                              onTap: () =>
                                  setState(() => selectedIconKey = key),
                              child: Container(
                                padding: EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: isSelected
                                        ? Theme.of(context).colorScheme.primary
                                        : Colors.transparent,
                                    width: 2,
                                  ),
                                ),
                                child: Icon(
                                  iconData,
                                  size: 32,
                                  color: isSelected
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
                        final isSel = selectedColor == c;
                        return GestureDetector(
                          onTap: () => setState(() => selectedColor = c),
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
                      onChanged: (_) => setState(() {}), // re-enable button
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  child: Text('Cancel'),
                  onPressed: () => Navigator.of(context).pop(false),
                ),
                ElevatedButton(
                  child: Text('Add'),
                  onPressed:
                      (_nameController.text.trim().isEmpty ||
                          selectedIconKey == null ||
                          selectedColor == null)
                      ? null
                      : () async {
                          await HabitDatabase().insertHabit(
                            BadHabit(
                              name: _nameController.text.trim(),
                              icon: selectedIconKey!,
                              color:
                                  '#${selectedColor!.value.toRadixString(16).padLeft(8, '0')}',
                            ),
                          );
                          Navigator.of(context).pop(true);
                        },
                ),
              ],
            );
          },
        );
      },
    );

    if (added == true) setState(_loadHabits);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Manage Bad Habits')),
      body: Column(
        children: [
          // ▶️ Constrain the list to the remaining space
          Expanded(
            child: FutureBuilder<List<BadHabit>>(
              future: _habitsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return Center(child: CircularProgressIndicator());
                }
                if (snapshot.hasError) {
                  return Center(child: Text('Failed to load habits'));
                }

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
                  itemCount: habits.length,
                  separatorBuilder: (_, __) => Divider(height: 1),
                  itemBuilder: (context, i) {
                    final habit = habits[i];
                    final created = DateFormat.yMMMd().add_Hm().format(
                      habit.createdAt.toLocal(),
                    );
                    final iconWidget =
                        habit.icon != null &&
                            habitIconMap.containsKey(habit.icon)
                        ? Icon(
                            habitIconMap[habit.icon],
                            color: habit.color != null
                                ? Color(
                                    int.parse(
                                      habit.color!.substring(1),
                                      radix: 16,
                                    ),
                                  )
                                : null,
                          )
                        : Icon(Icons.flag_outlined);
                    return Dismissible(
                      key: ValueKey(habit.id),
                      direction: DismissDirection.endToStart,
                      background: Container(
                        color: Colors.redAccent,
                        alignment: Alignment.centerRight,
                        padding: EdgeInsets.only(right: 20),
                        child: Icon(Icons.delete, color: Colors.white),
                      ),
                      confirmDismiss: (direction) async {
                        return (await showDialog<bool>(
                              context: context,
                              builder: (ctx) => AlertDialog(
                                title: Text('Delete "${habit.name}"?'),
                                content: Text(
                                  'All instances of this habit will be permanently deleted. '
                                  'Are you sure you want to continue?',
                                ),
                                actions: [
                                  TextButton(
                                    child: Text('Cancel'),
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(false),
                                  ),
                                  ElevatedButton(
                                    child: Text('Delete'),
                                    onPressed: () =>
                                        Navigator.of(ctx).pop(true),
                                  ),
                                ],
                              ),
                            )) ==
                            true;
                      },
                      onDismissed: (direction) async {
                        await HabitDatabase().deleteHabit(habit.id!);
                        setState(_loadHabits);
                      },
                      child: ListTile(
                        leading: iconWidget,
                        title: Text(habit.name),
                        subtitle: Text('Created: $created'),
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
                    minimumSize: Size.fromHeight(48), // make it tall enough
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
