import 'dart:convert';
import 'dart:async';
import 'package:ai/database/database_helper.dart';
import 'package:ai/database/test_model.dart';
import 'package:ai/keys.dart';
import 'package:ai/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

// Simple model class for parsing JSON responses
class TestQuestionJson {
  final String question;
  final List<String> options;
  final int correctOptionIndex;

  TestQuestionJson({
    required this.question,
    required this.options,
    required this.correctOptionIndex,
  });
}

class TestGeneratorService {
  final GenerativeModel _model = GenerativeModel(
    model: 'gemini-1.5-flash',
    apiKey: geminiApiKey,
  );

  // Parse test questions from JSON string
  List<TestQuestionJson> testQuestionsFromJson(String jsonText) {
    try {
      final List<dynamic> parsed = json.decode(jsonText) as List<dynamic>;
      return parsed.map((item) => TestQuestionJson(
        question: item['question'] as String,
        options: (item['options'] as List<dynamic>).cast<String>(),
        correctOptionIndex: item['correctOptionIndex'] as int,
      )).toList();
    } catch (e) {
      print('Error parsing JSON questions: $e');
      return [];
    }
  }

  // Generate questions from chat history
  Future<List<TestQuestion>> generateQuestions({
    required String username,
    required int numberOfQuestions,
    required BuildContext context,
  }) async {
    try {
      // Get conversation history
      String chatHistory = await DatabaseHelper.instance.getChatContentForTestGeneration(username);
      
      if (chatHistory.isEmpty) {
        _showError(context, "لا توجد محادثات سابقة لبناء الاختبار عليها");
        return [];
      }
      
      // Prepare prompt template
      final prompt = '''
      أريد منك إنشاء اختبار لطفل بعمر 6-12 سنوات بناءً على المحادثة التالية. 
      أنشئ $numberOfQuestions أسئلة اختيار من متعدد بأربعة خيارات، مع إجابة واحدة صحيحة فقط.
      يجب أن تكون الأسئلة بسيطة ومناسبة لمستوى الطفل ومرتبطة بالمواضيع التي ظهرت في المحادثة.
      
      قدم الإجابة بتنسيق JSON بالشكل التالي:
      {
        "questions": [
          {
            "question": "نص السؤال",
            "options": ["الخيار الأول", "الخيار الثاني", "الخيار الثالث", "الخيار الرابع"],
            "correctOptionIndex": 0
          }
        ]
      }
      
      ملاحظة: يجب أن يكون correctOptionIndex رقمًا يشير إلى موقع الإجابة الصحيحة في مصفوفة options (0 للخيار الأول، 1 للخيار الثاني، إلخ).
      
      المحادثة:
      $chatHistory
      ''';

      // Generate test questions using AI
      final response = await _model.generateContent([Content.text(prompt)]);
      final responseText = response.text;
      
      if (responseText == null) {
        _showError(context, "لم يتم الحصول على استجابة من المساعد الذكي");
        return [];
      }

      // Extract JSON content from response
      final jsonPattern = RegExp(r'\{[\s\S]*\}');
      final jsonMatch = jsonPattern.firstMatch(responseText);
      
      if (jsonMatch == null) {
        _showError(context, "تنسيق الاستجابة غير صالح");
        return [];
      }
      
      final jsonString = jsonMatch.group(0);
      final parsedJson = jsonDecode(jsonString!);
      
      if (!parsedJson.containsKey('questions') || parsedJson['questions'].isEmpty) {
        _showError(context, "لم يتم العثور على أسئلة في الاستجابة");
        return [];
      }
      
      // Parse questions from AI response
      List<TestQuestion> questions = [];
      final currentTime = DateTime.now().millisecondsSinceEpoch;
      
      for (var q in parsedJson['questions']) {
        questions.add(TestQuestion(
          question: q['question'],
          options: List<String>.from(q['options']),
          correctOptionIndex: q['correctOptionIndex'],
          username: username,
          timestamp: currentTime,
        ));
      }
      
      return questions;
    } catch (e) {
      _showError(context, "حدث خطأ أثناء إنشاء الاختبار: $e");
      return [];
    }
  }

