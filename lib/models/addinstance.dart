// lib/screens/add_instance_screen.dart

import 'package:flutter/material.dart';
import 'package:lessifier/constants/habit_constants.dart';
import '../controllers/database.dart';

class AddInstanceScreen extends StatefulWidget {
  const AddInstanceScreen({super.key});

  @override
  _AddInstanceScreenState createState() => _AddInstanceScreenState();
}

class _AddInstanceScreenState extends State<AddInstanceScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;

  List<BadHabit> _habits = [];
  int? _selectedHabitId;
  final TextEditingController _descController = TextEditingController();
  bool _vowed = false;

  @override
  void initState() {
    super.initState();
    _loadHabits();
  }

  Future<void> _loadHabits() async {
    _habits = await HabitDatabase().getAllHabits();
    setState(() {});
  }

  @override
  void dispose() {
    _pageController.dispose();
    _descController.dispose();
    super.dispose();
  }

  void _next() async {
    if (_currentPage == 0) {
      if (_selectedHabitId == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please choose a habit.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      _pageController.nextPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    } else if (_currentPage == 1) {
      if (_descController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please describe what happened.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      _pageController.nextPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    } else {
      if (!_vowed) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Please affirm your commitment.'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
      // Save and pop
      await HabitDatabase().insertInstance(
        HabitInstance(
          habitId: _selectedHabitId!,
          note: _descController.text.trim(),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  void _back() {
    if (_currentPage > 0) {
      _pageController.previousPage(
        duration: Duration(milliseconds: 300),
        curve: Curves.ease,
      );
    }
  }

  Widget _buildNavRow() {
    return Row(
      children: [
        if (_currentPage > 0)
          TextButton(
            onPressed: _back,
            child: Text('Back', style: TextStyle(color: Colors.white)),
          ),
        Spacer(),
        ElevatedButton(
          onPressed: _next,
          style: ElevatedButton.styleFrom(
            backgroundColor: [
              const Color.fromARGB(255, 151, 53, 53),
              Color.fromARGB(255, 143, 112, 55),
              Color.fromARGB(255, 133, 153, 77),
            ][_currentPage],
            foregroundColor: Colors.white,
            padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
          ),
          child: Text(_currentPage < 2 ? 'Next' : 'Finish'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        elevation: 0,
        iconTheme: IconThemeData(color: Colors.white),
        title: Text('Log a Habit', style: TextStyle(color: Colors.white)),
      ),
      body: PageView(
        controller: _pageController,
        physics: NeverScrollableScrollPhysics(),
        onPageChanged: (i) => setState(() => _currentPage = i),
        children: [
          // ─── Slide 1: Choose Habit ───
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Which habit did you just do?',
                  style: TextStyle(color: Colors.white, fontSize: 24),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),

                // Wrap content up to maxHeight 200:
                ConstrainedBox(
                  constraints: BoxConstraints(maxHeight: 200),
                  child: ListView.separated(
                    shrinkWrap: true, // min‐content height
                    physics:
                        AlwaysScrollableScrollPhysics(), // allow scrolling if overflow
                    itemCount: _habits.length,
                    separatorBuilder: (_, __) => SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final habit = _habits[index];
                      final isSelected = _selectedHabitId == habit.id;
                      final iconWidget = habitIconMap.containsKey(habit.icon)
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
                      return InkWell(
                        onTap: () =>
                            setState(() => _selectedHabitId = habit.id),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            vertical: 12,
                            horizontal: 16,
                          ),
                          decoration: isSelected
                              ? BoxDecoration(
                                  border: Border(
                                    bottom: BorderSide(
                                      color: Colors.white,
                                      width: 2,
                                    ),
                                  ),
                                )
                              : null,
                          child: Row(
                            children: [
                              iconWidget,
                              SizedBox(width: 8),
                              Text(
                                habit.name,
                                style: TextStyle(
                                  color: isSelected
                                      ? Colors.white
                                      : Colors.white70,
                                  fontSize: 18,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),

                SizedBox(height: 24),
                _buildNavRow(),
              ],
            ),
          ),

          // ─── Slide 2: Describe ───
          Padding(
            padding: const EdgeInsets.all(24),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'What happened?',
                    style: TextStyle(color: Colors.white, fontSize: 24),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 24),

                  // ─── Main text field ───
                  TextField(
                    controller: _descController,
                    maxLines: 3,
                    style: TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      filled: true,
                      fillColor: Colors.grey[800],
                      hintText: 'Describe how you felt or why it happened',
                      hintStyle: TextStyle(color: Colors.white54),
                      border: OutlineInputBorder(),
                    ),
                  ),
                  SizedBox(height: 24),

                  // ─── Navigation buttons ───
                  _buildNavRow(),
                  SizedBox(height: 16),

                  // ─── Quick‐add suggestion buttons ───
                  // ─── Quick‐add suggestion buttons ───
                  Expanded(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: 24),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        spacing: 8,
                        runSpacing: 1,
                        children:
                            [
                              'Stressed by',
                              'Feeling anxious',
                              'Impulse triggered by',
                              'Bored',
                              'Under pressure due to',
                              'After a call',
                              'When I\'m tired',
                              'Seeing notifications',
                              'Waiting in line',
                              'During commute',
                              'Overwhelmed',
                              'Craving after',
                              'In response to',
                              'During a meeting',
                              'After scrolling',
                              'After a meal',
                              'When feeling restless',
                              'Upon waking up',
                              'When I\'m alone',
                            ].map((label) {
                              return TextButton(
                                onPressed: () {
                                  final text = '$label ';
                                  _descController.text = text;
                                  _descController.selection =
                                      TextSelection.fromPosition(
                                        TextPosition(offset: text.length),
                                      );
                                },
                                style: TextButton.styleFrom(
                                  backgroundColor: Colors.white24,
                                  padding: EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                                child: Text(
                                  label,
                                  style: TextStyle(color: Colors.white),
                                ),
                              );
                            }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ─── Slide 3: Commitment ───
          Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'A Commitment to Change',
                  style: TextStyle(color: Colors.white, fontSize: 24),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 16),
                Text(
                  'Affirm your determination to break this habit and build healthier patterns.',
                  style: TextStyle(color: Colors.white70, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
                SizedBox(height: 24),
                CheckboxListTile(
                  value: _vowed,
                  onChanged: (v) => setState(() => _vowed = v!),
                  title: Text(
                    'I commit to reducing this habit and choosing healthier alternatives.',
                    style: TextStyle(color: Colors.white),
                  ),
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: Colors.white,
                  checkColor: Colors.black,
                  side: WidgetStateBorderSide.resolveWith(
                    (states) => BorderSide(color: Colors.white, width: 2),
                  ),
                ),
                SizedBox(height: 24),
                _buildNavRow(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
