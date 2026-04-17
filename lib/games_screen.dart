import 'package:ai/shared_pref.dart';
import 'package:ai/visual_puzzle_game.dart';
import 'package:flutter/material.dart';

class GamesScreen extends StatefulWidget {
  const GamesScreen({super.key});

  @override
  State<GamesScreen> createState() => _GamesScreenState();
}

class _GamesScreenState extends State<GamesScreen> {
  // List of visual and interactive puzzle games
  final List<VisualGameInfo> _visualGames = [
    VisualGameInfo(
      title: 'لعبة الذاكرة',
      icon: Icons.grid_on,
      color: Colors.deepOrange,
      description: 'اعثر على الأزواج المتطابقة وتدرب على ذاكرتك',
      gameType: 'memory',
    ),
    VisualGameInfo(
      title: 'مطابقة الأشكال',
      icon: Icons.category,
      color: Colors.teal,
      description: 'ضع كل شكل في المكان المناسب له',
      gameType: 'shapes',
    ),
    VisualGameInfo(
      title: 'لغز الترتيب',
      icon: Icons.grid_3x3,
      color: Colors.blue,
      description: 'رتب الأرقام بالتسلسل الصحيح',
      gameType: 'puzzle',
    ),
    VisualGameInfo(
      title: 'التلوين',
      icon: Icons.color_lens,
      color: Colors.purple,
      description: 'عبر عن إبداعك بالألوان',
      gameType: 'coloring',
    ),
    VisualGameInfo(
      title: 'ترتيب الأحجام',
      icon: Icons.swap_vert,
      color: Colors.amber,
      description: 'رتب العناصر من الأصغر إلى الأكبر',
      gameType: 'sorting',
    ),
    // Add new vocabulary game
    VisualGameInfo(
      title: 'لعبة الكلمات',
      icon: Icons.abc,
      color: Colors.green,
      description: 'تعلم كلمات جديدة بطريقة ممتعة',
      gameType: 'vocabulary',
    ),
    // New games added below
    VisualGameInfo(
      title: 'رياضيات',
      icon: Icons.calculate,
      color: Colors.red,
      description: 'حل مسائل رياضية بسيطة وممتعة',
      gameType: 'math',
    ),
    VisualGameInfo(
      title: 'حروف الأبجدية',
      icon: Icons.font_download,
      color: Colors.indigo,
      description: 'تعلم الحروف العربية والكلمات',
      gameType: 'alphabet',
    ),
    VisualGameInfo(
      title: 'أنماط وتسلسل',
      icon: Icons.auto_awesome,
      color: Colors.orange,
      description: 'تعرف على الأنماط وأكمل التسلسل',
      gameType: 'pattern',
    ),
  ];
  
  void _selectVisualGame(int index) {
    final game = _visualGames[index];
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => VisualPuzzleGame(
          title: game.title,
          color: game.color,
          icon: game.icon,
          gameType: game.gameType,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('ألعاب تعليمية - ${CachedHelper.getUserName()}'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      body: _buildGamesView(),
    );
  }

  Widget _buildGamesView() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.purple.shade100,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                const Icon(Icons.extension, size: 60, color: Colors.purple),
                const SizedBox(height: 16),
                Text(
                  'ألعاب وألغاز مرئية',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                    color: Colors.purple.shade800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'ألعاب مرئية وألغاز ممتعة لتنمية مهاراتك',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                    color: Colors.purple.shade700,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 24),
          
          // Visual Game Cards
          GridView.builder(
            physics: const NeverScrollableScrollPhysics(),
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              childAspectRatio: 0.75,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: _visualGames.length,
            itemBuilder: (context, index) {
              final game = _visualGames[index];
              return _buildVisualGameCard(game, index);
            },
          ),
        ],
      ),
    );
  }
  
  Widget _buildVisualGameCard(VisualGameInfo game, int index) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: InkWell(
        onTap: () => _selectVisualGame(index),
        borderRadius: BorderRadius.circular(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Game header with icon
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: game.color.withOpacity(0.8),
                borderRadius: const BorderRadius.only(
                  topLeft: Radius.circular(16),
                  topRight: Radius.circular(16),
                ),
              ),
              child: Icon(
                game.icon,
                color: Colors.white,
                size: 40,
              ),
            ),
            
            // Game info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      game.title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      game.description,
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: game.color,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        onPressed: () => _selectVisualGame(index),
                        child: const Text(
                          'العب الآن',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Model class for visual puzzle game information
class VisualGameInfo {
  final String title;
  final IconData icon;
  final Color color;
  final String description;
  final String gameType;
  
  const VisualGameInfo({
    required this.title,
    required this.icon,
    required this.color,
    required this.description,
    required this.gameType,
  });
}