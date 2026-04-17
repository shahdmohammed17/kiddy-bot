import 'package:flutter/material.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:uuid/uuid.dart';
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;
import 'package:google_generative_ai/google_generative_ai.dart';
import 'keys.dart';

class StoryCreatorScreen extends StatefulWidget {
  const StoryCreatorScreen({super.key});

  @override
  State<StoryCreatorScreen> createState() => _StoryCreatorScreenState();
}

class _StoryCreatorScreenState extends State<StoryCreatorScreen> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  String _storyType = 'قصة قصيرة';
  final _contentController = TextEditingController();
  final List<Map<String, dynamic>> _pages = [];
  List<Story> _savedStories = [];
  bool _isCreatingNewStory = false;
  File? _selectedImage;
  int _currentPageIndex = 0;
  bool _isGeneratingStory = false;
  bool _showAIOptions = false;
  final TextEditingController _promptController = TextEditingController();
  final TextEditingController _pageCountController = TextEditingController(text: '3');
  String? _currentEditingStoryId;

  final List<String> _storyTypes = [
    'قصة قصيرة',
    'قصة خيالية',
    'قصة واقعية',
    'قصة تعليمية',
    'قصة مغامرات',
  ];

  @override
  void initState() {
    super.initState();
    _loadSavedStories();
    _addNewPage();
  }

  @override
  void dispose() {
    _titleController.dispose();
    _contentController.dispose();
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _loadSavedStories() async {
    final prefs = await SharedPreferences.getInstance();
    final storiesJson = prefs.getStringList('saved_stories') ?? [];
    
    setState(() {
      _savedStories = storiesJson
          .map((story) => Story.fromJson(jsonDecode(story)))
          .toList();
    });
  }

  Future<void> _saveStories() async {
    final prefs = await SharedPreferences.getInstance();
    final storiesJson = _savedStories
        .map((story) => jsonEncode(story.toJson()))
        .toList();
    
    await prefs.setStringList('saved_stories', storiesJson);
  }

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      setState(() {
        _selectedImage = File(pickedFile.path);
        _pages[_currentPageIndex]['image'] = pickedFile.path;
      });
    }
  }

  void _addNewPage() {
    setState(() {
      _pages.add({
        'content': '',
        'image': null,
      });
      _currentPageIndex = _pages.length - 1;
      _contentController.text = '';
      _selectedImage = null;
    });
  }

  void _saveCurrentPage() {
    // Always save the current page content, even if it's empty
    if (_pages.isEmpty || _currentPageIndex >= _pages.length) {
      return; // Prevent accessing out-of-bounds index
    }
    
    setState(() {
      _pages[_currentPageIndex]['content'] = _contentController.text;
    });
  }

  void _navigateToPage(int index) {
    _saveCurrentPage();
    
    // Set content immediately before setState
    final content = _pages[index]['content'] ?? '';
    _contentController.text = content;
    
    setState(() {
      _currentPageIndex = index;
      _selectedImage = _pages[index]['image'] != null
          ? File(_pages[index]['image'])
          : null;
    });
    
    // Ensure content is set after setState too
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_contentController.text != content) {
        _contentController.text = content;
      }
    });
  }

  Future<void> _saveStory() async {
    if (_formKey.currentState!.validate()) {
      _saveCurrentPage();
      
      // Create a new story object with deep copies of pages to prevent reference issues
      final pagesCopy = _pages.map((page) => Map<String, dynamic>.from(page)).toList();
      
      final story = Story(
        id: _currentEditingStoryId ?? const Uuid().v4(),
        title: _titleController.text,
        type: _storyType,
        dateCreated: DateTime.now(),
        pages: pagesCopy,
      );

      setState(() {
        if (_currentEditingStoryId != null) {
          _savedStories.removeWhere((s) => s.id == _currentEditingStoryId);
        }
        // Insert at the beginning of the list instead of appending to the end
        _savedStories.insert(0, story);
        _isCreatingNewStory = false;
        _currentEditingStoryId = null;
      });

      await _saveStories();
      
      // Show success message
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('تم حفظ القصة بنجاح!'),
            backgroundColor: Colors.green,
          ),
        );
      }
    }
  }

  void _startNewStory() {
    setState(() {
      _isCreatingNewStory = true;
      _titleController.clear();
      _contentController.clear();
      _pages.clear();
      _addNewPage();
      _storyType = 'قصة قصيرة';
      _selectedImage = null;
      _currentEditingStoryId = null;
    });
  }

  void _viewStory(Story story) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => StoryViewerScreen(story: story),
      ),
    );
  }

  void _deleteStory(String id) {
    setState(() {
      _savedStories.removeWhere((story) => story.id == id);
    });
    _saveStories();
  }

  Future<void> _generateAIStory() async {
    if (_promptController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('الرجاء إدخال وصف للقصة'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    // Validate page count
    int pageCount;
    try {
      pageCount = int.parse(_pageCountController.text);
      if (pageCount < 1 || pageCount > 10) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('عدد الصفحات يجب أن يكون بين 1 و 10'),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('يرجى إدخال عدد صحيح للصفحات'),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    setState(() {
      _isGeneratingStory = true;
    });

    try {
      // Create a prompt that includes the story type, user's description, and page count
      final prompt = 'أنشئ قصة ${_storyType} عن ${_promptController.text}. '
          'قسم القصة إلى عنوان و$pageCount فقرات، كل فقرة تمثل صفحة من القصة. '
          'اكتب القصة باللغة العربية وبأسلوب مناسب للأطفال. '
          'قم بتنسيق المخرجات بالشكل التالي: '
          'العنوان في البداية، ثم قائمة من الفقرات (كل فقرة تمثل صفحة).';

      // Make an API call to an AI model service
      final response = await _callAIService(prompt);
      
      // Parse the AI response
      final generatedStory = _parseAIResponse(response, pageCount);
      
      setState(() {
        // Set the title
        _titleController.text = generatedStory['title'];
        
        // Clear existing pages and add new ones from the generated content
        _pages.clear();
        for (String paragraph in generatedStory['paragraphs']) {
          _pages.add({
            'content': paragraph,
            'image': null,
          });
        }
        
        // Update the current page index and content controller
        _currentPageIndex = 0;
        if (_pages.isNotEmpty) {
          _contentController.text = _pages[0]['content'] ?? '';
        }
        
        // Change to manual edit mode instead of AI options
        _showAIOptions = false;
      });

      // Save the story but remain in edit mode
      final storyId = _currentEditingStoryId ?? const Uuid().v4();
      
      // Create the story object
      final story = Story(
        id: storyId,
        title: _titleController.text,
        type: _storyType,
        dateCreated: DateTime.now(),
        pages: _pages,
      );

      // Update the saved stories list but remain in edit mode
      setState(() {
        if (_currentEditingStoryId != null) {
          _savedStories.removeWhere((s) => s.id == _currentEditingStoryId);
        }
        _savedStories.insert(0, story);
        
        // Keep editing mode active by setting the current ID
        _currentEditingStoryId = storyId;
        // Stay in creation mode
        _isCreatingNewStory = true;
      });

      await _saveStories();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تم إنشاء القصة وحفظها بنجاح! يمكنك الآن تعديل القصة أو إضافة صور.'),
          backgroundColor: Colors.green,
        ),
      );
      
      // Reset AI input fields but keep the generated content
      _promptController.clear();
      _pageCountController.text = '3';  // Reset to default value
    } catch (e) {
      // Show error to user but don't use sample story
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('حدث خطأ أثناء إنشاء القصة: $e'),
          backgroundColor: Colors.red,
        ),
      );
      
      // Don't proceed with story creation if AI fails
    } finally {
      setState(() {
        _isGeneratingStory = false;
      });
    }
  }

  // Method to call the AI service API
  Future<String> _callAIService(String prompt) async {
    try {
      // Initialize the Gemini model - using the same model and API key as other screens
      final model = GenerativeModel(
        model: 'gemini-1.5-flash',
        apiKey: geminiApiKey,
        generationConfig: GenerationConfig(
          temperature: 0.7,
          topP: 0.8,
          topK: 40,
          maxOutputTokens: 8192,
        ),
      );
      
      // Generate the story content using Gemini
      final response = await model.generateContent([Content.text(prompt)]);
      final responseText = response.text;
      
      if (responseText != null && responseText.isNotEmpty) {
        return responseText;
      } else {
        // If the response is empty, throw an exception to handle it in the calling method
        throw Exception("الذكاء الاصطناعي أعطى استجابة فارغة");
      }
    } catch (e) {
      // Rethrow the exception to be handled by the caller
      print('Error generating story with AI: $e');
      throw e;
    }
  }

  // Method to parse the AI response
  Map<String, dynamic> _parseAIResponse(String response, int pageCount) {
    try {
      // Attempt to parse the AI response
      // This is a simplified parser. A real implementation would be more robust.
      
      // First try to extract the title
      String title = 'قصة جديدة';
      String content = response;
      
      // Look for patterns like "العنوان:" or "Title:" at the beginning of the text
      final titleRegex = RegExp(r'^(?:العنوان:|Title:)?\s*(.+?)(?:\n|$)');
      final titleMatch = titleRegex.firstMatch(response);
      
      if (titleMatch != null && titleMatch.group(1) != null) {
        title = titleMatch.group(1)!.trim();
        content = response.substring(titleMatch.end).trim();
      }
      
      // First, try to clean up page headers from the entire content
      // This helps handle cases where the page header and content might be split across paragraphs
      content = _removePageHeaders(content);
      
      // Split the content into paragraphs
      List<String> paragraphs = content
          .split(RegExp(r'\n{2,}|\r\n{2,}')) // Split by double newlines
          .where((p) => p.trim().isNotEmpty) // Remove empty paragraphs
          .toList();
      
      // Clean up any remaining page headers in individual paragraphs
      paragraphs = paragraphs.map((para) => _cleanPageHeader(para)).toList();
      
      // Filter out any paragraphs that became empty after cleaning
      paragraphs = paragraphs.where((p) => p.trim().isNotEmpty).toList();
      
      // If we have no valid paragraphs after cleaning, add a default one
      if (paragraphs.isEmpty) {
        paragraphs.add('محتوى القصة غير متوفر، يرجى المحاولة مرة أخرى.'); // "Story content unavailable, please try again."
      }
      
      // If we don't have enough paragraphs, add empty ones instead of labeled ones
      while (paragraphs.length < pageCount) {
        paragraphs.add('');  // Add empty content instead of labeled content
      }
      
      // If we have too many paragraphs, combine the extra ones
      if (paragraphs.length > pageCount && pageCount > 0) {
        String combinedText = paragraphs.sublist(pageCount - 1).join('\n\n');
        paragraphs = paragraphs.sublist(0, pageCount - 1);
        paragraphs.add(combinedText);
      }
      
      return {
        'title': title,
        'paragraphs': paragraphs,
      };
    } catch (e) {
      // Instead of using sample story as fallback, throw an exception to be handled by the caller
      print('Error parsing AI response: $e');
      throw Exception('فشل في معالجة استجابة الذكاء الاصطناعي');
    }
  }

  // Helper method to clean up page headers from entire content
  String _removePageHeaders(String content) {
    // Replace patterns like "الصفحة الأولى:" or "Page One:" with just a paragraph break
    final pageHeaderRegex = RegExp(
      r'(\n|^)(?:(?:ال)?صفح[ةه][\s:]*)(?:[اأإ]ل)?(?:أولى|اولى|ثاني[ةه]|ثالث[ةه]|رابع[ةه]|خامس[ةه]|سادس[ةه]|سابع[ةه]|ثامن[ةه]|تاسع[ةه]|عاشر[ةه]|[\d١٢٣٤٥٦٧٨٩٠]+)[:\s]*',
      caseSensitive: false,
      multiLine: true,
    );
    content = content.replaceAll(pageHeaderRegex, '\n\n');
    
    // Also handle English page markers
    final englishPageHeaderRegex = RegExp(
      r'(\n|^)(?:Page|Chapter)[\s:]*(One|Two|Three|Four|Five|Six|Seven|Eight|Nine|Ten|[\d]+)[:\s]*',
      caseSensitive: false,
      multiLine: true,
    );
    content = content.replaceAll(englishPageHeaderRegex, '\n\n');
    
    // Handle page indicators with dashes or other separators
    final dashPageHeaderRegex = RegExp(
      r'(\n|^)[-_*]+[\s]*(?:صفح[ةه]|Page)[\s]*[\d١٢٣٤٥٦٧٨٩٠]+[\s]*[-_*]+[\s]*',
      caseSensitive: false,
      multiLine: true,
    );
    content = content.replaceAll(dashPageHeaderRegex, '\n\n');
    
    return content;
  }
  
  // Helper method to clean up any remaining page headers in individual paragraphs
  String _cleanPageHeader(String para) {
    // Additional patterns to catch standalone page numbers at beginning
    // These regexes will only match at the beginning of the paragraph
    
    // More comprehensive regex to catch various page header formats
    // First handle Arabic page markers
    String cleanPara = para.replaceFirst(
      RegExp(
        r'^(?:(?:ال)?صفح[ةه][\s:]*)(?:[اأإ]ل)?(?:أولى|اولى|ثاني[ةه]|ثالث[ةه]|رابع[ةه]|خامس[ةه]|سادس[ةه]|سابع[ةه]|ثامن[ةه]|تاسع[ةه]|عاشر[ةه]|[\d١٢٣٤٥٦٧٨٩٠]+)[:\s]*', 
        caseSensitive: false
      ), 
      ''
    );
    
    // Also remove patterns like "Page One:", "First Page:", etc. in English
    cleanPara = cleanPara.replaceFirst(
      RegExp(
        r'^(?:Page|Chapter)[\s:]*(One|Two|Three|Four|Five|Six|Seven|Eight|Nine|Ten|[\d]+)[:\s]*',
        caseSensitive: false
      ),
      ''
    );
    
    // Catch page indicators with dashes or other separators
    cleanPara = cleanPara.replaceFirst(
      RegExp(r'^[-_*]+[\s]*(?:صفح[ةه]|Page)[\s]*[\d١٢٣٤٥٦٧٨٩٠]+[\s]*[-_*]+[\s]*', caseSensitive: false),
      ''
    );
    
    // Additional pattern to catch standalone page numbers at the beginning
    cleanPara = cleanPara.replaceFirst(
      RegExp(r'^[\d١٢٣٤٥٦٧٨٩٠]+[.:\s]+', caseSensitive: false),
      ''
    );
    
    // Additional pattern to catch ordinal numbers like "الأولى:" without the word "صفحة"
    cleanPara = cleanPara.replaceFirst(
      RegExp(r'^(?:[اأإ]ل)?(?:أولى|اولى|ثاني[ةه]|ثالث[ةه]|رابع[ةه]|خامس[ةه]|سادس[ةه]|سابع[ةه]|ثامن[ةه]|تاسع[ةه]|عاشر[ةه])[:\s]*', caseSensitive: false),
      ''
    );
    
    // Additional pattern to catch bold page markers like **الصفحة الثانية:**
    cleanPara = cleanPara.replaceFirst(
      RegExp(r'^\**(?:(?:ال)?صفح[ةه][\s:]*)(?:[اأإ]ل)?(?:أولى|اولى|ثاني[ةه]|ثالث[ةه]|رابع[ةه]|خامس[ةه]|سادس[ةه]|سابع[ةه]|ثامن[ةه]|تاسع[ةه]|عاشر[ةه]|[\d١٢٣٤٥٦٧٨٩٠]+)[:\s]*\**', caseSensitive: false),
      ''
    );
    
    // Remove bold markers at beginning of paragraphs (like **)
    cleanPara = cleanPara.replaceFirst(
      RegExp(r'^\*+\s*', caseSensitive: false), 
      ''
    );
    
    return cleanPara.trim();
  }

  // Add method to edit existing story
  void _editStory(Story story) {
    // Make sure to save current content before editing
    if (_isCreatingNewStory) {
      _saveCurrentPage();
    }
    
    // First, update the controller text directly before any other operations
    // This ensures the content is set immediately
    if (story.pages.isNotEmpty && story.pages[0]['content'] != null) {
      _contentController.text = story.pages[0]['content'] ?? '';
    } else {
      _contentController.clear();
    }
    
    setState(() {
      _isCreatingNewStory = true;
      _showAIOptions = false;
      
      // Load story data into form
      _titleController.text = story.title;
      _storyType = story.type;
      
      // Clear current pages and load story pages
      _pages.clear();

      // i want to print hte story pages?
      print("\n\n\n\n\n");
      print("******************************");
      print(story.pages);
      // print all the story instance data?
      print(story.toJson());
      print("******************************");
      print("\n\n\n\n\n");
      
      // Create deep copies of the pages to avoid reference issues
      final pagesCopy = List<Map<String, dynamic>>.from(
        story.pages.map((page) => Map<String, dynamic>.from(page))
      );
      _pages.addAll(pagesCopy);
      
      // Navigate to first page
      _currentPageIndex = 0;
      if (_pages.isNotEmpty) {
        _selectedImage = _pages[0]['image'] != null ? File(_pages[0]['image']) : null;
      } else {
        _addNewPage(); // Add at least one page if there are none
      }
      
      // We're editing an existing story rather than creating a new one
      _currentEditingStoryId = story.id;
    });
    
    // Use a post-frame callback to ensure the content is set after the build is complete
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (story.pages.isNotEmpty && story.pages[0]['content'] != null) {
        // Force update the controller text again after the frame is built
        _contentController.text = story.pages[0]['content'] ?? '';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    // Ensure text controller is in sync with current page content when building
    if (_isCreatingNewStory && _pages.isNotEmpty && _pages[_currentPageIndex]['content'] != null) {
      // This is a safety check to ensure the content is always displayed correctly
      if (_contentController.text.isEmpty && _pages[_currentPageIndex]['content'].isNotEmpty) {
        Future.microtask(() {
          _contentController.text = _pages[_currentPageIndex]['content'];
        });
      }
    }
    
    return Scaffold(
      appBar: AppBar(
        title: const Text('صانع القصص'),
        actions: [
          if (_isCreatingNewStory)
            IconButton(
              icon: const Icon(Icons.save),
              onPressed: _saveStory,
              tooltip: 'حفظ القصة',
            ),
        ],
      ),
      body: _isCreatingNewStory ? _buildStoryCreator() : _buildStoriesList(),
      floatingActionButton: (_isCreatingNewStory && !_showAIOptions) || !_isCreatingNewStory ? FloatingActionButton(
        onPressed: _isCreatingNewStory ? _addNewPage : _startNewStory,
        child: Icon(_isCreatingNewStory ? Icons.add : Icons.create),
        tooltip: _isCreatingNewStory ? 'إضافة صفحة جديدة' : 'إنشاء قصة جديدة',
      ) : null,
    );
  }

  Widget _buildStoryCreator() {
    if (_showAIOptions) {
      return _buildAIStoryGenerator();
    }
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.edit),
                    label: const Text('إنشاء يدوي'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: !_showAIOptions ? Colors.blue : Colors.grey,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        _showAIOptions = false;
                      });
                    },
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.auto_awesome),
                    label: const Text('إنشاء بالذكاء الاصطناعي'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _showAIOptions ? Colors.purple : Colors.grey,
                      foregroundColor: Colors.white,
                    ),
                    onPressed: () {
                      setState(() {
                        _showAIOptions = true;
                      });
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _titleController,
              decoration: const InputDecoration(
                labelText: 'عنوان القصة',
                border: OutlineInputBorder(),
              ),
              textAlign: TextAlign.right,
              validator: (value) {
                if (value == null || value.isEmpty) {
                  return 'الرجاء إدخال عنوان للقصة';
                }
                return null;
              },
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField<String>(
              value: _storyType,
              decoration: const InputDecoration(
                labelText: 'نوع القصة',
                border: OutlineInputBorder(),
              ),
              items: _storyTypes.map((String type) {
                return DropdownMenuItem<String>(
                  value: type,
                  child: Text(type),
                );
              }).toList(),
              onChanged: (String? newValue) {
                if (newValue != null) {
                  setState(() {
                    _storyType = newValue;
                  });
                }
              },
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('الصفحة ${_currentPageIndex + 1} من ${_pages.length}',
                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: _currentPageIndex > 0
                          ? () => _navigateToPage(_currentPageIndex - 1)
                          : null,
                    ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward),
                      onPressed: _currentPageIndex < _pages.length - 1
                          ? () => _navigateToPage(_currentPageIndex + 1)
                          : null,
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _contentController,
              decoration: const InputDecoration(
                labelText: 'محتوى الصفحة',
                border: OutlineInputBorder(),
                alignLabelWithHint: true,
              ),
              maxLines: 8,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              onChanged: (value) {
                _pages[_currentPageIndex]['content'] = value;
              },
            ),
            const SizedBox(height: 16),
            Center(
              child: Column(
                children: [
                  if (_selectedImage != null) ...[
                    SizedBox(
                      height: 200,
                      width: double.infinity,
                      child: Image.file(
                        _selectedImage!,
                        fit: BoxFit.cover,
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                  ElevatedButton.icon(
                    icon: const Icon(Icons.image),
                    label: Text(_selectedImage == null
                        ? 'إضافة صورة للصفحة'
                        : 'تغيير الصورة'),
                    onPressed: _pickImage,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _isCreatingNewStory = false;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('إلغاء'),
                ),
                ElevatedButton(
                  onPressed: _saveStory,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('حفظ القصة'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAIStoryGenerator() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.edit),
                  label: const Text('إنشاء يدوي'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: !_showAIOptions ? Colors.blue : Colors.grey,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _showAIOptions = false;
                    });
                  },
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.auto_awesome),
                  label: const Text('إنشاء بالذكاء الاصطناعي'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _showAIOptions ? Colors.purple : Colors.grey,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () {
                    setState(() {
                      _showAIOptions = true;
                    });
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          Container(
            decoration: BoxDecoration(
              color: Colors.purple.withOpacity(0.1),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.purple.withOpacity(0.5)),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'إنشاء قصة باستخدام الذكاء الاصطناعي',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.purple,
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'اكتب وصفاً موجزاً للقصة التي ترغب في إنشائها، وسيقوم الذكاء الاصطناعي بكتابة قصة كاملة بناءً على وصفك.',
                  style: TextStyle(fontSize: 14),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: _storyType,
                  decoration: const InputDecoration(
                    labelText: 'نوع القصة',
                    border: OutlineInputBorder(),
                  ),
                  items: _storyTypes.map((String type) {
                    return DropdownMenuItem<String>(
                      value: type,
                      child: Text(type),
                    );
                  }).toList(),
                  onChanged: (String? newValue) {
                    if (newValue != null) {
                      setState(() {
                        _storyType = newValue;
                      });
                    }
                  },
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _promptController,
                  decoration: const InputDecoration(
                    labelText: 'اكتب وصفاً للقصة',
                    hintText: 'مثال: قصة عن قطة تساعد أصدقائها في حل مشاكلهم',
                    border: OutlineInputBorder(),
                  ),
                  maxLines: 3,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _pageCountController,
                  decoration: const InputDecoration(
                    labelText: 'عدد الصفحات',
                    hintText: 'أدخل عدد صفحات القصة (1-10)',
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.right,
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'الرجاء إدخال عدد الصفحات';
                    }
                    try {
                      int pageCount = int.parse(value);
                      if (pageCount < 1 || pageCount > 10) {
                        return 'عدد الصفحات يجب أن يكون بين 1 و 10';
                      }
                    } catch (e) {
                      return 'الرجاء إدخال رقم صحيح';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.auto_awesome),
                    label: _isGeneratingStory
                        ? const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: Colors.white,
                                  strokeWidth: 2,
                                ),
                              ),
                              SizedBox(width: 8),
                              Text('جاري الإنشاء...'),
                            ],
                          )
                        : const Text('إنشاء القصة'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: _isGeneratingStory ? null : _generateAIStory,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (_titleController.text.isNotEmpty) ...[
            const Divider(),
            const SizedBox(height: 16),
            Text(
              'يمكنك تحرير القصة التي تم إنشاؤها:',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: Colors.grey.shade700,
              ),
            ),
            const SizedBox(height: 8),
            Card(
              elevation: 2,
              child: ListTile(
                title: Text(
                  _titleController.text,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text('${_pages.length} صفحات'),
                trailing: ElevatedButton(
                  onPressed: () {
                    setState(() {
                      _showAIOptions = false;
                    });
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                  ),
                  child: const Text('تحرير القصة'),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStoriesList() {
    if (_savedStories.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.auto_stories, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text(
              'لا توجد قصص محفوظة.\nاضغط على الزر أدناه لإنشاء قصة جديدة.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
          ],
        ),
      );
    }

    // print all the data of _savedStories
    print("\n\n\n\n\n");
    print("********** saved stories ********************");
    print(_savedStories);
    // print all the data of _savedStories
    print(_savedStories.map((story) => story.toJson()).toList());
    print("******************************");
    print("\n\n\n\n\n");

    return ListView.builder(
      padding: const EdgeInsets.all(16.0),
      itemCount: _savedStories.length,
      itemBuilder: (context, index) {
        final story = _savedStories[index];
        return Card(
          elevation: 3,
          margin: const EdgeInsets.only(bottom: 16),
          child: ListTile(
            title: Text(
              story.title,
              style: const TextStyle(fontWeight: FontWeight.bold),
              textAlign: TextAlign.right,
            ),
            subtitle: Text(
              '${story.type} • ${_formatDate(story.dateCreated)}',
              textAlign: TextAlign.right,
            ),
            leading: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteStory(story.id),
                  tooltip: 'حذف',
                ),
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => _editStory(story),
                  tooltip: 'تعديل',
                ),
              ],
            ),
            trailing: const Icon(Icons.auto_stories),
            onTap: () => _viewStory(story),
          ),
        );
      },
    );
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }
}

class StoryViewerScreen extends StatefulWidget {
  final Story story;

  const StoryViewerScreen({super.key, required this.story});

  @override
  State<StoryViewerScreen> createState() => _StoryViewerScreenState();
}

class _StoryViewerScreenState extends State<StoryViewerScreen> {
  int _currentPage = 0;
  final PageController _pageController = PageController();

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.story.title),
      ),
      body: Column(
        children: [
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              itemCount: widget.story.pages.length,
              onPageChanged: (index) {
                setState(() {
                  _currentPage = index;
                });
              },
              itemBuilder: (context, index) {
                final page = widget.story.pages[index];
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(16.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (page['image'] != null) ...[
                        SizedBox(
                          height: 200,
                          child: Image.file(
                            File(page['image']),
                            fit: BoxFit.cover,
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                      Container(
                        padding: const EdgeInsets.all(16.0),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.grey.withOpacity(0.3),
                              blurRadius: 5,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          page['content'] ?? '',
                          textAlign: TextAlign.right,
                          textDirection: TextDirection.rtl,
                          style: const TextStyle(
                            fontSize: 18,
                            height: 1.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(vertical: 16.0),
            color: Colors.white,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                TextButton.icon(
                  icon: const Icon(Icons.arrow_back),
                  label: const Text('السابق'),
                  onPressed: _currentPage > 0
                      ? () {
                          _pageController.previousPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      : null,
                ),
                Text(
                  'صفحة ${_currentPage + 1} من ${widget.story.pages.length}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                TextButton.icon(
                  icon: const Icon(Icons.arrow_forward),
                  label: const Text('التالي'),
                  onPressed: _currentPage < widget.story.pages.length - 1
                      ? () {
                          _pageController.nextPage(
                            duration: const Duration(milliseconds: 300),
                            curve: Curves.easeInOut,
                          );
                        }
                      : null,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class Story {
  final String id;
  final String title;
  final String type;
  final DateTime dateCreated;
  final List<Map<String, dynamic>> pages;

  Story({
    required this.id,
    required this.title,
    required this.type,
    required this.dateCreated,
    required this.pages,
  });

  factory Story.fromJson(Map<String, dynamic> json) {
    return Story(
      id: json['id'],
      title: json['title'],
      type: json['type'],
      dateCreated: DateTime.parse(json['dateCreated']),
      pages: List<Map<String, dynamic>>.from(json['pages']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'type': type,
      'dateCreated': dateCreated.toIso8601String(),
      'pages': pages,
    };
  }
}