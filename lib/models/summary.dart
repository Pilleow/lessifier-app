import 'package:flutter/material.dart';
import '../controllers/database.dart';

class SummaryWidget extends StatelessWidget {
  final List<HabitInstance> instances;
  final void Function(DateTime date)? onDaySelected;

  const SummaryWidget({Key? key, required this.instances, this.onDaySelected})
    : super(key: key);

  int get daysSinceLastSlip {
    if (instances.isEmpty) return 0;
    final last = instances
        .map((e) => e.timestamp)
        .reduce((a, b) => a.isAfter(b) ? a : b);
    return DateTime.now()
        .difference(DateTime(last.year, last.month, last.day))
        .inDays;
  }

  int get slipsThisWeek {
    final now = DateTime.now();
    final startOfWeek = now.subtract(Duration(days: now.weekday - 1));
    return instances.where((e) {
      return e.timestamp.isAfter(startOfWeek) &&
          e.timestamp.isBefore(now.add(const Duration(days: 1)));
    }).length;
  }

  int get bestCleanStreak {
    if (instances.isEmpty) return 0;
    final slipDates = instances
        .map(
          (e) => DateTime(e.timestamp.year, e.timestamp.month, e.timestamp.day),
        )
        .toSet();
    final today = DateTime.now();
    final firstInstance = instances
        .map((e) => e.timestamp)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    DateTime date = DateTime(
      firstInstance.year,
      firstInstance.month,
      firstInstance.day,
    );
    int maxStreak = 0;
    int current = 0;
    while (!date.isAfter(today)) {
      if (!slipDates.contains(date)) {
        current++;
        maxStreak = current > maxStreak ? current : maxStreak;
      } else {
        current = 0;
      }
      date = date.add(const Duration(days: 1));
    }
    return maxStreak;
  }

  double get avgSlipsPerDay {
    if (instances.isEmpty) return 0;
    final firstInstance = instances
        .map((e) => e.timestamp)
        .reduce((a, b) => a.isBefore(b) ? a : b);
    final daysSinceFirst = DateTime.now()
        .difference(
          DateTime(firstInstance.year, firstInstance.month, firstInstance.day),
        )
        .inDays;
    final days = daysSinceFirst < 7 ? daysSinceFirst + 1 : 7;
    return slipsThisWeek / days;
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Primary summary: metrics strip
        Row(
          children: <Widget>[
            _buildCard(
              Icons.calendar_today,
              'Days since slip',
              daysSinceLastSlip.toString(),
            ),
            _buildCard(
              Icons.warning,
              'Slips this week',
              slipsThisWeek.toString(),
            ),
            _buildCard(
              Icons.emoji_events,
              'Best clean streak',
              bestCleanStreak.toString(),
            ),
            _buildCard(
              Icons.show_chart,
              'Avg slips/day',
              avgSlipsPerDay.toStringAsFixed(1),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Secondary summary: heatmap
        Text('Last 4 weeks', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        _buildHeatMap(),
      ],
    );
  }

  Widget _buildCard(IconData icon, String label, String value) {
    return Expanded(
      child: Card(
        elevation: 2,
        child: InkWell(
          onTap: () {},
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              children: [
                Icon(icon, size: 24),
                const SizedBox(height: 8),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeatMap() {
    final today = DateTime.now();
    final start = today.subtract(const Duration(days: 27));
    final counts = <DateTime, int>{};
    for (var e in instances) {
      final d = DateTime(e.timestamp.year, e.timestamp.month, e.timestamp.day);
      counts[d] = (counts[d] ?? 0) + 1;
    }
    final days = List.generate(
      28,
      (i) =>
          DateTime(start.year, start.month, start.day).add(Duration(days: i)),
    );
    final firstLogDate = instances.isEmpty
        ? DateTime.now()
        : instances
              .map(
                (e) => DateTime(
                  e.timestamp.year,
                  e.timestamp.month,
                  e.timestamp.day,
                ),
              )
              .reduce((a, b) => a.isBefore(b) ? a : b);
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: GridView.count(
          crossAxisCount: 14,
          crossAxisSpacing: 2,
          mainAxisSpacing: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: days.map((date) {
            Color color;
            if (date.isBefore(firstLogDate)) {
              color = Colors.grey[200]!;
            } else {
              final count =
                  counts[DateTime(date.year, date.month, date.day)] ?? 0;
              // clamp 0–10, then lerp between green-ish and red
              final int clamped = count.clamp(0, 5);
              final double t = clamped / 5.0;
              const Color startColor = Color.fromARGB(255, 149, 167, 100);
              const Color endColor = Color.fromARGB(255, 255, 0, 0);
              color = Color.lerp(startColor, endColor, t)!;
            }
            return GestureDetector(
              onTap: () => onDaySelected?.call(date),
              child: Container(
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(4),
                ),
                width: 10,
                height: 10,
              ),
            );
          }).toList(),
        ),
      ),
    );
  }
}
