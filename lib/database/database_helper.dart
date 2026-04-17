import 'dart:async';
import 'dart:io';
import 'package:ai/chat_model.dart';
import 'package:ai/database/test_model.dart';
import 'package:path/path.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart';
import 'package:flutter/widgets.dart';

class DatabaseHelper {
  static final DatabaseHelper instance = DatabaseHelper._init();
  static Database? _database;

  DatabaseHelper._init();

  // Database name
  static const String _databaseName = "chat_database.db";
  static const int _databaseVersion = 4; // Incremented to trigger database upgrade

  // Table names
  static const String tableMessages = 'messages';
  static const String tableTestQuestions = 'test_questions';
  static const String tableTestSessions = 'test_sessions';
  static const String tableUserAnswers = 'user_answers';

  // Column names for the messages table
  static const String columnId = 'id';
  static const String columnText = 'text';
  static const String columnIsUserMessage = 'is_user_message';
  static const String columnHasMedia = 'has_media';
  static const String columnMediaPath = 'media_path';
  static const String columnMediaType = 'media_type';
  static const String columnTimestamp = 'timestamp';
  static const String columnUsername = 'username';

  // Column names for test questions table
  static const String columnQuestion = 'question';
  static const String columnOptions = 'options';
  static const String columnCorrectOptionIndex = 'correct_option_index';
  static const String columnTestSessionId = 'test_session_id';

  // Column names for test sessions table
  static const String columnStartTime = 'start_time';
  static const String columnEndTime = 'end_time';
  static const String columnScore = 'score';
  static const String columnTotalQuestions = 'total_questions';
  static const String columnIsCompleted = 'is_completed';
  static const String columnLastChatTimestamp = 'last_chat_timestamp';
  static const String columnDifficulty = 'difficulty'; // Added difficulty column constant

