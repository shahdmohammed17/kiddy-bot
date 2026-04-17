import 'dart:io';
import 'dart:typed_data';
import 'package:ai/chat_model.dart';
import 'package:ai/database/database_helper.dart';
import 'package:ai/database/file_handler.dart';
import 'package:ai/keys.dart';
import 'package:ai/shared_pref.dart';
import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  _ChatScreenState createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _textController = TextEditingController();
  final List<ChatMessage> _messages = [];
  final ScrollController _scrollController = ScrollController();
  late GenerativeModel _model;
  bool _isAnalyzing = false;
  bool _isLoading = true;

  String defultText =
      ' جاوب الاسئله وحلل الصور والفيديوهات والمقاطع الصوتيه من عمر 9ل14  مع التشجيع علي الاسئله وتوضيح الاجابه باللغه العربيه الفصحي والإختصار في الرد ';

  final TextEditingController _controller = TextEditingController(
    text:
        ' جاوب الاسئله وحلل الصور والفيديوهات والمقاطع الصوتيه من عمر 9ل14  مع التشجيع علي الاسئله وتوضيح الاجابه باللغه العربيه الفصحي والإختصار في الرد ',
  );

  @override
  void initState() {
    super.initState();
    _model = GenerativeModel(model: 'gemini-1.5-flash', apiKey: geminiApiKey);
    _loadChatHistory();
  }

  Future<void> _loadChatHistory() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final username = CachedHelper.getUserName();
      final messages = await DatabaseHelper.instance.getMessages(username);

      setState(() {
        _messages.clear();
        for (var dbMessage in messages) {
          Widget? mediaWidget;
          if (dbMessage.hasMedia && dbMessage.mediaPath != null && dbMessage.mediaType != null) {
            mediaWidget = FileHandler.getMediaWidget(dbMessage.mediaPath, dbMessage.mediaType);
          }
          
          _messages.add(ChatMessage(
            text: dbMessage.text,
            isUserMessage: dbMessage.isUserMessage,
            mediaWidget: mediaWidget,
          ));
        }
        _isLoading = false;
      });
      
      // Scroll to bottom after loading messages
      if (_messages.isNotEmpty) {
        _scrollToBottom();
      }
    } catch (e) {
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error loading chat history: $e'),
        ),
      );
    }
  }

  Future<void> _saveMessage(String text, bool isUserMessage, {Uint8List? mediaBytes, String? mediaType}) async {
    final username = CachedHelper.getUserName();
    String? mediaPath;
    
    // Save media file if provided
    if (mediaBytes != null && mediaType != null) {
      mediaPath = await FileHandler.saveMediaToFile(mediaBytes, mediaType);
    }
    
    final message = ChatMessageDB(
      text: text,
      isUserMessage: isUserMessage,
      hasMedia: mediaPath != null,
      mediaPath: mediaPath,
      mediaType: mediaType,
      timestamp: DateTime.now().millisecondsSinceEpoch,
      username: username,
    );
    
    await DatabaseHelper.instance.insertMessage(message);
  }

  Future<void> _analyzeContent(String type, dynamic data) async {
    if (_isAnalyzing) return;
    _isAnalyzing = true;

    setState(() {
      _messages.add(ChatMessage(
          text: 'جاري التحليل...', isUserMessage: false, isLoading: true));
      _scrollToBottom();
    });

    try {
      List<Content> contentList = [Content.text(_controller.text)];
      contentList.add(type == 'نص'
          ? Content.text(data as String)
          : Content.multi([
              DataPart(
                  type == 'صورة'
                      ? 'image/jpeg'
                      : type == 'صوت'
                          ? 'audio/mpeg'
                          : 'video/mp4',
                  data as Uint8List)
            ]));

      final response = await _model.generateContent(contentList);
      final responseText = response.text ?? 'لم يتم تلقي رد من API.';

      setState(() {
        _messages.removeLast();
        _messages.add(ChatMessage(
            text: responseText,
            isUserMessage: false));
        _scrollToBottom();
      });
      
      // Save AI response to database
      await _saveMessage(responseText, false);
    } catch (e) {
      setState(() {
        _messages.removeLast();
        _messages.add(ChatMessage(text: 'خطأ: $e', isUserMessage: false));
        _scrollToBottom();
      });
      
      // Save error message to database
      await _saveMessage('خطأ: $e', false);
    } finally {
      _isAnalyzing = false;
    }
  }

  Future<Uint8List?> _pickFile(String type) async {
    if (type == 'صورة') {
      final picker = ImagePicker();
      final pickedFile = await picker.pickImage(source: ImageSource.gallery);
      return pickedFile != null ? await pickedFile.readAsBytes() : null;
    } else {
      final result = await FilePicker.platform
          .pickFiles(type: type == 'صوت' ? FileType.audio : FileType.video);
      if (result == null) return null;
      return result.files.single.bytes ??
          await File(result.files.single.path!).readAsBytes();
    }
  }

  void _handleMediaSelection(String type) async {
    final bytes = await _pickFile(type);
    if (bytes == null) return;

    Widget mediaWidget;
    if (type == 'صورة') {
      mediaWidget = Image.memory(bytes, width: 200, height: 200);
    } else if (type == 'فيديو') {
      mediaWidget = const Icon(Icons.videocam, size: 50);
    } else {
      mediaWidget = const Icon(Icons.audiotrack, size: 50);
    }

    setState(() {
      _messages.add(ChatMessage(
          text: type, isUserMessage: true, mediaWidget: mediaWidget));
      _scrollToBottom();
    });
    
    // Save user media message to database
    String mediaType = type == 'صورة' ? 'image' : type == 'صوت' ? 'audio' : 'video';
    await _saveMessage(type, true, mediaBytes: bytes, mediaType: mediaType);

    _analyzeContent(type, bytes);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
        actions: [
          IconButton(
            onPressed: () {
              // show Dialog to change the default text
              showDialog<void>(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Text('تعديل النص الافتراضي'),
                    content: TextField(
                      maxLines: 6,
                      controller: _controller,
                      decoration: const InputDecoration(
                        hintText: 'النص الافتراضي',
                        disabledBorder: OutlineInputBorder(),
                        enabledBorder: OutlineInputBorder(),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          setState(() {
                            defultText = _controller.text;
                          });
                          Navigator.pop(context);
                        },
                        child: const Text('حفظ'),
                      ),
                      TextButton(
                        onPressed: () {
                          Navigator.pop(context);
                        },
                        child: const Text('إلغاء'),
                      ),
                    ],
                  );
                },
              );
            },
            icon: const Icon(Icons.settings),
          ),
          IconButton(
            onPressed: () async {
              final result = await showDialog<bool>(
                context: context,
                builder: (context) {
                  return AlertDialog(
                    title: const Text('مسح المحادثة'),
                    content: const Text('هل أنت متأكد من مسح المحادثة؟'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(false),
                        child: const Text('إلغاء'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(context).pop(true),
                        child: const Text('مسح'),
                      ),
                    ],
                  );
                },
              );
              
              if (result == true) {
                final username = CachedHelper.getUserName();
                await DatabaseHelper.instance.deleteAllMessages(username);
                setState(() {
                  _messages.clear();
                });
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('تم مسح المحادثة بنجاح'),
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.delete),
          ),
        ],
        title: Text('مرحبا، ${CachedHelper.getUserName()}'),
        automaticallyImplyLeading: false,
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _messages.isEmpty
                    ? Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Center(
                          child: Text(
                            'مرحبا، ${CachedHelper.getUserName()}, يمكنك البدء بالمحادثة...',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scrollController,
                        itemCount: _messages.length,
                        itemBuilder: (context, index) {
                          final message = _messages[index];
                          return Column(
                            crossAxisAlignment: message.isUserMessage
                                ? CrossAxisAlignment.start
                                : CrossAxisAlignment.end,
                            children: [
                              const SizedBox(height: 8),
                              if (message.mediaWidget != null) message.mediaWidget!,
                              Column(
                                crossAxisAlignment: message.isUserMessage
                                    ? CrossAxisAlignment.start
                                    : CrossAxisAlignment.end,
                                children: [
                                  Container(
                                    width: message.isUserMessage
                                        ? MediaQuery.of(context).size.width * 0.6
                                        : MediaQuery.of(context).size.width * 0.9,
                                    margin: const EdgeInsets.symmetric(
                                        vertical: 4, horizontal: 8),
                                    padding: const EdgeInsets.all(12),
                                    decoration: BoxDecoration(
                                      color: message.isUserMessage
                                          ? Colors.pink.withOpacity(0.1)
                                          : Colors.grey.shade200,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Column(
                                        crossAxisAlignment: message.isUserMessage
                                            ? CrossAxisAlignment.start
                                            : CrossAxisAlignment.end,
                                        children: [
                                          Text(
                                            message.isUserMessage
                                                ? CachedHelper.getUserName()
                                                : 'المساعد الذكي',
                                            style: TextStyle(
                                              fontWeight: FontWeight.bold,
                                              color: message.isUserMessage
                                                  ? Colors.pink
                                                  : Colors.teal,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          message.isLoading
                                              ? const Text('جاري التحليل...')
                                              : Text(message.text)
                                        ]),
                                  ),
                                ],
                              ),
                            ],
                          );
                        },
                      ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.attach_file),
                  onPressed: _showMediaTypeSelector,
                ),
                Expanded(
                  child: TextField(
                    controller: _textController,
                    decoration: const InputDecoration(
                        hintText: 'اكتب رسالتك...',
                        border: OutlineInputBorder()),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send),
                  onPressed: () async {
                    final text = _textController.text.trim();
                    if (text.isEmpty) return;
                    
                    // Add user message to UI
                    setState(() {
                      _messages.add(ChatMessage(text: text, isUserMessage: true));
                      _scrollToBottom();
                    });
                    
                    // Save user message to database
                    await _saveMessage(text, true);
                    
                    _textController.clear();
                    _analyzeContent('نص', text);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  void _showMediaTypeSelector() {
    showModalBottomSheet(
      context: context,
      builder: (context) => Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ListTile(
              leading: const Icon(Icons.image),
              title: const Text('صورة'),
              onTap: () {
                Navigator.pop(context);
                _handleMediaSelection('صورة');
              }),
          ListTile(
              leading: const Icon(Icons.audiotrack),
              title: const Text('صوت'),
              onTap: () {
                Navigator.pop(context);
                _handleMediaSelection('صوت');
              }),
          ListTile(
              leading: const Icon(Icons.videocam),
              title: const Text('فيديو'),
              onTap: () {
                Navigator.pop(context);
                _handleMediaSelection('فيديو');
              }),
        ],
      ),
    );
  }
}
