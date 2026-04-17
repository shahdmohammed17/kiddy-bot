import 'package:ai/database/database_helper.dart';
import 'package:ai/database/test_model.dart';
import 'package:ai/services/test_generator.dart';
import 'package:ai/shared_pref.dart';
import 'package:ai/test_result_screen.dart';
import 'package:flutter/material.dart';
import 'dart:async';

class TestScreen extends StatefulWidget {
  final int numberOfQuestions;
  final String difficulty;
  final int? timeLimit;

  const TestScreen({
    super.key,
    this.numberOfQuestions = 5,
    this.difficulty = 'متوسط',
    this.timeLimit,
  });

  @override
  State<TestScreen> createState() => _TestScreenState();
}

class _TestScreenState extends State<TestScreen> {
  bool _isLoading = true;
  List<TestQuestion> _questions = [];
  int _currentQuestionIndex = 0;
  int? _selectedOptionIndex;
  TestSession? _testSession;
  List<UserAnswer> _userAnswers = [];
  bool _isSubmitting = false;
  bool _isGeneratingTest = false;

  // Timer related variables
  Timer? _timer;
  int _remainingSeconds = 0;

  @override
  void initState() {
    super.initState();
    _checkForExistingTest();

    // Initialize timer if a time limit is set
    if (widget.timeLimit != null) {
      _remainingSeconds = widget.timeLimit! * 60; // Convert minutes to seconds
      _startTimer();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Start countdown timer
  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      // Check if widget is still mounted before calling setState
      if (!mounted) {
        timer.cancel();
        return;
      }
      
      setState(() {
        if (_remainingSeconds > 0) {
          _remainingSeconds--;
        } else {
          _timer?.cancel();
          _showTimeUpDialog();
        }
      });
    });
  }

  // Show dialog when time is up
  void _showTimeUpDialog() {
    // Check if widget is still mounted before showing dialog
    if (!mounted) return;
    
    // Cancel the timer immediately to prevent multiple dialogs
    _timer?.cancel();
    
    // Flag to track if results have been shown
    bool resultsShown = false;
    
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => WillPopScope(
        // Prevent back button from dismissing the dialog
        onWillPop: () async => false,
        child: AlertDialog(
          title: const Text('انتهى الوقت!'),
          content: const Text('لقد انتهى الوقت المحدد للاختبار.'),
          actions: [
            TextButton(
              onPressed: () async {
                // Prevent multiple clicks
                if (resultsShown) return;
                resultsShown = true;
                
                // Pop the dialog first
                Navigator.of(context).pop();
                
                // Add a small delay to ensure dialog is dismissed
                await Future.delayed(const Duration(milliseconds: 100));
                
                // Check if still mounted before proceeding
                if (!mounted) return;
                
                // Handle any remaining unanswered questions
                await _processRemainingQuestions();
                
                // Then show results
                _showResults();
              },
              child: const Text('عرض النتائج'),
            ),
          ],
        ),
      ),
    );
  }
  
  // Process any remaining unanswered questions when time is up
  Future<void> _processRemainingQuestions() async {
    if (_testSession == null || _questions.isEmpty) return;
    
    try {
      // Save current question if unanswered
      if (_currentQuestionIndex < _questions.length) {
        final currentQuestion = _questions[_currentQuestionIndex];
        
        // Check if the current question has been answered already
        bool isCurrentQuestionAnswered = _userAnswers.any(
          (answer) => answer.questionId == currentQuestion.id
        );
        
        // If not answered, create a default "unanswered" answer
        if (!isCurrentQuestionAnswered) {
          final answer = UserAnswer(
            questionId: currentQuestion.id!,
            selectedOptionIndex: -1, // -1 indicates no selection
            testSessionId: _testSession!.id!,
            isCorrect: false,
          );
          await DatabaseHelper.instance.saveUserAnswer(answer);
          _userAnswers.add(answer);
        }
      }
      
      // Save answers for any remaining questions
      for (int i = _currentQuestionIndex + 1; i < _questions.length; i++) {
        final question = _questions[i];
        final answer = UserAnswer(
          questionId: question.id!,
          selectedOptionIndex: -1, // -1 indicates no selection
          testSessionId: _testSession!.id!,
          isCorrect: false,
        );
        await DatabaseHelper.instance.saveUserAnswer(answer);
        _userAnswers.add(answer);
      }
    } catch (e) {
      print("Error processing remaining questions: $e");
      // Continue to results even if there's an error
    }
  }

  // Format remaining time as MM:SS
  String get _formattedTimeRemaining {
    final minutes = (_remainingSeconds / 60).floor();
    final seconds = _remainingSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  // Check if a test is already in progress, or create a new one
  Future<void> _checkForExistingTest() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final username = CachedHelper.getUserName();

      // Check if there's an incomplete test session
      final existingSession = await DatabaseHelper.instance.getLatestIncompleteTestSession(username);

      if (existingSession != null) {
        _testSession = existingSession;
        _questions = await DatabaseHelper.instance.getTestSessionQuestions(existingSession.id!);

        // Check if the user has answered any questions already
        final answers = await DatabaseHelper.instance.getTestSessionAnswers(existingSession.id!);
        _userAnswers = answers;

        // Set the current question index based on answered questions
        _currentQuestionIndex = answers.length;

        // If all questions were answered but test wasn't completed (app closed before seeing results)
        if (_currentQuestionIndex >= _questions.length && _questions.isNotEmpty) {
          _showResults();
          return;
        }
      } else {
        // Get or create a new test using the smart generator
        await _getOrCreateTest();
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  // Use the smart test generator to get or create a test
  Future<void> _getOrCreateTest() async {
    setState(() {
      _isLoading = true;
      _isGeneratingTest = true;
    });

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 16),
            Text('جاري تحضير الاختبار...'),
          ],
        ),
      ),
    );

    try {
      final testGenerator = TestGeneratorService();

      // First, check if there are chat messages available
      final username = CachedHelper.getUserName();
      final chatMessages = await DatabaseHelper.instance.getChatMessages();
      
      if (chatMessages.isEmpty) {
        // No chat history available - show clear error message
        Navigator.pop(context); // Close the loading dialog
        
        showDialog(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            title: const Text('لا توجد محادثات'),
            content: const Text('تحتاج إلى إجراء بعض المحادثات مع المساعد الذكي أولاً قبل بدء الاختبار.'),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.pop(context); // Close the dialog
                  Navigator.pop(context); // Return to previous screen
                },
                child: const Text('حسناً'),
              ),
            ],
          ),
        );
        setState(() {
          _isLoading = false;
          _isGeneratingTest = false;
        });
        return;
      }

      // Generate test with current settings directly
      final generatedSession = await testGenerator.getOrCreateTestSession(
        context,
        numberOfQuestions: widget.numberOfQuestions,
        difficulty: widget.difficulty,
      );

      // Close loading dialog
      Navigator.pop(context);
      
      // Process the generated test if available
      if (generatedSession != null) {
        _testSession = generatedSession;
        _questions = await DatabaseHelper.instance.getTestSessionQuestions(generatedSession.id!);
        
        // Start timer if specified
        if (widget.timeLimit != null) {
          _startTimer();
        }
      } else {
        // Handle error - no test created
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('تعذر إنشاء الاختبار. الرجاء المحاولة مرة أخرى.')),
        );
        Navigator.pop(context); // Return to previous screen
      }
    } catch (e) {
      // Handle error, close loading dialog
      Navigator.pop(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ: $e')),
      );
    } finally {
      setState(() {
        _isLoading = false;
        _isGeneratingTest = false;
      });
    }
  }

  // Handle option selection
  void _selectOption(int index) {
    setState(() {
      _selectedOptionIndex = index;
    });
  }

  // Handle submitting an answer and moving to next question
  Future<void> _submitAnswer() async {
    if (_selectedOptionIndex == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('يرجى اختيار إجابة')),
      );
      return;
    }

    setState(() {
      _isSubmitting = true;
    });

    try {
      final currentQuestion = _questions[_currentQuestionIndex];
      final isCorrect = _selectedOptionIndex == currentQuestion.correctOptionIndex;

      // Create and save user answer
      final answer = UserAnswer(
        questionId: currentQuestion.id!,
        selectedOptionIndex: _selectedOptionIndex!,
        testSessionId: _testSession!.id!,
        isCorrect: isCorrect,
      );

      await DatabaseHelper.instance.saveUserAnswer(answer);
      _userAnswers.add(answer);

      // Move to the next question or show results if this was the last question
      setState(() {
        if (_currentQuestionIndex < _questions.length - 1) {
          _currentQuestionIndex++;
          _selectedOptionIndex = null; // Reset selection for next question
        } else {
          _showResults();
        }
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('حدث خطأ أثناء حفظ إجابتك: $e')),
      );
    } finally {
      setState(() {
        _isSubmitting = false;
      });
    }
  }

  // Show test results
  void _showResults() async {
    if (_testSession != null) {
      // Cancel the timer if it's running
      _timer?.cancel();
      
      // Calculate score
      final correctAnswers = _userAnswers.where((answer) => answer.isCorrect).length;
      final totalQuestions = _questions.length;

      // Update the test session as completed
      final updatedSession = _testSession!.copyWith(
        endTime: DateTime.now().millisecondsSinceEpoch,
        score: correctAnswers,
        isCompleted: true,
      );

      await DatabaseHelper.instance.updateTestSession(updatedSession);

      // Navigate to the results screen
      if (mounted) {
        // Use pushAndRemoveUntil to clear the entire navigation stack 
        // This prevents any dialogs from remaining in the stack
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (context) => TestResultScreen(
              correctAnswers: correctAnswers,
              totalQuestions: totalQuestions,
              questions: _questions,
              userAnswers: _userAnswers,
              difficulty: widget.difficulty,
              timeLimit: widget.timeLimit,
            ),
          ),
          // Keep only the first route (home screen) in the stack
          (route) => route.isFirst,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('الاختبار'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        actions: [
          // Show timer if time limit is set
          if (widget.timeLimit != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: _remainingSeconds < 60 ? Colors.red : const Color(0xFFFFC107),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  const Icon(Icons.timer, color: Colors.white, size: 18),
                  const SizedBox(width: 4),
                  Text(
                    _formattedTimeRemaining,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _questions.isEmpty
              ? _buildEmptyState()
              : _buildQuestionCard(),
    );
  }

  // UI for empty state (no chat history to generate questions)
  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.quiz, size: 80, color: Colors.grey),
            const SizedBox(height: 20),
            const Text(
              'لا توجد محادثات كافية لإنشاء اختبار',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            const Text(
              'قم بإجراء بعض المحادثات في صفحة الدردشة ثم عُد لتختبر مهاراتك',
              style: TextStyle(fontSize: 16),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 30),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Theme.of(context).colorScheme.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
              ),
              child: const Text('العودة للقائمة', style: TextStyle(fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }

  // UI for displaying the current question and options
  Widget _buildQuestionCard() {
    // Safety check to prevent index out of range errors
    if (_questions.isEmpty || _currentQuestionIndex >= _questions.length) {
      // Reset to a safe index or show results if appropriate
      if (_questions.isNotEmpty) {
        _currentQuestionIndex = _questions.length - 1;
      } else {
        return _buildEmptyState();
      }
    }
    
    final currentQuestion = _questions[_currentQuestionIndex];

    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question progress indicator
          LinearProgressIndicator(
            value: (_currentQuestionIndex + 1) / _questions.length,
            backgroundColor: Colors.grey.shade200,
            valueColor: AlwaysStoppedAnimation<Color>(Theme.of(context).primaryColor),
          ),

          const SizedBox(height: 8),

          // Question counter
          Text(
            'السؤال ${_currentQuestionIndex + 1} من ${_questions.length}',
            style: TextStyle(
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 20),

          // Question text
          Text(
            currentQuestion.question,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 30),

          // Options
          Expanded(
            child: ListView.builder(
              itemCount: currentQuestion.options.length,
              itemBuilder: (context, index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12.0),
                  child: InkWell(
                    onTap: _isSubmitting ? null : () => _selectOption(index),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _selectedOptionIndex == index
                            ? Theme.of(context).colorScheme.primary.withOpacity(0.2)
                            : Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: _selectedOptionIndex == index
                              ? Theme.of(context).colorScheme.primary
                              : Colors.grey.shade300,
                          width: 2,
                        ),
                      ),
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(
                            width: 30,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: _selectedOptionIndex == index
                                  ? Theme.of(context).colorScheme.primary
                                  : Colors.grey.shade200,
                            ),
                            child: Text(
                              String.fromCharCode(65 + index), // A, B, C, D
                              style: TextStyle(
                                color: _selectedOptionIndex == index ? Colors.white : Colors.black,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              currentQuestion.options[index],
                              style: TextStyle(
                                fontSize: 16,
                                color: _selectedOptionIndex == index
                                    ? Theme.of(context).colorScheme.primary
                                    : Colors.black,
                                fontWeight: _selectedOptionIndex == index
                                    ? FontWeight.bold
                                    : FontWeight.normal,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),

          // Submit button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _isSubmitting 
                  ? null
                  : (_currentQuestionIndex == _questions.length - 1)
                    ? () async {
                        // On last question, always show results when button is pressed
                        if (_selectedOptionIndex == null) {
                          // Show message but still continue to results
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('لم يتم اختيار إجابة للسؤال الأخير')),
                          );
                          // For the last question, save a default answer or skip to results
                          // Create a dummy answer with an invalid selection for tracking purposes
                          final currentQuestion = _questions[_currentQuestionIndex];
                          final answer = UserAnswer(
                            questionId: currentQuestion.id!,
                            selectedOptionIndex: -1, // Invalid selection marker
                            testSessionId: _testSession!.id!,
                            isCorrect: false, // Obviously incorrect
                          );
                          await DatabaseHelper.instance.saveUserAnswer(answer);
                          _userAnswers.add(answer);
                          // Now show results
                          _showResults();
                        } else {
                          // If an option is selected, save the answer first
                          _submitAnswer();
                        }
                      }
                    : (_selectedOptionIndex == null ? null : _submitAnswer),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE36EA8),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: _isSubmitting
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                        strokeWidth: 2,
                      ),
                    )
                  : Text(
                      _currentQuestionIndex < _questions.length - 1
                          ? 'التالي'
                          : 'عرض النتائج',
                      style: const TextStyle(fontSize: 16),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}