  // Get or create a test session with intelligent caching
  Future<TestSession?> getOrCreateTestSession(
    BuildContext context, {
    int numberOfQuestions = 5,
    String difficulty = 'متوسط',
  }) async {
    final username = CachedHelper.getUserName();
    
    try {
      // Get latest chat timestamp to check for changes
      final latestChatTimestamp = await DatabaseHelper.instance.getLatestChatTimestamp(username);
      if (latestChatTimestamp == null) {
        _showError(context, "لا توجد محادثات متاحة لإنشاء اختبار");
        return null;
      }
      
      // Check if we have a completed test session with the same difficulty level
      final completedSessions = await _getCompletedSessionsByDifficulty(username, difficulty);
      
      // If we have sessions with matching difficulty, check if chat has been updated since last test
      if (completedSessions.isNotEmpty) {
        final mostRecentSession = completedSessions.first;
        // If no new chat messages since last test with this difficulty, reuse questions
        if (mostRecentSession.lastChatTimestamp != null && 
            mostRecentSession.lastChatTimestamp! >= latestChatTimestamp) {
          
          // Get questions from previous test with this difficulty
          final oldQuestions = await DatabaseHelper.instance.getTestSessionQuestions(mostRecentSession.id!);
          
          if (oldQuestions.length >= numberOfQuestions) {
            // If we have enough questions from previous test, create a new session with them
            return _createSessionWithExistingQuestions(
              username, 
              oldQuestions.take(numberOfQuestions).toList(), 
              difficulty
            );
          }
        }
      }
      
      // If we reached here, we need to generate new questions
      // Show loading dialog
      _showLoadingDialog(context, 'جاري إنشاء اختبار جديد...');
      
      try {
        // Create a new test with fresh questions
        final newSession = await _createNewTest(username, numberOfQuestions, difficulty);
        // Close loading dialog
        Navigator.pop(context);
        return newSession;
      } catch (e) {
        // Close loading dialog on error
        Navigator.pop(context);
        _showErrorDialog(context, 'حدث خطأ أثناء إنشاء الاختبار: $e');
        return null;
      }
    } catch (e) {
      _showErrorDialog(context, 'حدث خطأ: $e');
      return null;
    }
  }
  
  // Helper method to get completed sessions by difficulty
  Future<List<TestSession>> _getCompletedSessionsByDifficulty(String username, String difficulty) async {
    final db = await DatabaseHelper.instance.database;
    
    try {
      // First check if difficulty column exists
      final columns = await db.rawQuery('PRAGMA table_info(${DatabaseHelper.tableTestSessions})');
      final hasDifficultyColumn = columns.any((col) => col['name'] == DatabaseHelper.columnDifficulty);
      
      List<Map<String, dynamic>> maps;
      
      if (hasDifficultyColumn) {
        // If difficulty column exists, include it in the query
        maps = await db.query(
          DatabaseHelper.tableTestSessions,
          where: '${DatabaseHelper.columnUsername} = ? AND ${DatabaseHelper.columnIsCompleted} = ? AND ${DatabaseHelper.columnDifficulty} = ?',
          whereArgs: [username, 1, difficulty],
          orderBy: '${DatabaseHelper.columnEndTime} DESC',
        );
      } else {
        // Otherwise, just query by username and completion status
        maps = await db.query(
          DatabaseHelper.tableTestSessions,
          where: '${DatabaseHelper.columnUsername} = ? AND ${DatabaseHelper.columnIsCompleted} = ?',
          whereArgs: [username, 1],
          orderBy: '${DatabaseHelper.columnEndTime} DESC',
        );
        
        // Log that the difficulty column is missing
      }

      return maps.map((map) => TestSession.fromMap(map)).toList();
    } catch (e) {
      print('Error getting completed sessions by difficulty: $e');
      return [];
    }
  }
  
