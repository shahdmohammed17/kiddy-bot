import 'package:flutter/material.dart';
import 'package:ai/test_screen.dart';

class TestFilterScreen extends StatefulWidget {
  const TestFilterScreen({super.key});

  @override
  State<TestFilterScreen> createState() => _TestFilterScreenState();
}

class _TestFilterScreenState extends State<TestFilterScreen> {
  // Default values
  String _difficulty = 'متوسط';
  int _numberOfQuestions = 5;
  int? _timeLimit;
  bool _isTimeLimited = false;
  
  // Lists of available options
  final List<String> _difficulties = ['سهل', 'متوسط', 'صعب'];
  final List<int> _questionCounts =  [3, 5, 7, 10];
  final List<int> _timeLimits = [1, 10, 15, 20];// [5, 10, 15, 20]; // Minutes
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تخصيص الاختبار'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Decorative header with illustration
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 24),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.school_rounded,
                    size: 60,
                    color: Theme.of(context).colorScheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'هيا نبدأ الاختبار!',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'اختر الإعدادات المناسبة لك',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 32),
            
            // Difficulty selection
            _buildSectionTitle('مستوى الصعوبة'),
            const SizedBox(height: 12),
            _buildDifficultySelector(),
            
            const SizedBox(height: 24),
            
            // Number of questions
            _buildSectionTitle('عدد الأسئلة'),
            const SizedBox(height: 12),
            _buildQuestionCountSelector(),
            
            const SizedBox(height: 24),
            
            // Time limit toggle
            _buildSectionTitle('الوقت'),
            const SizedBox(height: 4),
            _buildTimeLimitSwitch(),
            if (_isTimeLimited) ...[
              const SizedBox(height: 12),
              _buildTimeLimitSelector(),
            ],
            
            const SizedBox(height: 48),
            
            // Start test button
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                onPressed: _startTest,
                child: const Text(
                  'ابدأ الاختبار',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        fontWeight: FontWeight.bold,
      ),
    );
  }
  
  Widget _buildDifficultySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: _difficulties.map((difficulty) => _buildDifficultyChip(difficulty)).toList(),
      ),
    );
  }
  
  Widget _buildDifficultyChip(String difficulty) {
    final isSelected = _difficulty == difficulty;
    
    IconData icon;
    switch(difficulty) {
      case 'سهل':
        icon = Icons.sentiment_satisfied_alt;
        break;
      case 'متوسط':
        icon = Icons.sentiment_neutral;
        break;
      case 'صعب':
        icon = Icons.sentiment_very_dissatisfied;
        break;
      default:
        icon = Icons.circle;
    }
    
    return InkWell(
      onTap: () => setState(() => _difficulty = difficulty),
      borderRadius: BorderRadius.circular(12),
      child: Column(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected 
                ? Theme.of(context).colorScheme.primary 
                : Theme.of(context).colorScheme.surfaceVariant,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: isSelected 
                ? Theme.of(context).colorScheme.onPrimary
                : Theme.of(context).colorScheme.onSurfaceVariant,
              size: 32,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            difficulty,
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              color: isSelected 
                ? Theme.of(context).colorScheme.primary
                : Colors.black87, // Changed to a darker color for better visibility
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildQuestionCountSelector() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: _questionCounts.map((count) => _buildQuestionCountChip(count)).toList(),
      ),
    );
  }
  
  Widget _buildQuestionCountChip(int count) {
    final isSelected = _numberOfQuestions == count;
    
    return InkWell(
      onTap: () => setState(() => _numberOfQuestions = count),
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: isSelected 
            ? Theme.of(context).colorScheme.primary 
            : Theme.of(context).colorScheme.surface,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          count.toString(),
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: isSelected 
              ? Theme.of(context).colorScheme.onPrimary
              : Theme.of(context).colorScheme.onSurface,
            fontSize: 16,
          ),
        ),
      ),
    );
  }
  
  Widget _buildTimeLimitSwitch() {
    return SwitchListTile(
      title: const Text('تحديد وقت للاختبار'),
      subtitle: const Text('إضافة مؤقت زمني للاختبار'),
      value: _isTimeLimited,
      onChanged: (value) {
        setState(() {
          _isTimeLimited = value;
          _timeLimit = value ? _timeLimits[1] : null; // Default to 10 minutes
        });
      },
      contentPadding: EdgeInsets.zero,
    );
  }
  
  Widget _buildTimeLimitSelector() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: _timeLimits.map((time) => _buildTimeLimitChip(time)).toList(),
      ),
    );
  }
  
  Widget _buildTimeLimitChip(int minutes) {
    final isSelected = _timeLimit == minutes;
    
    return InkWell(
      onTap: () => setState(() => _timeLimit = minutes),
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: isSelected 
                  ? Theme.of(context).colorScheme.primary 
                  : Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '$minutes دقيقة',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  color: isSelected 
                    ? Theme.of(context).colorScheme.onPrimary
                    : Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  void _startTest() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => TestScreen(
          numberOfQuestions: _numberOfQuestions,
          difficulty: _difficulty,
          timeLimit: _isTimeLimited ? _timeLimit : null,
        ),
      ),
    );
  }
}