  // Column names for user answers table
  static const String columnQuestionId = 'question_id';
  static const String columnSelectedOptionIndex = 'selected_option_index';
  static const String columnIsCorrect = 'is_correct';

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDB();
    return _database!;
  }

  Future<Database> _initDB() async {
    Directory documentsDirectory = await getApplicationDocumentsDirectory();
    String path = join(documentsDirectory.path, _databaseName);
    return await openDatabase(
      path,
      version: _databaseVersion,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );
  }

  // Creates the database tables
  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE $tableMessages (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnText TEXT NOT NULL,
        $columnIsUserMessage INTEGER NOT NULL,
        $columnHasMedia INTEGER DEFAULT 0,
        $columnMediaPath TEXT,
        $columnMediaType TEXT,
        $columnTimestamp INTEGER NOT NULL,
        $columnUsername TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableTestSessions (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnUsername TEXT NOT NULL,
        $columnStartTime INTEGER NOT NULL,
        $columnEndTime INTEGER,
        $columnScore INTEGER,
        $columnTotalQuestions INTEGER NOT NULL,
        $columnIsCompleted INTEGER DEFAULT 0,
        $columnLastChatTimestamp INTEGER,
        $columnDifficulty TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableTestQuestions (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnQuestion TEXT NOT NULL,
        $columnOptions TEXT NOT NULL,
        $columnCorrectOptionIndex INTEGER NOT NULL,
        $columnUsername TEXT NOT NULL,
        $columnTimestamp INTEGER NOT NULL,
        $columnTestSessionId INTEGER,
        FOREIGN KEY ($columnTestSessionId) REFERENCES $tableTestSessions ($columnId) ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE $tableUserAnswers (
        $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
        $columnQuestionId INTEGER NOT NULL,
        $columnSelectedOptionIndex INTEGER NOT NULL,
        $columnTestSessionId INTEGER NOT NULL,
        $columnIsCorrect INTEGER NOT NULL,
        FOREIGN KEY ($columnQuestionId) REFERENCES $tableTestQuestions ($columnId) ON DELETE CASCADE,
        FOREIGN KEY ($columnTestSessionId) REFERENCES $tableTestSessions ($columnId) ON DELETE CASCADE
      )
    ''');
  }

  // Handles database version upgrades
  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    // Create test-related tables if they don't exist
    if (oldVersion < 2) {
      try {
        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableTestSessions (
            $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
            $columnUsername TEXT NOT NULL,
            $columnStartTime INTEGER NOT NULL,
            $columnEndTime INTEGER,
            $columnScore INTEGER,
            $columnTotalQuestions INTEGER NOT NULL,
            $columnIsCompleted INTEGER DEFAULT 0,
            $columnLastChatTimestamp INTEGER
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableTestQuestions (
            $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
            $columnQuestion TEXT NOT NULL,
            $columnOptions TEXT NOT NULL,
            $columnCorrectOptionIndex INTEGER NOT NULL,
            $columnUsername TEXT NOT NULL,
            $columnTimestamp INTEGER NOT NULL,
            $columnTestSessionId INTEGER,
            FOREIGN KEY ($columnTestSessionId) REFERENCES $tableTestSessions ($columnId) ON DELETE CASCADE
          )
        ''');

        await db.execute('''
          CREATE TABLE IF NOT EXISTS $tableUserAnswers (
            $columnId INTEGER PRIMARY KEY AUTOINCREMENT,
            $columnQuestionId INTEGER NOT NULL,
            $columnSelectedOptionIndex INTEGER NOT NULL,
            $columnTestSessionId INTEGER NOT NULL,
            $columnIsCorrect INTEGER NOT NULL,
            FOREIGN KEY ($columnQuestionId) REFERENCES $tableTestQuestions ($columnId) ON DELETE CASCADE,
            FOREIGN KEY ($columnTestSessionId) REFERENCES $tableTestSessions ($columnId) ON DELETE CASCADE
          )
        ''');
      } catch (e) {
        print("Error creating test tables: $e");
      }
    }
    
    // Fix for the last_chat_time vs last_chat_timestamp issue
    if (oldVersion < 3) {
      try {
        // Check if the test_sessions table exists
        var tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='$tableTestSessions'");
        if (tables.isNotEmpty) {
          // Check if last_chat_timestamp column exists
          var columns = await db.rawQuery('PRAGMA table_info($tableTestSessions)');
          bool hasLastChatTimestamp = columns.any((col) => col['name'] == columnLastChatTimestamp);
          
          // Add the column if it doesn't exist
          if (!hasLastChatTimestamp) {
            await db.execute('ALTER TABLE $tableTestSessions ADD COLUMN $columnLastChatTimestamp INTEGER');
          }
          
          // Check if there's a wrong column named 'last_chat_time'
          bool hasLastChatTime = columns.any((col) => col['name'] == 'last_chat_time');
          
          // If both columns exist, migrate data from last_chat_time to last_chat_timestamp
          if (hasLastChatTime && hasLastChatTimestamp) {
            await db.execute('UPDATE $tableTestSessions SET $columnLastChatTimestamp = last_chat_time WHERE last_chat_time IS NOT NULL');
          }
        }
      } catch (e) {
        print("Error updating last_chat_timestamp column: $e");
      }
    }
    
    // Add missing difficulty column for test sessions
    if (oldVersion < 4) {
      try {
        // Check if the test_sessions table exists
        var tables = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='$tableTestSessions'");
        if (tables.isNotEmpty) {
          // Check if difficulty column already exists
          var columns = await db.rawQuery('PRAGMA table_info($tableTestSessions)');
          bool hasDifficultyColumn = columns.any((col) => col['name'] == columnDifficulty);
          
          // Add the column if it doesn't exist
          if (!hasDifficultyColumn) {
            await db.execute('ALTER TABLE $tableTestSessions ADD COLUMN $columnDifficulty TEXT');
            print("Successfully added difficulty column to test_sessions table");
          }
        }
      } catch (e) {
        print("Error adding difficulty column: $e");
      }
    }
  }

  // Insert a message into the database
  Future<int> insertMessage(ChatMessageDB message) async {
    final db = await instance.database;
    return await db.insert(tableMessages, message.toMap());
  }

  // Get all messages for a specific user
  Future<List<ChatMessageDB>> getMessages(String username) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableMessages,
      where: '$columnUsername = ?',
      whereArgs: [username],
      orderBy: '$columnTimestamp ASC',
    );

    return List.generate(maps.length, (i) {
      return ChatMessageDB.fromMap(maps[i]);
    });
  }

  // Delete all messages for a specific user
  Future<int> deleteAllMessages(String username) async {
    final db = await instance.database;
    return await db.delete(
      tableMessages,
      where: '$columnUsername = ?',
      whereArgs: [username],
    );
  }

  // Test Session Methods
  
  // Create a new test session
  Future<int> createTestSession(TestSession session) async {
    final db = await instance.database;
    
    try {
      // Check if the columns exist before trying to use them
      var columns = await db.rawQuery('PRAGMA table_info($tableTestSessions)');
      bool hasLastChatTimestamp = columns.any((col) => col['name'] == columnLastChatTimestamp);
      bool hasDifficultyColumn = columns.any((col) => col['name'] == columnDifficulty);
      
      // Get the timestamp of the latest chat message
      final latestChatTimestamp = await getLatestChatTimestamp(session.username);
      
      // Add the latest chat timestamp and difficulty to the session data
      final sessionData = session.toMap();
      
      // Only include the columns if they exist in the database
      if (hasLastChatTimestamp) {
        sessionData[columnLastChatTimestamp] = latestChatTimestamp;
      } else {
        // If the column doesn't exist, try to create it
        try {
          await db.execute('ALTER TABLE $tableTestSessions ADD COLUMN $columnLastChatTimestamp INTEGER');
          sessionData[columnLastChatTimestamp] = latestChatTimestamp;
        } catch (e) {
          print("Error adding last_chat_timestamp column: $e");
          // Remove the column from the data if we couldn't add it
          sessionData.remove(columnLastChatTimestamp);
        }
      }
      
      // Check if difficulty column exists before using it
      if (!hasDifficultyColumn) {
        // Try to add the column if it doesn't exist
        try {
          await db.execute('ALTER TABLE $tableTestSessions ADD COLUMN $columnDifficulty TEXT');
          print("Successfully added difficulty column to test_sessions table during session creation");
        } catch (e) {
          print("Error adding difficulty column during session creation: $e");
          // Remove the difficulty from the data if we couldn't add the column
          sessionData.remove(columnDifficulty);
        }
      }
      
      return await db.insert(tableTestSessions, sessionData);
    } catch (e) {
      print("Error creating test session: $e");
      
      // Last resort fallback - try to insert without the problematic columns
      final bareSessionData = {
        'username': session.username,
        'start_time': session.startTime,
        'total_questions': session.totalQuestions,
        'is_completed': session.isCompleted ? 1 : 0,
      };
      
      return await db.insert(tableTestSessions, bareSessionData);
    }
  }

  // Get a test session by its ID
  Future<TestSession?> getTestSession(int id) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableTestSessions,
      where: '$columnId = ?',
      whereArgs: [id],
    );

    if (maps.isEmpty) return null;
    return TestSession.fromMap(maps.first);
  }

  // Update a test session (e.g., to mark it as completed or update score)
  Future<int> updateTestSession(TestSession session) async {
    final db = await instance.database;
    
    // Check if the difficulty column exists before trying to update
    var columns = await db.rawQuery('PRAGMA table_info($tableTestSessions)');
    bool hasDifficultyColumn = columns.any((col) => col['name'] == columnDifficulty);
    
    // Create a map with only the columns that exist in the database
    final Map<String, dynamic> sessionMap = {
      'id': session.id,
      'username': session.username,
      'start_time': session.startTime,
      'end_time': session.endTime,
      'score': session.score,
      'total_questions': session.totalQuestions,
      'is_completed': session.isCompleted ? 1 : 0,
    };
    
    // Add the last_chat_timestamp if it exists in the database
    bool hasLastChatTimestamp = columns.any((col) => col['name'] == columnLastChatTimestamp);
    if (hasLastChatTimestamp) {
      sessionMap[columnLastChatTimestamp] = session.lastChatTimestamp;
    }
    
    // Only add difficulty if the column exists in the database
    if (hasDifficultyColumn && session.difficulty != null) {
      sessionMap[columnDifficulty] = session.difficulty;
    }
    
    return await db.update(
      tableTestSessions,
      sessionMap,
      where: '$columnId = ?',
      whereArgs: [session.id],
    );
  }

  // Get the latest incomplete test session for a user
  Future<TestSession?> getLatestIncompleteTestSession(String username) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableTestSessions,
      where: '$columnUsername = ? AND $columnIsCompleted = ?',
      whereArgs: [username, 0],
      orderBy: '$columnStartTime DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return TestSession.fromMap(maps[0]);
  }

  // Get latest completed test session for a user
  Future<TestSession?> getLatestCompletedTestSession(String username) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableTestSessions,
      where: '$columnUsername = ? AND $columnIsCompleted = ?',
      whereArgs: [username, 1],
      orderBy: '$columnStartTime DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return TestSession.fromMap(maps[0]);
  }

  // Get recent completed test session from the last hour
  Future<TestSession?> getRecentCompletedTestSession(String username) async {
    final db = await instance.database;
    final oneHourAgo = DateTime.now().subtract(const Duration(hours: 1)).millisecondsSinceEpoch;
    
    final List<Map<String, dynamic>> maps = await db.query(
      tableTestSessions,
      where: '$columnUsername = ? AND $columnIsCompleted = ? AND $columnEndTime > ?',
      whereArgs: [username, 1, oneHourAgo],
      orderBy: '$columnEndTime DESC',
      limit: 1,
    );

    if (maps.isEmpty) return null;
    return TestSession.fromMap(maps[0]);
  }

  // Insert a test session and return its id
  Future<int> insertTestSession(TestSession session) async {
    // Reuse the existing createTestSession method
    return await createTestSession(session);
  }

  // Get all test sessions for a specific user
  Future<List<TestSession>> getUserTestSessions(String username) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableTestSessions,
      where: '$columnUsername = ?',
      whereArgs: [username],
      orderBy: '$columnStartTime DESC',
    );

    return List.generate(maps.length, (i) {
      return TestSession.fromMap(maps[i]);
    });
  }

  // Test Question Methods

  // Insert a test question
  Future<int> insertTestQuestion(TestQuestion question) async {
    final db = await instance.database;
    return await db.insert(tableTestQuestions, question.toMap());
  }

  // Insert a question and return its id
  Future<int> insertQuestion(TestQuestion question) async {
    // Reuse the existing insertTestQuestion method
    return await insertTestQuestion(question);
  }

  // Insert multiple test questions
  Future<void> insertTestQuestions(List<TestQuestion> questions) async {
    final db = await instance.database;
    final batch = db.batch();
    
    for (var question in questions) {
      batch.insert(tableTestQuestions, question.toMap());
    }
    
    await batch.commit(noResult: true);
  }

  // Get questions for a specific test session
  Future<List<TestQuestion>> getTestSessionQuestions(int testSessionId) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableTestQuestions,
      where: '$columnTestSessionId = ?',
      whereArgs: [testSessionId],
    );

    return List.generate(maps.length, (i) {
      return TestQuestion.fromMap(maps[i]);
    });
  }

  // Get questions from completed tests by difficulty
  Future<List<TestQuestion>> getQuestionsByDifficulty(String username, String difficulty, int limit) async {
    final db = await instance.database;
    
    try {
      // First check if difficulty column exists
      final columns = await db.rawQuery('PRAGMA table_info($tableTestSessions)');
      final hasDifficultyColumn = columns.any((col) => col['name'] == columnDifficulty);
      
      List<Map<String, dynamic>> sessionMaps;
      
      if (hasDifficultyColumn) {
        // If difficulty column exists, include it in the query
        sessionMaps = await db.query(
          tableTestSessions,
          where: '$columnUsername = ? AND $columnIsCompleted = ? AND $columnDifficulty = ?',
          whereArgs: [username, 1, difficulty],
          orderBy: '$columnEndTime DESC',
          limit: 1, // Get the most recent session with this difficulty
        );
      } else {
        // Otherwise, just query by username and completion status
        sessionMaps = await db.query(
          tableTestSessions,
          where: '$columnUsername = ? AND $columnIsCompleted = ?',
          whereArgs: [username, 1],
          orderBy: '$columnEndTime DESC',
          limit: 1,
        );
        
        // Log that the difficulty column is missing
        print('Warning: difficulty column is missing in test_sessions table');
      }
      
      if (sessionMaps.isEmpty) {
        return [];
      }
      
      // Get the session ID
      final sessionId = sessionMaps[0][columnId];
      
      // Get questions from that session
      final List<Map<String, dynamic>> questionMaps = await db.query(
        tableTestQuestions,
        where: '$columnTestSessionId = ?',
        whereArgs: [sessionId],
        limit: limit,
      );
      
      return questionMaps.map((map) => TestQuestion.fromMap(map)).toList();
    } catch (e) {
      print('Error getting questions by difficulty: $e');
      return [];
    }
  }
  
  // Check if we have new messages since last test with specific difficulty
  Future<bool> hasNewMessagesSinceDifficultyTest(String username, String difficulty) async {
    final db = await instance.database;
    
    try {
      // First check if difficulty column exists
      final columns = await db.rawQuery('PRAGMA table_info($tableTestSessions)');
      final hasDifficultyColumn = columns.any((col) => col['name'] == columnDifficulty);
      
      List<Map<String, dynamic>> sessionMaps;
      
      if (hasDifficultyColumn) {
        // If difficulty column exists, include it in the query
        sessionMaps = await db.query(
          tableTestSessions,
          where: '$columnUsername = ? AND $columnIsCompleted = ? AND $columnDifficulty = ?',
          whereArgs: [username, 1, difficulty],
          orderBy: '$columnEndTime DESC',
          limit: 1,
        );
      } else {
        // Otherwise, just query by username and completion status
        sessionMaps = await db.query(
          tableTestSessions,
          where: '$columnUsername = ? AND $columnIsCompleted = ?',
          whereArgs: [username, 1],
          orderBy: '$columnEndTime DESC',
          limit: 1,
        );
        
        // Log that the difficulty column is missing
        print('Warning: difficulty column is missing in test_sessions table');
      }
      
      if (sessionMaps.isEmpty) {
        return true; // No test with this difficulty, so generate new questions
      }
      
      final lastChatTimestamp = sessionMaps[0][columnLastChatTimestamp];
      
      // If there's no timestamp stored, assume we need new questions
      if (lastChatTimestamp == null) {
        return true;
      }
      
      // Check if there are newer messages
      final result = await db.rawQuery(
        '''
        SELECT COUNT(*) as count FROM $tableMessages 
        WHERE $columnUsername = ? AND $columnTimestamp > ?
        ''',
        [username, lastChatTimestamp]
      );
      
      if (result.isNotEmpty && result[0]['count'] != null) {
        return (result[0]['count'] as int) > 0;
      }
      
      return true; // Default to generating new questions if uncertain
    } catch (e) {
      print('Error checking if new messages since difficulty test: $e');
      return true; // Default to generating new questions if there's an error
    }
  }

  // User Answer Methods

  // Save a user's answer to a question
  Future<int> saveUserAnswer(UserAnswer answer) async {
    final db = await instance.database;
    return await db.insert(tableUserAnswers, answer.toMap());
  }

  // Get all answers for a specific test session
  Future<List<UserAnswer>> getTestSessionAnswers(int testSessionId) async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableUserAnswers,
      where: '$columnTestSessionId = ?',
      whereArgs: [testSessionId],
    );

    return List.generate(maps.length, (i) {
      return UserAnswer.fromMap(maps[i]);
    });
  }

  // Get chat messages content for test generation
  // This method combines both user and AI messages to provide context for test generation
  Future<String> getChatContentForTestGeneration(String username, {int limit = 20}) async {
    final db = await instance.database;
    // Getting only text messages, ignoring media
    final List<Map<String, dynamic>> maps = await db.query(
      tableMessages,
      columns: [columnText, columnIsUserMessage],
      where: '$columnUsername = ? AND $columnHasMedia = ?',
      whereArgs: [username, 0],
      orderBy: '$columnTimestamp DESC',
      limit: limit,
    );

    if (maps.isEmpty) {
      return "";
    }

    // Build a conversation string with roles
    StringBuffer conversation = StringBuffer();
    for (int i = maps.length - 1; i >= 0; i--) {
      final bool isUserMessage = maps[i][columnIsUserMessage] == 1;
      final String role = isUserMessage ? "الطفل" : "المساعد الذكي";
      conversation.write("$role: ${maps[i][columnText]}\n\n");
    }
    
    return conversation.toString();
  }
  
  // Get chat messages for test generation
  Future<List<ChatMessageDB>> getChatMessages() async {
    final db = await instance.database;
    final List<Map<String, dynamic>> maps = await db.query(
      tableMessages,
      orderBy: '$columnTimestamp ASC',
    );

    return List.generate(maps.length, (i) {
      return ChatMessageDB.fromMap(maps[i]);
    });
  }

  // Get timestamp of the latest chat message for a user
  Future<int?> getLatestChatTimestamp(String username) async {
    final db = await instance.database;
    final result = await db.rawQuery(
      'SELECT MAX($columnTimestamp) as latest_timestamp FROM $tableMessages WHERE $columnUsername = ?',
      [username]
    );
    
    if (result.isNotEmpty && result[0]['latest_timestamp'] != null) {
      return result[0]['latest_timestamp'] as int;
    }
    return null;
  }
  
  // Check if there are new chat messages since the last test
  Future<bool> hasNewChatMessagesSinceLastTest(String username) async {
    final latestTest = await getLatestCompletedTestSession(username);
    
    // If no tests have been completed, we should create a new test
    if (latestTest == null || latestTest.lastChatTimestamp == null) {
      return true;
    }
    
    final db = await instance.database;
    final result = await db.rawQuery(
      '''
      SELECT COUNT(*) as count FROM $tableMessages 
      WHERE $columnUsername = ? AND $columnTimestamp > ?
      ''',
      [username, latestTest.lastChatTimestamp]
    );
    
    if (result.isNotEmpty && result[0]['count'] != null) {
      return (result[0]['count'] as int) > 0;
    }
    return false;
  }

  // Close the database
  Future close() async {
    final db = await instance.database;
    db.close();
  }
}

