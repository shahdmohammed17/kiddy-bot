import 'package:ai/database/test_model.dart';
import 'package:ai/test_filter_screen.dart';
import 'package:flutter/material.dart';

class TestResultScreen extends StatelessWidget {
  final int correctAnswers;
  final int totalQuestions;
  final List<TestQuestion> questions;
  final List<UserAnswer> userAnswers;
  final String? difficulty;
  final int? timeLimit;

  const TestResultScreen({
    super.key,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.questions,
    required this.userAnswers,
    this.difficulty,
    this.timeLimit,
  });

  @override
  Widget build(BuildContext context) {
    // Calculate percentage score
    final percentage = (correctAnswers / totalQuestions) * 100;
    final formattedPercentage = percentage.toStringAsFixed(0);
    
    // Determine feedback based on score
    String feedback;
    Color feedbackColor;
    
    if (percentage >= 80) {
      feedback = 'ممتاز! 🌟 أنت متفوق';
      feedbackColor = Colors.green;
    } else if (percentage >= 60) {
      feedback = 'جيد جدًا! 👏 استمر في التعلم';
      feedbackColor = Colors.blue;
    } else if (percentage >= 40) {
      feedback = 'حسنًا 👍 يمكنك تحسين معلوماتك';
      feedbackColor = Colors.orange;
    } else {
      feedback = 'حاول مرة أخرى 🙂 التعلم مستمر';
      feedbackColor = Colors.red;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('نتائج الاختبار'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          // Score summary section
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Theme.of(context).primaryColor,
                  Theme.of(context).primaryColor.withOpacity(0.7),
                ],
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
              ),
              borderRadius: const BorderRadius.only(
                bottomLeft: Radius.circular(30),
                bottomRight: Radius.circular(30),
              ),
            ),
            child: Column(
              children: [
                const SizedBox(height: 20),
                // Score circle
                Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.2),
                        blurRadius: 10,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          '$formattedPercentage%',
                          style: TextStyle(
                            fontSize: 36,
                            fontWeight: FontWeight.bold,
                            color: feedbackColor,
                          ),
                        ),
                        Text(
                          '$correctAnswers/$totalQuestions',
                          style: const TextStyle(
                            fontSize: 18,
                            color: Colors.grey,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                // Feedback text
                Text(
                  feedback,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                    shadows: [
                      Shadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 2,
                        offset: const Offset(1, 1),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],
            ),
          ),
          
          // Answer review section title
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                const Icon(Icons.fact_check, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  'مراجعة الإجابات',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ],
            ),
          ),
          
          // Questions and answers list
          Expanded(
            child: ListView.builder(
              itemCount: questions.length,
              itemBuilder: (context, index) {
                final question = questions[index];
                final userAnswer = userAnswers.firstWhere(
                  (answer) => answer.questionId == question.id,
                );
                final isCorrect = userAnswer.isCorrect;
                
                return Card(
                  margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Question number
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                              decoration: BoxDecoration(
                                color: isCorrect ? Colors.green : Colors.red,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(
                                'السؤال ${index + 1}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              isCorrect ? Icons.check_circle : Icons.cancel,
                              color: isCorrect ? Colors.green : Colors.red,
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        
                        // Question text
                        Text(
                          question.question,
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 16),
                        
                        // Options with highlighting
                        ...List.generate(question.options.length, (optionIndex) {
                          final isUserSelected = userAnswer.selectedOptionIndex == optionIndex;
                          final isCorrectOption = question.correctOptionIndex == optionIndex;
                          
                          Color? bgColor;
                          Color? borderColor;
                          
                          if (isUserSelected && isCorrectOption) {
                            // User selected the correct answer
                            bgColor = Colors.green.withOpacity(0.15);
                            borderColor = Colors.green;
                          } else if (isUserSelected && !isCorrectOption) {
                            // User selected wrong answer
                            bgColor = Colors.red.withOpacity(0.15);
                            borderColor = Colors.red;
                          } else if (isCorrectOption) {
                            // This is the correct answer (not selected)
                            bgColor = Colors.green.withOpacity(0.05);
                            borderColor = Colors.green.withOpacity(0.5);
                          }
                          
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: bgColor,
                              border: Border.all(
                                color: borderColor ?? Colors.grey.withOpacity(0.3),
                              ),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  width: 24,
                                  height: 24,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: isUserSelected
                                        ? (isCorrectOption ? Colors.green : Colors.red)
                                        : (isCorrectOption ? Colors.green.withOpacity(0.1) : Colors.grey.withOpacity(0.2)),
                                  ),
                                  child: Text(
                                    String.fromCharCode(65 + optionIndex), // A, B, C, D
                                    style: TextStyle(
                                      color: isUserSelected
                                          ? Colors.white
                                          : (isCorrectOption ? Colors.green : Colors.black),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    question.options[optionIndex],
                                    style: TextStyle(
                                      color: isCorrectOption ? Colors.green : null,
                                      fontWeight: isCorrectOption || isUserSelected ? FontWeight.bold : null,
                                    ),
                                  ),
                                ),
                                if (isUserSelected && !isCorrectOption)
                                  const Icon(Icons.close, color: Colors.red, size: 20)
                                else if (isCorrectOption)
                                  const Icon(Icons.check, color: Colors.green, size: 20),
                              ],
                            ),
                          );
                        }),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          // Bottom buttons
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: Colors.grey.shade200,
                      foregroundColor: Colors.black87,
                    ),
                    onPressed: () {
                      // Return to home screen
                      Navigator.of(context).popUntil((route) => route.isFirst);
                    },
                    child: const Text('الرئيسية'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      backgroundColor: const Color(0xFFFFC107),
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      // Navigate to the test filter screen for a new test
                      Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (context) => const TestFilterScreen(),
                        ),
                      );
                    },
                    child: const Text('اختبار جديد'),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}