  // Helper method to create a session with existing questions
  Future<TestSession?> _createSessionWithExistingQuestions(
    String username,
    List<TestQuestion> questions,
    String difficulty,
  ) async {
    try {
      // Get latest chat timestamp
      final latestChatTimestamp = await DatabaseHelper.instance.getLatestChatTimestamp(username);
      
      // Create a new session with the existing questions
      final session = TestSession(
        username: username,
        startTime: DateTime.now().millisecondsSinceEpoch,
        endTime: 0,
        score: 0,
        isCompleted: false,
        difficulty: difficulty,
        totalQuestions: questions.length,
        lastChatTimestamp: latestChatTimestamp,
      );
      
      final sessionId = await DatabaseHelper.instance.insertTestSession(session);
      
      // Copy questions to the new session
      for (final question in questions) {
        final newQuestion = TestQuestion(
          question: question.question,
          options: question.options,
          correctOptionIndex: question.correctOptionIndex,
          testSessionId: sessionId,
          username: username,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        );
        
        await DatabaseHelper.instance.insertQuestion(newQuestion);
      }
      
      return session.copyWith(id: sessionId);
    } catch (e) {
      print('Error creating session with existing questions: $e');
      return null;
    }
  }
  
  // Helper method to show a loading dialog
  void _showLoadingDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 16),
            Text(message),
          ],
        ),
      ),
    );
  }

  // Create a new test with customized filters
  Future<TestSession?> _createNewTest(
    String username,
    int numberOfQuestions,
    String difficulty,
  ) async {
    try {
      // Get chat history from database
      final chatMessages = await DatabaseHelper.instance.getChatMessages();
      
      if (chatMessages.isEmpty) {
        // Add explicit error message when there's no chat history
        print('No chat messages found for test generation');
        return null; // No chat history to generate test from
      }
      
      // Create a system message to instruct the AI model about test generation
      String systemMessage = '''
      أنت نظام توليد اختبارات تعليمية للأطفال (في سن 6-12). استخدم المحادثات التالية لإنشاء اختبار بمستوى "$difficulty".
      يجب أن تكون الأسئلة مناسبة لعمر الطفل، وواضحة، وذات صلة بالمعلومات في المحادثة.
      قم بإنشاء $numberOfQuestions أسئلة اختيار من متعدد، كل سؤال له 4 خيارات وإجابة واحدة صحيحة.
      ''';
      
      // Add additional instructions based on difficulty
      switch (difficulty) {
        case 'سهل':
          systemMessage += '''
          المستوى: سهل
          - استخدم جمل قصيرة وبسيطة
          - اطرح أسئلة مباشرة تتطلب تذكر معلومات محددة
          - تجنب المفاهيم المعقدة أو المجردة
          - استخدم مفردات بسيطة مناسبة للأطفال
          ''';
          break;
        case 'متوسط':
          systemMessage += '''
          المستوى: متوسط
          - يمكنك استخدام جمل أطول قليلاً
          - اطرح أسئلة تتطلب بعض الفهم البسيط
          - يمكن تضمين بعض المفاهيم الأكثر تعقيداً
          ''';
          break;
        case 'صعب':
          systemMessage += '''
          المستوى: صعب
          - اطرح أسئلة تتطلب التفكير النقدي والتحليل
          - يمكن استخدام تراكيب لغوية أكثر تعقيداً
          - تضمين أسئلة تطبيقية تتطلب فهماً عميقاً للمفاهيم
          ''';
          break;
      }
      
      // Add formatting instructions for the output
      systemMessage += '''
      قدم الاختبار بالتنسيق التالي بالضبط (مهم جداً الالتزام بهذا التنسيق):

      [
        {
          "question": "نص السؤال هنا",
          "options": ["الخيار الأول", "الخيار الثاني", "الخيار الثالث", "الخيار الرابع"],
          "correctOptionIndex": 0 أو 1 أو 2 أو 3
        },
        ...المزيد من الأسئلة
      ]
      ''';
      
      // Prepare chat history context
      final chatContext = chatMessages
          .map((msg) => msg.isUserMessage ? 'المستخدم: ${msg.text}' : 'المساعد: ${msg.text}')
          .join('\n\n');
      
      // Initialize the Gemini model - using the working model gemini-1.5-flash instead of gemini-pro
      final model = GenerativeModel(
        model: 'gemini-1.5-flash', // Changed from 'gemini-pro' to the working model
        apiKey: geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.2,
          topP: 0.8,
          topK: 40,
          maxOutputTokens: 8192,
        ),
      );
      
      // Generate the test using Gemini
      final prompt = '$systemMessage\n\nسياق المحادثة:\n$chatContext';
      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text;
      
      if (responseText == null || responseText.isEmpty) {
        return null;
      }
      
      // Extract the JSON part of the response
      final jsonText = _extractJson(responseText);
      if (jsonText == null) {
        return null;
      }
      
      // Parse the JSON into a list of questions
      final jsonQuestions = testQuestionsFromJson(jsonText);
      
      // Enforce the number of questions limit
      // Take only the requested number of questions, or all if less than requested
      final limitedQuestions = jsonQuestions.length > numberOfQuestions 
          ? jsonQuestions.take(numberOfQuestions).toList() 
          : jsonQuestions;
      
      // Create and save the test session
      final session = TestSession(
        username: username,
        startTime: DateTime.now().millisecondsSinceEpoch,
        endTime: 0,
        score: 0,
        isCompleted: false,
        difficulty: difficulty,
        totalQuestions: limitedQuestions.length, // Use actual number of questions
      );
      
      final sessionId = await DatabaseHelper.instance.insertTestSession(session);
      
      // Save the questions to the database
      for (final jsonQuestion in limitedQuestions) {
        final question = TestQuestion(
          question: jsonQuestion.question,
          options: jsonQuestion.options,
          correctOptionIndex: jsonQuestion.correctOptionIndex,
          testSessionId: sessionId,
          username: username,
          timestamp: DateTime.now().millisecondsSinceEpoch,
        );
        
        await DatabaseHelper.instance.insertQuestion(question);
      }
      
      return session.copyWith(id: sessionId);
    } catch (e) {
      print('Error creating new test: $e');
      return null;
    }
  }

  // Helper method to extract JSON from the AI response
  String? _extractJson(String text) {
    // Find the first [ character and the last ] character
    final startIndex = text.indexOf('[');
    final endIndex = text.lastIndexOf(']');
    
    if (startIndex == -1 || endIndex == -1 || startIndex >= endIndex) {
      return null;
    }
    
    return text.substring(startIndex, endIndex + 1);
  }
  
  // Show a dialog asking if the user wants to use a recent test or create a new one
  Future<bool> _shouldCreateNewTest(BuildContext context) async {
    final completer = Completer<bool>();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إنشاء اختبار جديد؟'),
        content: const Text(
          'يوجد اختبار قمت به مؤخراً. هل تريد إنشاء اختبار جديد أم استخدام نفس الأسئلة؟'
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              completer.complete(false); // Use the same questions
            },
            child: const Text('نفس الأسئلة'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              completer.complete(true); // Create a new test
            },
            child: const Text('اختبار جديد'),
          ),
        ],
      ),
    );
    
    return completer.future;
  }
  
  // Show error dialog
  void _showErrorDialog(BuildContext context, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('خطأ'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  // Helper method to show error messages
  void _showError(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  // Helper method to generate additional questions when needed
  Future<List<TestQuestion>> _generateAdditionalQuestions({
    required String username,
    required int numberOfQuestions,
    required String difficulty,
  }) async {
    try {
      // Get chat history from database
      final chatMessages = await DatabaseHelper.instance.getChatMessages();
      
      if (chatMessages.isEmpty) {
        return [];
      }
      
      // Create a system message specifically for generating additional questions
      String systemMessage = '''
      أنت نظام توليد اختبارات تعليمية للأطفال (في سن 6-12). استخدم المحادثات التالية لإنشاء أسئلة إضافية بمستوى "$difficulty".
      يجب أن تكون الأسئلة مختلفة تماماً عن الأسئلة السابقة، ومناسبة لعمر الطفل، وواضحة، وذات صلة بالمعلومات في المحادثة.
      قم بإنشاء $numberOfQuestions أسئلة اختيار من متعدد، كل سؤال له 4 خيارات وإجابة واحدة صحيحة.
      ''';
      
      // Add difficulty-specific instructions
      switch (difficulty) {
        case 'سهل':
          systemMessage += '''
          المستوى: سهل
          - استخدم جمل قصيرة وبسيطة
          - اطرح أسئلة مباشرة تتطلب تذكر معلومات محددة
          - تجنب المفاهيم المعقدة أو المجردة
          ''';
          break;
        case 'متوسط':
          systemMessage += '''
          المستوى: متوسط
          - يمكنك استخدام جمل أطول قليلاً
          - اطرح أسئلة تتطلب بعض الفهم البسيط
          - يمكن تضمين بعض المفاهيم الأكثر تعقيداً
          ''';
          break;
        case 'صعب':
          systemMessage += '''
          المستوى: صعب
          - اطرح أسئلة تتطلب التفكير النقدي والتحليل
          - يمكن استخدام تراكيب لغوية أكثر تعقيداً
          - تضمين أسئلة تطبيقية تتطلب فهماً عميقاً للمفاهيم
          ''';
          break;
      }
      
      // Add formatting instructions for the output
      systemMessage += '''
      قدم الاختبار بالتنسيق التالي بالضبط (مهم جداً الالتزام بهذا التنسيق):

      [
        {
          "question": "نص السؤال هنا",
          "options": ["الخيار الأول", "الخيار الثاني", "الخيار الثالث", "الخيار الرابع"],
          "correctOptionIndex": 0 أو 1 أو 2 أو 3
        },
        ...المزيد من الأسئلة
      ]
      ''';
      
      // Prepare chat history context
      final chatContext = chatMessages
          .map((msg) => msg.isUserMessage ? 'المستخدم: ${msg.text}' : 'المساعد: ${msg.text}')
          .join('\n\n');
      
      // Initialize the Gemini model
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.4, // Slightly higher temperature for more variety
          topP: 0.8,
          topK: 40,
          maxOutputTokens: 8192,
        ),
      );
      
      // Generate additional questions using Gemini
      final prompt = '$systemMessage\n\nسياق المحادثة:\n$chatContext';
      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text;
      
      if (responseText == null || responseText.isEmpty) {
        return [];
      }
      
      // Extract the JSON part of the response
      final jsonText = _extractJson(responseText);
      if (jsonText == null) {
        return [];
      }
      
      // Parse the JSON into a list of questions
      final jsonQuestions = testQuestionsFromJson(jsonText);
      
      // Convert to TestQuestion objects
      List<TestQuestion> questions = [];
      final currentTime = DateTime.now().millisecondsSinceEpoch;
      
      for (var jsonQuestion in jsonQuestions) {
        questions.add(TestQuestion(
          question: jsonQuestion.question,
          options: jsonQuestion.options,
          correctOptionIndex: jsonQuestion.correctOptionIndex,
          username: username,
          timestamp: currentTime,
        ));
      }
      
      return questions;
    } catch (e) {
      print('Error generating additional questions: $e');
      return [];
    }
  }

  // Helper method to determine if we need to generate new questions
  Future<bool> _needToGenerateNewQuestions(String username, String difficulty) async {
    try {
      // First check if there are any questions for this difficulty
      final existingQuestions = await DatabaseHelper.instance.getQuestionsByDifficulty(
        username, 
        difficulty,
        1 // Just check if any exist
      );
      
      // If we don't have questions with this difficulty, definitely generate new ones
      if (existingQuestions.isEmpty) {
        return true;
      }
      
      // Check if there have been new chat messages since the last test with this difficulty
      final hasNewMessages = await DatabaseHelper.instance.hasNewMessagesSinceDifficultyTest(
        username,
        difficulty
      );
      
      return hasNewMessages;
    } catch (e) {
      print('Error checking if new questions needed: $e');
      // Default to generating new questions if there's an error
      return true;
    }
  }
}