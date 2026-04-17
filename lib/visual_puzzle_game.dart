import 'dart:math';
import 'package:flutter/material.dart';

class VisualPuzzleGame extends StatefulWidget {
  final String title;
  final Color color;
  final IconData icon;
  final String gameType;

  const VisualPuzzleGame({
    Key? key,
    required this.title,
    required this.color,
    required this.icon,
    required this.gameType,
  }) : super(key: key);

  @override
  State<VisualPuzzleGame> createState() => _VisualPuzzleGameState();
}

class _VisualPuzzleGameState extends State<VisualPuzzleGame> with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  bool _gameCompleted = false;
  int _score = 0;
  int _level = 1;
  final Random _random = Random();
  
  // Game state variables
  List<GameItem>? _items;
  GameItem? _selectedItem;
  List<GameItem>? _matchedItems;
  String _currentDefinition = '';
  
  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _loadGame();
  }
  
  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }
  
  void _loadGame() {
    setState(() {
      switch (widget.gameType) {
        case 'memory':
          _initMemoryGame();
          break;
        case 'shapes':
          _initShapeMatchingGame();
          break;
        case 'puzzle':
          _initPuzzleGame();
          break;
        case 'coloring':
          _initColoringGame();
          break;
        case 'sorting':
          _initSortingGame();
          break;
        case 'vocabulary':
          _initVocabularyGame();
          break;
        case 'math':
          _initMathGame();
          break;
        case 'alphabet':
          _initAlphabetGame();
          break;
        case 'pattern':
          _initPatternGame();
          break;
        default:
          _initMemoryGame();
      }
    });
  }
  
  void _initMemoryGame() {
    // Memory matching game
    final colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
    ];
    
    // Create pairs of items
    List<GameItem> allItems = [];
    for (int i = 0; i < min(8, colors.length); i++) {
      final emoji = _getEmojiForIndex(i);
      
      // Create a pair with the same emoji
      for (int j = 0; j < 2; j++) {
        allItems.add(
          GameItem(
            id: '${i}_$j',
            emoji: emoji,
            color: colors[i],
            isVisible: false,
            isMatched: false,
            value: i,
          ),
        );
      }
    }
    
    // Shuffle the items
    allItems.shuffle();
    
    _items = allItems;
    _matchedItems = [];
  }
  
  void _initShapeMatchingGame() {
    // Shape matching game
    final shapes = ['⭐️', '🔶', '⚫️', '🔴', '🟦', '⬛️', '🟢', '🟣'];
    List<GameItem> gameItems = [];
    
    // Create shape items
    for (int i = 0; i < shapes.length; i++) {
      gameItems.add(
        GameItem(
          id: 'shape_$i',
          emoji: shapes[i],
          color: _getColorForIndex(i),
          isVisible: true,
          isMatched: false,
          value: i,
        ),
      );
    }
    
    // Create matching slots
    for (int i = 0; i < shapes.length; i++) {
      gameItems.add(
        GameItem(
          id: 'slot_$i',
          emoji: '⬜️',
          color: Colors.grey.withOpacity(0.3),
          isVisible: true,
          isMatched: false,
          value: i,
          isSlot: true,
        ),
      );
    }
    
    gameItems.shuffle();
    _items = gameItems;
    _matchedItems = [];
  }
  
  void _initPuzzleGame() {
    // Simple puzzle game (3x3 grid with one empty slot)
    List<GameItem> puzzleItems = [];
    
    for (int i = 0; i < 8; i++) {
      puzzleItems.add(
        GameItem(
          id: 'puzzle_$i',
          emoji: '${i + 1}',
          color: widget.color.withOpacity(0.7),
          isVisible: true,
          isMatched: false,
          value: i,
        ),
      );
    }
    
    // Add empty item
    puzzleItems.add(
      GameItem(
        id: 'empty',
        emoji: '',
        color: Colors.transparent,
        isVisible: true,
        isMatched: false,
        value: 8,
        isEmpty: true,
      ),
    );
    
    // Shuffle the puzzle (ensure it's solvable)
    do {
      puzzleItems.shuffle();
    } while (!_isPuzzleSolvable(puzzleItems));
    
    _items = puzzleItems;
  }
  
  void _initColoringGame() {
    // Simple coloring game
    List<GameItem> coloringItems = [];
    final List<String> shapes = ['🌟', '🌈', '🌺', '🦁', '🐢', '🐬', '🦋', '🌴'];
    
    for (int i = 0; i < shapes.length; i++) {
      coloringItems.add(
        GameItem(
          id: 'color_$i',
          emoji: shapes[i],
          color: Colors.grey.withOpacity(0.3),
          isVisible: true,
          isMatched: false,
          value: i,
          isColored: false,
        ),
      );
    }
    
    _items = coloringItems;
    _matchedItems = [];
  }
  
  void _initSortingGame() {
    // Sorting game (by size, color, or shape)
    List<GameItem> sortItems = [];
    final List<String> emojis = ['🐁', '🐈', '🐕', '🐎', '🐘', '🦕'];
    
    for (int i = 0; i < emojis.length; i++) {
      sortItems.add(
        GameItem(
          id: 'sort_$i',
          emoji: emojis[i],
          color: _getColorForIndex(i % 3),
          isVisible: true,
          isMatched: false,
          value: i,
        ),
      );
    }
    
    sortItems.shuffle();
    _items = sortItems;
  }
  
  void _initVocabularyGame() {
    // Vocabulary matching game with words and images
    final List<Map<String, dynamic>> wordPairs = [
      {'word': 'شمس', 'emoji': '☀️', 'definition': 'نجم مضيء في السماء'},
      {'word': 'قمر', 'emoji': '🌙', 'definition': 'جرم سماوي يدور حول الأرض'},
      {'word': 'بحر', 'emoji': '🌊', 'definition': 'مساحة كبيرة من الماء المالح'},
      {'word': 'شجرة', 'emoji': '🌳', 'definition': 'نبات كبير له جذع وأغصان'},
      {'word': 'سمكة', 'emoji': '🐠', 'definition': 'حيوان مائي يعيش في الماء'},
      {'word': 'كتاب', 'emoji': '📚', 'definition': 'مجموعة من الصفحات المطبوعة'},
      {'word': 'قلم', 'emoji': '✏️', 'definition': 'أداة للكتابة'},
      {'word': 'منزل', 'emoji': '🏠', 'definition': 'مبنى يعيش فيه الناس'},
    ];
    
    List<GameItem> vocabItems = [];
    
    // Create word cards
    for (int i = 0; i < wordPairs.length; i++) {
      vocabItems.add(
        GameItem(
          id: 'word_$i',
          emoji: wordPairs[i]['emoji'],
          text: wordPairs[i]['word'],
          color: _getColorForIndex(i),
          isVisible: true,
          isMatched: false,
          value: i,
          definition: wordPairs[i]['definition'],
        ),
      );
    }
    
    // Shuffle the items
    vocabItems.shuffle();
    
    _items = vocabItems;
    _matchedItems = [];
    _currentDefinition = '';
  }
  
  void _initMathGame() {
    // Math game with simple arithmetic problems
    List<GameItem> mathItems = [];
    final List<Map<String, dynamic>> mathProblems = [
      {'problem': '٢ + ٣ = ?', 'answer': '٥', 'solution': 5},
      {'problem': '٧ - ٤ = ?', 'answer': '٣', 'solution': 3},
      {'problem': '٢ × ٣ = ?', 'answer': '٦', 'solution': 6},
      {'problem': '١ + ١ = ?', 'answer': '٢', 'solution': 2},
      {'problem': '٩ - ٣ = ?', 'answer': '٦', 'solution': 6},
      {'problem': '٤ + ٤ = ?', 'answer': '٨', 'solution': 8},
      {'problem': '٥ - ٢ = ?', 'answer': '٣', 'solution': 3},
      {'problem': '٦ + ٠ = ?', 'answer': '٦', 'solution': 6},
    ];
    
    // Create pairs of problems and answers
    for (int i = 0; i < mathProblems.length; i++) {
      // Problem card
      mathItems.add(
        GameItem(
          id: 'problem_$i',
          text: mathProblems[i]['problem'],
          color: _getColorForIndex(i),
          isVisible: true,
          isMatched: false,
          value: i,
          emoji: '❓',
        ),
      );
      
      // Answer card
      mathItems.add(
        GameItem(
          id: 'answer_$i',
          text: mathProblems[i]['answer'],
          color: Colors.grey.shade200,
          isVisible: true,
          isMatched: false,
          value: i,
          emoji: '🔢',
        ),
      );
    }
    
    // Shuffle only the answers
    final problems = mathItems.where((item) => item.id.startsWith('problem')).toList();
    final answers = mathItems.where((item) => item.id.startsWith('answer')).toList();
    answers.shuffle();
    
    _items = [...problems, ...answers];
    _matchedItems = [];
  }
  
  void _initAlphabetGame() {
    // Arabic alphabet learning game
    List<GameItem> alphabetItems = [];
    final List<Map<String, dynamic>> letters = [
      {'letter': 'أ', 'word': 'أرنب', 'emoji': '🐰'},
      {'letter': 'ب', 'word': 'بطة', 'emoji': '🦆'},
      {'letter': 'ت', 'word': 'تفاح', 'emoji': '🍎'},
      {'letter': 'ث', 'word': 'ثعلب', 'emoji': '🦊'},
      {'letter': 'ج', 'word': 'جمل', 'emoji': '🐪'},
      {'letter': 'ح', 'word': 'حصان', 'emoji': '🐎'},
      {'letter': 'خ', 'word': 'خروف', 'emoji': '🐑'},
      {'letter': 'د', 'word': 'دب', 'emoji': '🐻'},
    ];
    
    for (int i = 0; i < letters.length; i++) {
      alphabetItems.add(
        GameItem(
          id: 'letter_$i',
          emoji: letters[i]['letter'],
          text: letters[i]['word'],
          color: _getColorForIndex(i),
          isVisible: true,
          isMatched: false,
          value: i,
          definition: 'اضغط على الحرف ${letters[i]['letter']} مع كلمة ${letters[i]['word']} ${letters[i]['emoji']}',
        ),
      );
    }
    
    _items = alphabetItems;
    _matchedItems = [];
    _currentDefinition = 'اضغط على حرف لمعرفة الكلمة المرتبطة به';
  }
  
  void _initPatternGame() {
    // Pattern recognition game
    List<GameItem> patternItems = [];
    
    final List<List<String>> patterns = [
      ['🔴', '🔵', '🔴', '🔵', '?'], // Red, Blue pattern
      ['🔺', '🔻', '🔺', '🔻', '?'], // Up, Down pattern
      ['🌞', '🌙', '🌞', '🌙', '?'], // Sun, Moon pattern
      ['👏', '👍', '👏', '👍', '?'], // Clap, Thumbs up pattern
      ['🐱', '🐶', '🐱', '🐶', '?'], // Cat, Dog pattern
      ['🍎', '🍌', '🍎', '🍌', '?'], // Apple, Banana pattern
    ];
    
    final List<List<String>> options = [
      ['🔴', '🔵', '🟢', '⚫️'],
      ['🔺', '🔻', '◼️', '🔶'],
      ['🌞', '🌙', '⭐', '☁️'],
      ['👏', '👍', '👌', '✌️'],
      ['🐱', '🐶', '🐰', '🐵'],
      ['🍎', '🍌', '🍇', '🍊'],
    ];
    
    for (int i = 0; i < patterns.length; i++) {
      // Pattern display
      patternItems.add(
        GameItem(
          id: 'pattern_$i',
          text: patterns[i].join(' '),
          color: _getColorForIndex(i),
          isVisible: true,
          isMatched: false,
          value: i,
          emoji: '🔍',
        ),
      );
      
      // Options for this pattern
      for (int j = 0; j < options[i].length; j++) {
        patternItems.add(
          GameItem(
            id: 'option_${i}_$j',
            emoji: options[i][j],
            color: Colors.grey.shade200,
            isVisible: true,
            isMatched: false,
            value: i * 10 + j,
            isCorrect: j == 0, // First option is always correct in this example
          ),
        );
      }
    }
    
    _items = patternItems;
    _matchedItems = [];
  }
  
  Color _getColorForIndex(int index) {
    final colors = [
      Colors.red.shade300, 
      Colors.blue.shade300, 
      Colors.green.shade300,
      Colors.orange.shade300,
      Colors.purple.shade300,
      Colors.teal.shade300,
      Colors.pink.shade300,
      Colors.amber.shade300,
    ];
    return colors[index % colors.length];
  }
  
  String _getEmojiForIndex(int index) {
    final emojis = ['🍎', '🍌', '🍉', '🍇', '🍊', '🍓', '🥝', '🍍'];
    return emojis[index % emojis.length];
  }
  
  // Check if a sliding puzzle is solvable
  bool _isPuzzleSolvable(List<GameItem> puzzle) {
    // For a 3x3 puzzle, count the number of inversions
    int inversions = 0;
    int emptyPosition = 0;
    
    for (int i = 0; i < puzzle.length; i++) {
      if (puzzle[i].isEmpty) {
        emptyPosition = i;
        continue;
      }
      
      for (int j = i + 1; j < puzzle.length; j++) {
        if (!puzzle[j].isEmpty && puzzle[i].value > puzzle[j].value) {
          inversions++;
        }
      }
    }
    
    // For a 3x3 puzzle, if the empty tile is in an even row counting from the bottom,
    // the puzzle is solvable if the number of inversions is odd
    int emptyRow = emptyPosition ~/ 3;
    int emptyRowFromBottom = 2 - emptyRow;
    
    if (emptyRowFromBottom % 2 == 0) {
      return inversions % 2 == 1;
    } else {
      return inversions % 2 == 0;
    }
  }
  
  void _onItemTap(GameItem item) {
    if (_gameCompleted) return;
    
    switch (widget.gameType) {
      case 'memory':
        _handleMemoryGameTap(item);
        break;
      case 'shapes':
        _handleShapeMatchingTap(item);
        break;
      case 'puzzle':
        _handlePuzzleTap(item);
        break;
      case 'coloring':
        _handleColoringTap(item);
        break;
      case 'sorting':
        _handleSortingTap(item);
        break;
      case 'vocabulary':
        _handleVocabularyTap(item);
        break;
      case 'math':
        _handleMathGameTap(item);
        break;
      case 'alphabet':
        _handleAlphabetGameTap(item);
        break;
      case 'pattern':
        _handlePatternGameTap(item);
        break;
    }
  }
  
  void _handleMemoryGameTap(GameItem item) {
    // If the item is already matched or visible, do nothing
    if (item.isMatched || item.isVisible) return;
    
    if (_selectedItem == null) {
      // First selection
      setState(() {
        item.isVisible = true;
        _selectedItem = item;
      });
    } else {
      // Second selection
      setState(() {
        item.isVisible = true;
      });
      
      Future.delayed(const Duration(milliseconds: 500), () {
        setState(() {
          if (_selectedItem!.value == item.value) {
            // Match found
            _selectedItem!.isMatched = true;
            item.isMatched = true;
            _matchedItems!.add(item);
            _matchedItems!.add(_selectedItem!);
            _score += 10;
            
            // Check if all items are matched
            if (_matchedItems!.length == _items!.length) {
              _gameCompleted = true;
              _level++;
              _showCompletionDialog();
            }
          } else {
            // No match
            _selectedItem!.isVisible = false;
            item.isVisible = false;
          }
          _selectedItem = null;
        });
      });
    }
  }
  
  void _handleShapeMatchingTap(GameItem item) {
    // Can only select shapes, not slots
    if (item.isSlot || item.isMatched) return;
    
    setState(() {
      if (_selectedItem == null) {
        _selectedItem = item;
        item.isSelected = true;
      } else {
        // Find the matching slot
        final targetSlot = _items!.firstWhere(
          (element) => element.isSlot && element.value == item.value,
          orElse: () => _items!.first,
        );
        
        if (!targetSlot.isMatched) {
          targetSlot.emoji = item.emoji;
          targetSlot.color = item.color.withOpacity(0.7);
          targetSlot.isMatched = true;
          item.isMatched = true;
          _matchedItems!.add(item);
          _matchedItems!.add(targetSlot);
          _score += 5;
          
          // Check if all shapes are matched
          if (_matchedItems!.length == _items!.length) {
            _gameCompleted = true;
            _level++;
            _showCompletionDialog();
          }
        }
        
        _selectedItem!.isSelected = false;
        _selectedItem = null;
      }
    });
  }
  
  void _handlePuzzleTap(GameItem item) {
    if (item.isEmpty) return;
    
    // Find the empty space
    final emptyIndex = _items!.indexWhere((element) => element.isEmpty);
    final tappedIndex = _items!.indexOf(item);
    
    // Check if the tapped item is adjacent to the empty space
    if (_isAdjacent(tappedIndex, emptyIndex)) {
      setState(() {
        // Swap the items
        final temp = _items![emptyIndex];
        _items![emptyIndex] = _items![tappedIndex];
        _items![tappedIndex] = temp;
        
        // Check if the puzzle is solved
        bool isSolved = true;
        for (int i = 0; i < _items!.length - 1; i++) {
          if (_items![i].value != i) {
            isSolved = false;
            break;
          }
        }
        
        if (isSolved) {
          _gameCompleted = true;
          _score += 50;
          _level++;
          _showCompletionDialog();
        }
      });
    }
  }
  
  bool _isAdjacent(int index1, int index2) {
    // For a 3x3 grid
    int row1 = index1 ~/ 3;
    int col1 = index1 % 3;
    int row2 = index2 ~/ 3;
    int col2 = index2 % 3;
    
    // Check if they're in the same row and adjacent columns
    if (row1 == row2 && (col1 == col2 + 1 || col1 == col2 - 1)) {
      return true;
    }
    
    // Check if they're in the same column and adjacent rows
    if (col1 == col2 && (row1 == row2 + 1 || row1 == row2 - 1)) {
      return true;
    }
    
    return false;
  }
  
  void _handleColoringTap(GameItem item) {
    final List<Color> colors = [
      Colors.red,
      Colors.blue,
      Colors.green,
      Colors.yellow,
      Colors.orange,
      Colors.purple,
      Colors.pink,
      Colors.teal,
    ];
    
    setState(() {
      // Cycle through colors
      if (!item.isColored) {
        item.color = colors[0];
        item.isColored = true;
      } else {
        // Find current color index
        int currentIndex = 0;
        for (int i = 0; i < colors.length; i++) {
          if (colors[i] == item.color) {
            currentIndex = i;
            break;
          }
        }
        int nextIndex = (currentIndex + 1) % colors.length;
        item.color = colors[nextIndex];
      }
      
      // Increment score
      _score += 1;
    });
  }
  
  void _handleSortingTap(GameItem item) {
    setState(() {
      if (_selectedItem == null) {
        _selectedItem = item;
        item.isSelected = true;
      } else {
        // Swap the items
        final selectedIndex = _items!.indexOf(_selectedItem!);
        final tappedIndex = _items!.indexOf(item);
        
        final temp = _items![selectedIndex];
        _items![selectedIndex] = _items![tappedIndex];
        _items![tappedIndex] = temp;
        
        _selectedItem!.isSelected = false;
        _selectedItem = null;
        
        // Check if all items are sorted by value
        bool isSorted = true;
        for (int i = 0; i < _items!.length - 1; i++) {
          if (_items![i].value > _items![i + 1].value) {
            isSorted = false;
            break;
          }
        }
        
        if (isSorted) {
          _gameCompleted = true;
          _score += 30;
          _level++;
          _showCompletionDialog();
        }
      }
    });
  }
  
  void _handleVocabularyTap(GameItem item) {
    setState(() {
      // Show word definition
      _currentDefinition = item.definition ?? '';
      
      // Highlight the selected item
      for (var vocabItem in _items!) {
        vocabItem.isSelected = false;
      }
      item.isSelected = true;
      
      // Increment score when a new word is selected
      _score += 2;
    });
  }
  
  void _handleMathGameTap(GameItem item) {
    if (item.isMatched) return;
    
    setState(() {
      if (_selectedItem == null) {
        _selectedItem = item;
        item.isSelected = true;
      } else {
        // Check if the tapped item and the selected item make a correct pair
        final bool isProblem = _selectedItem!.id.startsWith('problem');
        final bool isTappedProblem = item.id.startsWith('problem');
        
        // If both are problems or both are answers, deselect and select the new one
        if ((isProblem && isTappedProblem) || (!isProblem && !isTappedProblem)) {
          _selectedItem!.isSelected = false;
          _selectedItem = item;
          item.isSelected = true;
          return;
        }
        
        // Check if they match (have the same value)
        if (_selectedItem!.value == item.value) {
          // Correct match
          _selectedItem!.isMatched = true;
          item.isMatched = true;
          _matchedItems!.add(_selectedItem!);
          _matchedItems!.add(item);
          
          // Update colors to show match
          _selectedItem!.color = Colors.green.shade200;
          item.color = Colors.green.shade200;
          
          _score += 10;
          
          // Check if game is completed
          if (_matchedItems!.length == _items!.length) {
            _gameCompleted = true;
            _level++;
            _showCompletionDialog();
          }
        } else {
          // Flash red for incorrect match
          _selectedItem!.color = Colors.red.shade200;
          item.color = Colors.red.shade200;
          
          Future.delayed(Duration(milliseconds: 500), () {
            setState(() {
              if (!_selectedItem!.isMatched) {
                _selectedItem!.color = _selectedItem!.id.startsWith('problem') 
                    ? _getColorForIndex(_selectedItem!.value)
                    : Colors.grey.shade200;
              }
              
              if (!item.isMatched) {
                item.color = item.id.startsWith('problem')
                    ? _getColorForIndex(item.value)
                    : Colors.grey.shade200;
              }
            });
          });
        }
        
        _selectedItem!.isSelected = false;
        _selectedItem = null;
      }
    });
  }
  
  void _handleAlphabetGameTap(GameItem item) {
    setState(() {
      // Show letter information
      _currentDefinition = item.definition ?? '';
      
      // Highlight the selected item
      for (var alphabetItem in _items!) {
        alphabetItem.isSelected = false;
      }
      item.isSelected = true;
      
      // Increment score when a new letter is selected
      _score += 2;
    });
  }
  
  void _handlePatternGameTap(GameItem item) {
    // Only allow selection of options, not patterns
    if (item.id.startsWith('pattern')) {
      return;
    }
    
    setState(() {
      // Extract pattern id from the option id (option_0_1 => pattern 0)
      final patternId = 'pattern_${item.id.split('_')[1]}';
      final pattern = _items!.firstWhere((element) => element.id == patternId);
      
      if (!pattern.isMatched) {
        // Check if the option is correct
        if (item.isCorrect == true) {
          pattern.isMatched = true;
          _matchedItems!.add(pattern);
          
          // Update the pattern text to show the complete sequence
          final parts = pattern.text!.split(' ');
          parts[parts.length - 1] = item.emoji;
          pattern.text = parts.join(' ');
          
          _score += 10;
          
          // Check if all patterns are matched
          final allPatternsMatched = _items!.where((element) => 
              element.id.startsWith('pattern') && !element.isMatched).isEmpty;
              
          if (allPatternsMatched) {
            _gameCompleted = true;
            _level++;
            _showCompletionDialog();
          }
        } else {
          // Incorrect selection - flash red
          final originalColor = item.color;
          item.color = Colors.red.shade200;
          
          Future.delayed(Duration(milliseconds: 500), () {
            setState(() {
              item.color = originalColor;
            });
          });
          
          // Deduct points for incorrect selection
          if (_score > 0) _score -= 1;
        }
      }
    });
  }
  
  void _showConfetti() {
    // Placeholder for confetti animation logic
    // You can use a package like confetti to implement this
  }
  
  void _showCompletionDialog() {
    // Play celebratory sound
    // Note: You'll need to add audioplayers package to pubspec.yaml
    // final player = AudioPlayer();
    // player.play(AssetSource('sounds/success.mp3'));
    
    // Show confetti animation
    _showConfetti();
    
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.emoji_events, color: Colors.amber),
            SizedBox(width: 8),
            Text('أحسنت!'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('لقد أكملت المستوى ${_level-1}!'),
            SizedBox(height: 8),
            Text('النقاط: $_score', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.star, color: Colors.amber, size: 30),
                Icon(Icons.star, color: Colors.amber, size: 30),
                Icon(Icons.star, color: Colors.amber, size: 30),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              _nextLevel();
            },
            child: Text('المستوى التالي'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).pop(); // Return to game selection
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: widget.color,
            ),
            child: Text('العودة للقائمة'),
          ),
        ],
      ),
    );
  }
  
  void _nextLevel() {
    setState(() {
      _gameCompleted = false;
      _loadGame();
    });
  }

  void _showHint() {
    String hintMessage = '';
    
    // Generate appropriate hint based on game type
    switch (widget.gameType) {
      case 'memory':
        // Show a quick flash of all cards
        setState(() {
          for (var item in _items!) {
            if (!item.isMatched) item.isVisible = true;
          }
        });
        
        // Hide cards again after a short time
        Future.delayed(const Duration(milliseconds: 800), () {
          setState(() {
            for (var item in _items!) {
              if (!item.isMatched) item.isVisible = false;
            }
          });
        });
        
        hintMessage = 'تذكر أماكن الصور جيداً!';
        break;
        
      case 'shapes':
        // Highlight one correct match
        final unmatched = _items!.where((item) => !item.isMatched && !item.isSlot).toList();
        if (unmatched.isNotEmpty) {
          final item = unmatched.first;
          final slot = _items!.firstWhere(
            (element) => element.isSlot && element.value == item.value && !element.isMatched,
            orElse: () => _items!.first
          );
          
          // Flash both item and slot
          setState(() {
            item.isSelected = true;
            slot.color = Colors.yellow.withOpacity(0.5);
          });
          
          Future.delayed(const Duration(seconds: 1), () {
            setState(() {
              item.isSelected = false;
              if (!slot.isMatched) slot.color = Colors.grey.withOpacity(0.3);
            });
          });
        }
        
        hintMessage = 'ابحث عن الشكل وضعه في المكان المناسب';
        break;
        
      case 'puzzle':
        // Highlight a piece that should be moved
        for (int i = 0; i < _items!.length - 1; i++) {
          if (_items![i].value != i) {
            final item = _items![i];
            setState(() {
              item.color = Colors.yellow.withOpacity(0.7);
            });
            
            Future.delayed(const Duration(seconds: 1), () {
              setState(() {
                item.color = widget.color.withOpacity(0.7);
              });
            });
            
            hintMessage = 'حاول تحريك القطع للوصول إلى الترتيب الصحيح من 1 إلى 8';
            break;
          }
        }
        break;
        
      case 'sorting':
        // Highlight two items that need swapping
        for (int i = 0; i < _items!.length - 1; i++) {
          if (_items![i].value > _items![i + 1].value) {
            final item1 = _items![i];
            final item2 = _items![i + 1];
            
            setState(() {
              item1.isSelected = true;
              item2.isSelected = true;
            });
            
            Future.delayed(const Duration(seconds: 1), () {
              setState(() {
                item1.isSelected = false;
                item2.isSelected = false;
              });
            });
            
            hintMessage = 'بدّل بين هذين العنصرين';
            break;
          }
        }
        break;
        
      case 'vocabulary':
        // Highlight a random word
        if (_items!.isNotEmpty) {
          final randomItem = _items![_random.nextInt(_items!.length)];
          
          setState(() {
            randomItem.isSelected = true;
          });
          
          Future.delayed(const Duration(seconds: 1), () {
            setState(() {
              randomItem.isSelected = false;
            });
          });
          
          hintMessage = 'اضغط على الكلمة لمعرفة معناها';
        }
        break;
        
      default:
        hintMessage = 'استمر في المحاولة!';
    }
    
    // Show hint message
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(hintMessage),
        backgroundColor: widget.color,
        duration: const Duration(seconds: 2),
      ),
    );
    
    // Deduct a small score for using hint
    if (_score > 0) {
      setState(() {
        _score -= 1;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        backgroundColor: widget.color.withOpacity(0.7),
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () => Navigator.of(context).pop(),
        ),
        actions: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                Icon(Icons.star, color: Colors.amber),
                SizedBox(width: 4),
                Text(
                  '$_score',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // Game info header
          Container(
            padding: EdgeInsets.all(16),
            color: widget.color.withOpacity(0.1),
            child: Row(
              children: [
                Icon(widget.icon, color: widget.color),
                SizedBox(width: 8),
                Text(
                  'المستوى $_level',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                    color: widget.color,
                  ),
                ),
                Spacer(),
                if (widget.gameType != 'coloring')
                  Row(
                    children: [
                      IconButton(
                        icon: Icon(Icons.lightbulb_outline),
                        color: widget.color,
                        tooltip: 'مساعدة',
                        onPressed: _showHint,
                      ),
                      SizedBox(width: 8),
                      ElevatedButton.icon(
                        icon: Icon(Icons.refresh),
                        label: Text('إعادة'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: widget.color,
                        ),
                        onPressed: _loadGame,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          
          // Game area
          Expanded(
            child: _buildGameArea(),
          ),
          
          // Instructions footer
          Container(
            padding: EdgeInsets.all(16),
            color: Colors.grey.shade100,
            child: Text(
              _getInstructions(),
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.grey.shade700,
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  String _getInstructions() {
    switch (widget.gameType) {
      case 'memory':
        return 'اضغط على البطاقات لكشفها وحاول إيجاد الأزواج المتطابقة';
      case 'shapes':
        return 'اضغط على الشكل ثم اضغط على المكان المناسب له';
      case 'puzzle':
        return 'اضغط على القطع لتحريكها وحاول ترتيبها بشكل صحيح من 1 إلى 8';
      case 'coloring':
        return 'اضغط على الأشكال لتلوينها بألوان مختلفة';
      case 'sorting':
        return 'اضغط على عنصر ثم عنصر آخر لتبديل أماكنهما، ورتبهم من الأصغر إلى الأكبر';
      case 'vocabulary':
        return 'اضغط على الكلمة لمعرفة معناها';
      case 'math':
        return 'اضغط على المسألة ثم اختر الإجابة الصحيحة';
      case 'alphabet':
        return 'اضغط على الحرف لمعرفة الكلمة المرتبطة به';
      case 'pattern':
        return 'اضغط على الخيار الذي يكمل النمط';
      default:
        return 'استمتع باللعبة!';
    }
  }
  
  Widget _buildGameArea() {
    if (_items == null || _items!.isEmpty) {
      return Center(child: CircularProgressIndicator(color: widget.color));
    }
    
    switch (widget.gameType) {
      case 'memory':
        return _buildMemoryGame();
      case 'shapes':
        return _buildShapesGame();
      case 'puzzle':
        return _buildPuzzleGame();
      case 'coloring':
        return _buildColoringGame();
      case 'sorting':
        return _buildSortingGame();
      case 'vocabulary':
        return _buildVocabularyGame();
      case 'math':
        return _buildMathGame();
      case 'alphabet':
        return _buildAlphabetGame();
      case 'pattern':
        return _buildPatternGame();
      default:
        return _buildMemoryGame();
    }
  }
  
  Widget _buildMathGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // Problems section
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 2.5,
              ),
              itemCount: _items!.where((item) => item.id.startsWith('problem')).length,
              itemBuilder: (context, index) {
                final problems = _items!.where((item) => item.id.startsWith('problem')).toList();
                final item = problems[index];
                return GestureDetector(
                  onTap: () => _onItemTap(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      color: item.isSelected ? widget.color.withOpacity(0.3) : item.color,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: item.isSelected ? Colors.yellow : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 3,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        item.text!,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: item.isMatched ? Colors.green : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          
          const Divider(height: 32, thickness: 2),
          
          // Answers section
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 4,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _items!.where((item) => item.id.startsWith('answer')).length,
              itemBuilder: (context, index) {
                final answers = _items!.where((item) => item.id.startsWith('answer')).toList();
                final item = answers[index];
                return GestureDetector(
                  onTap: () => _onItemTap(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      color: item.isSelected ? widget.color.withOpacity(0.3) : item.color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: item.isSelected ? Colors.yellow : Colors.transparent,
                        width: 3,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 2,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        item.text!,
                        style: TextStyle(
                          fontSize: 28,
                          fontWeight: FontWeight.bold,
                          color: item.isMatched ? Colors.green : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAlphabetGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // Letters grid
          Expanded(
            child: GridView.builder(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
              ),
              itemCount: _items!.length,
              itemBuilder: (context, index) {
                final item = _items![index];
                return GestureDetector(
                  onTap: () => _onItemTap(item),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      color: item.isSelected ? widget.color.withOpacity(0.3) : item.color,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          item.emoji,
                          style: const TextStyle(fontSize: 48),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          item.text!,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
          
          const SizedBox(height: 16),
          
          // Definition area
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.color.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              _currentDefinition,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: widget.color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPatternGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView.builder(
        itemCount: _items!.where((item) => item.id.startsWith('pattern')).length,
        itemBuilder: (context, index) {
          final patterns = _items!.where((item) => item.id.startsWith('pattern')).toList();
          final pattern = patterns[index];
          
          // Get options for this pattern
          final patternId = pattern.id.split('_')[1];
          final options = _items!.where((item) => 
              item.id.startsWith('option_$patternId')).toList();
          
          return Card(
            margin: const EdgeInsets.only(bottom: 20),
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Pattern display
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: pattern.isMatched ? Colors.green.withOpacity(0.2) : pattern.color,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      pattern.text!,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  
                  // Options
                  if (!pattern.isMatched) ...[
                    const Text('ما هو العنصر التالي في هذا النمط؟', 
                      style: TextStyle(fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: options.map((option) => 
                        GestureDetector(
                          onTap: () => _onItemTap(option),
                          child: Container(
                            width: 50,
                            height: 50,
                            decoration: BoxDecoration(
                              color: option.color,
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.1),
                                  spreadRadius: 1,
                                  blurRadius: 2,
                                  offset: const Offset(0, 1),
                                ),
                              ],
                            ),
                            child: Center(
                              child: Text(
                                option.emoji,
                                style: const TextStyle(fontSize: 24),
                              ),
                            ),
                          ),
                        )
                      ).toList(),
                    ),
                  ] else ...[
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.check_circle, color: Colors.green),
                          SizedBox(width: 8),
                          Text('أحسنت! لقد اخترت الإجابة الصحيحة',
                            style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildMemoryGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: GridView.builder(
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          crossAxisSpacing: 8,
          mainAxisSpacing: 8,
        ),
        itemCount: _items!.length,
        itemBuilder: (context, index) {
          final item = _items![index];
          return _buildMemoryCard(item);
        },
      ),
    );
  }
  
  Widget _buildMemoryCard(GameItem item) {
    return GestureDetector(
      onTap: () => _onItemTap(item),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: item.isVisible ? item.color : widget.color,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              spreadRadius: 1,
              blurRadius: 3,
              offset: Offset(0, 1),
            ),
          ],
        ),
        child: Center(
          child: item.isVisible
              ? Text(
                  item.emoji,
                  style: TextStyle(fontSize: 24),
                )
              : Icon(Icons.question_mark, color: Colors.white),
        ),
      ),
    );
  }
  
  Widget _buildShapesGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          // Shapes area
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.blue.shade50,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: EdgeInsets.all(16),
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _items!.where((item) => !item.isSlot).length,
                itemBuilder: (context, index) {
                  final shapes = _items!.where((item) => !item.isSlot).toList();
                  return _buildShapeItem(shapes[index]);
                },
              ),
            ),
          ),
          
          SizedBox(height: 16),
          
          // Slots area
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(16),
              ),
              padding: EdgeInsets.all(16),
              child: GridView.builder(
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                ),
                itemCount: _items!.where((item) => item.isSlot).length,
                itemBuilder: (context, index) {
                  final slots = _items!.where((item) => item.isSlot).toList();
                  return _buildShapeItem(slots[index]);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildShapeItem(GameItem item) {
    return GestureDetector(
      onTap: () => _onItemTap(item),
      child: AnimatedContainer(
        duration: Duration(milliseconds: 300),
        decoration: BoxDecoration(
          color: item.color,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: item.isSelected ? Colors.yellow : Colors.transparent,
            width: 3,
          ),
        ),
        child: Center(
          child: Text(
            item.emoji,
            style: TextStyle(fontSize: 24),
          ),
        ),
      ),
    );
  }
  
  Widget _buildPuzzleGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: AspectRatio(
        aspectRatio: 1,
        child: GridView.builder(
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 3,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: _items!.length,
          itemBuilder: (context, index) {
            final item = _items![index];
            return GestureDetector(
              onTap: () => _onItemTap(item),
              child: AnimatedContainer(
                duration: Duration(milliseconds: 300),
                decoration: BoxDecoration(
                  color: item.color,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Center(
                  child: item.isEmpty
                      ? Container()
                      : Text(
                          item.emoji,
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
  
  Widget _buildColoringGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Expanded(
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1,
              ),
              itemCount: _items!.length,
              itemBuilder: (context, index) {
                final item = _items![index];
                return GestureDetector(
                  onTap: () => _onItemTap(item),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      color: item.color,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        item.emoji,
                        style: TextStyle(fontSize: 50),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
  
  Widget _buildSortingGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: ListView.builder(
        itemCount: _items!.length,
        itemBuilder: (context, index) {
          final item = _items![index];
          return GestureDetector(
            onTap: () => _onItemTap(item),
            child: AnimatedContainer(
              duration: Duration(milliseconds: 300),
              margin: EdgeInsets.only(bottom: 8),
              padding: EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: item.isSelected 
                    ? widget.color.withOpacity(0.3) 
                    : item.color.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: item.isSelected ? Colors.yellow : Colors.transparent,
                  width: 3,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: Text(
                      item.emoji,
                      style: TextStyle(fontSize: 24),
                    ),
                  ),
                  SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      _getAnimalName(item.emoji),
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  Icon(
                    Icons.drag_handle,
                    color: Colors.white.withOpacity(0.7),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
  
  Widget _buildVocabularyGame() {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: [
          Expanded(
            child: GridView.builder(
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                childAspectRatio: 1,
              ),
              itemCount: _items!.length,
              itemBuilder: (context, index) {
                final item = _items![index];
                return GestureDetector(
                  onTap: () => _onItemTap(item),
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      color: item.isSelected 
                          ? widget.color.withOpacity(0.3) 
                          : item.color.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.1),
                          spreadRadius: 1,
                          blurRadius: 5,
                          offset: Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Center(
                      child: Text(
                        item.text ?? '',
                        style: TextStyle(fontSize: 24, color: Colors.white),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          SizedBox(height: 16),
          Text(
            _currentDefinition,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: widget.color,
            ),
          ),
        ],
      ),
    );
  }
  
  String _getAnimalName(String emoji) {
    switch (emoji) {
      case '🐁': return 'فأر';
      case '🐈': return 'قط';
      case '🐕': return 'كلب';
      case '🐎': return 'حصان';
      case '🐘': return 'فيل';
      case '🦕': return 'ديناصور';
      default: return 'حيوان';
    }
  }
}

class GameItem {
  final String id;
  String emoji;
  String? text;
  Color color;
  bool isVisible;
  bool isMatched;
  bool isSlot;
  bool isSelected;
  bool isEmpty;
  bool isColored;
  final int value;
  String? definition;
  bool? isCorrect;
  
  GameItem({
    required this.id,
    required this.emoji,
    this.text,
    required this.color,
    required this.isVisible,
    required this.isMatched,
    required this.value,
    this.isSlot = false,
    this.isSelected = false,
    this.isEmpty = false,
    this.isColored = false,
    this.definition,
    this.isCorrect,
  });
}