// Extended version of ChatMessage that supports database operations
class ChatMessageDB {
  final int? id;
  final String text;
  final bool isUserMessage;
  final bool hasMedia;
  final String? mediaPath;
  final String? mediaType; // 'image', 'audio', 'video'
  final int timestamp;
  final String username;

  ChatMessageDB({
    this.id,
    required this.text,
    required this.isUserMessage,
    this.hasMedia = false,
    this.mediaPath,
    this.mediaType,
    required this.timestamp,
    required this.username,
  });

  // Convert a ChatMessageDB object into a Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': text,
      'is_user_message': isUserMessage ? 1 : 0,
      'has_media': hasMedia ? 1 : 0,
      'media_path': mediaPath,
      'media_type': mediaType,
      'timestamp': timestamp,
      'username': username,
    };
  }

  // Convert a Map into a ChatMessageDB object
  factory ChatMessageDB.fromMap(Map<String, dynamic> map) {
    return ChatMessageDB(
      id: map['id'],
      text: map['text'],
      isUserMessage: map['is_user_message'] == 1,
      hasMedia: map['has_media'] == 1,
      mediaPath: map['media_path'],
      mediaType: map['media_type'],
      timestamp: map['timestamp'],
      username: map['username'],
    );
  }

  // Create a copy of this message with updated fields
  ChatMessageDB copyWith({
    int? id,
    String? text,
    bool? isUserMessage,
    bool? hasMedia,
    String? mediaPath,
    String? mediaType,
    int? timestamp,
    String? username,
  }) {
    return ChatMessageDB(
      id: id ?? this.id,
      text: text ?? this.text,
      isUserMessage: isUserMessage ?? this.isUserMessage,
      hasMedia: hasMedia ?? this.hasMedia,
      mediaPath: mediaPath ?? this.mediaPath,
      mediaType: mediaType ?? this.mediaType,
      timestamp: timestamp ?? this.timestamp,
      username: username ?? this.username,
    );
  }

  // Convert ChatMessageDB to ChatMessage for UI display
  ChatMessage toChatMessage() {
    return ChatMessage(
      text: text,
      isUserMessage: isUserMessage,
      // We'll handle mediaWidget separately when loading messages
    );
  }
}