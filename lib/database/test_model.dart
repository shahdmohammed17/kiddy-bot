class TestQuestion {
  final int? id;
  final String question;
  final List<String> options;
  final int correctOptionIndex;
  final String username;
  final int timestamp;
  final int? testSessionId;

  TestQuestion({
    this.id,
    required this.question,
    required this.options,
    required this.correctOptionIndex,
    required this.username,
    required this.timestamp,
    this.testSessionId,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question': question,
      'options': options.join('||||'), // Using a separator that's unlikely to appear in options
      'correct_option_index': correctOptionIndex,
      'username': username,
      'timestamp': timestamp,
      'test_session_id': testSessionId,
    };
  }

  factory TestQuestion.fromMap(Map<String, dynamic> map) {
    return TestQuestion(
      id: map['id'],
      question: map['question'],
      options: (map['options'] as String).split('||||'),
      correctOptionIndex: map['correct_option_index'],
      username: map['username'],
      timestamp: map['timestamp'],
      testSessionId: map['test_session_id'],
    );
  }
}

class TestSession {
  final int? id;
  final String username;
  final int startTime;
  final int? endTime;
  final int? score;
  final int totalQuestions;
  final bool isCompleted;
  final int? lastChatTimestamp; // Timestamp of the latest chat message when test was created
  final String? difficulty; // Adding difficulty parameter

  TestSession({
    this.id,
    required this.username,
    required this.startTime,
    this.endTime,
    this.score,
    required this.totalQuestions,
    this.isCompleted = false,
    this.lastChatTimestamp,
    this.difficulty,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'start_time': startTime,
      'end_time': endTime,
      'score': score,
      'total_questions': totalQuestions,
      'is_completed': isCompleted ? 1 : 0,
      'last_chat_timestamp': lastChatTimestamp,
      'difficulty': difficulty,
    };
  }

  factory TestSession.fromMap(Map<String, dynamic> map) {
    // Try to get last_chat_timestamp with fallback to last_chat_time
    int? chatTimestamp;
    if (map.containsKey('last_chat_timestamp')) {
      chatTimestamp = map['last_chat_timestamp'];
    } else if (map.containsKey('last_chat_time')) {
      chatTimestamp = map['last_chat_time'];
    }
    
    return TestSession(
      id: map['id'],
      username: map['username'],
      startTime: map['start_time'],
      endTime: map['end_time'],
      score: map['score'],
      totalQuestions: map['total_questions'],
      isCompleted: map['is_completed'] == 1,
      lastChatTimestamp: chatTimestamp,
      difficulty: map['difficulty'],
    );
  }

  TestSession copyWith({
    int? id,
    String? username,
    int? startTime,
    int? endTime,
    int? score,
    int? totalQuestions,
    bool? isCompleted,
    int? lastChatTimestamp,
    String? difficulty,
  }) {
    return TestSession(
      id: id ?? this.id,
      username: username ?? this.username,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      score: score ?? this.score,
      totalQuestions: totalQuestions ?? this.totalQuestions,
      isCompleted: isCompleted ?? this.isCompleted,
      lastChatTimestamp: lastChatTimestamp ?? this.lastChatTimestamp,
      difficulty: difficulty ?? this.difficulty,
    );
  }
}

class UserAnswer {
  final int? id;
  final int questionId;
  final int selectedOptionIndex;
  final int testSessionId;
  final bool isCorrect;

  UserAnswer({
    this.id,
    required this.questionId,
    required this.selectedOptionIndex,
    required this.testSessionId,
    required this.isCorrect,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'question_id': questionId,
      'selected_option_index': selectedOptionIndex,
      'test_session_id': testSessionId,
      'is_correct': isCorrect ? 1 : 0,
    };
  }

  factory UserAnswer.fromMap(Map<String, dynamic> map) {
    return UserAnswer(
      id: map['id'],
      questionId: map['question_id'],
      selectedOptionIndex: map['selected_option_index'],
      testSessionId: map['test_session_id'],
      isCorrect: map['is_correct'] == 1,
    );
  }
}