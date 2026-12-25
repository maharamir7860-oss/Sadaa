
import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart';
import 'package:flutter_contacts/flutter_contacts.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SadaaApp());
}

class SadaaApp extends StatelessWidget {
  const SadaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sadaa',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF101322),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF8B7CFF),
          brightness: Brightness.dark,
        ),
      ),
      home: const SadaaHome(),
    );
  }
}

class ChatMessage {
  final String text;
  final bool isUser;

  ChatMessage({required this.text, required this.isUser});
}

class SadaaHome extends StatefulWidget {
  const SadaaHome({super.key});

  @override
  State<SadaaHome> createState() => _SadaaHomeState();
}

class _SadaaHomeState extends State<SadaaHome> {
  final SpeechToText _speech = SpeechToText();
  final FlutterTts _tts = FlutterTts();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final List<ChatMessage> _messages = [
    ChatMessage(
      text: 'السلام علیکم یار امیر! میں صدا ہوں۔ آپ مجھ سے بات کر سکتے ہیں۔',
      isUser: false,
    ),
  ];

  bool _speechAvailable = false;
  bool _isListening = false;
  bool _isSpeaking = false;
  bool _isBusy = false;

  @override
  void initState() {
    super.initState();
    _initializeAssistant();
  }

  Future<void> _initializeAssistant() async {
    try {
      await _tts.setLanguage('ur-PK');
      await _tts.setSpeechRate(0.45);
      await _tts.setVolume(1.0);

      _tts.setStartHandler(() {
        if (mounted) setState(() => _isSpeaking = true);
      });

      _tts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });

      _tts.setErrorHandler((message) {
        if (mounted) setState(() => _isSpeaking = false);
      });

      final available = await _speech.initialize(
        onStatus: (status) {
          if (mounted) {
            setState(() => _isListening = _speech.isListening);
          }
        },
        onError: (error) {
          if (mounted) {
            setState(() => _isListening = false);
            _showMessage('مائیک میں مسئلہ ہے۔ دوبارہ کوشش کریں۔');
          }
        },
      );

      if (mounted) {
        setState(() => _speechAvailable = available);
      }
    } catch (e) {
      _showMessage('آواز کی سہولت شروع نہیں ہو سکی۔');
    }
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _addMessage(String text, bool isUser) {
    if (text.trim().isEmpty) return;

    setState(() {
      _messages.add(ChatMessage(text: text.trim(), isUser: isUser));
    });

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

  String _getReply(String message) {
    final text = message.toLowerCase();

    if (text.contains('السلام') || text.contains('سلام')) {
      return 'وعلیکم السلام یار امیر! کیسے ہیں آپ؟';
    }

    if (text.contains('کیا حال') || text.contains('کیسے ہو')) {
      return 'میں بالکل ٹھیک ہوں یار امیر! آپ سنائیں کیسے ہیں؟';
    }

    if (text.contains('نام') || text.contains('کون ہو')) {
      return 'میرا نام صدا ہے۔ میں آپ کی ذاتی اردو اسسٹنٹ ہوں۔';
    }

    if (text.contains('شکریہ')) {
      return 'ارے یار امیر! شکریہ کی کوئی بات نہیں۔';
    }

    if (text.contains('وقت')) {
      final now = DateTime.now();
      final hour = now.hour.toString().padLeft(2, '0');
      final minute = now.minute.toString().padLeft(2, '0');
      return 'اس وقت $hour بج کر $minute منٹ ہوئے ہیں۔';
    }

    if (text.contains('خدا حافظ') || text.contains('الوداع')) {
      return 'اللہ حافظ یار امیر! اپنا خیال رکھیے گا۔';
    }

    return 'یار امیر، میں نے آپ کی بات سن لی ہے۔ ابھی میری ابتدائی صلاحیتیں محدود ہیں، لیکن ہم آہستہ آہستہ مجھے بہتر بنائیں گے۔';
  }

  Future<void> _sendMessage() async {
    final message = _controller.text.trim();

    if (message.isEmpty || _isBusy) return;

    _controller.clear();
    _addMessage(message, true);

    setState(() => _isBusy = true);

    final reply = _getReply(message);
    await Future.delayed(const Duration(milliseconds: 500));

    if (!mounted) return;

    _addMessage(reply, false);
    setState(() => _isBusy = false);

    await _speak(reply);
  }

  Future<void> _speak(String text) async {
    try {
      await _tts.stop();
      await _tts.speak(text);
    } catch (e) {
      _showMessage('آواز میں جواب نہیں دیا جا سکا۔');
    }
  }

  // آواز سے WhatsApp رابطہ تلاش کرنے کا نیا فیچر
  String? _extractContactName(String spokenText) {
    String name = spokenText.toLowerCase().trim();

    final commandWords = [
      'صدا',
      'سدا',
      'sadaa',
      'sada',
      'مجھے',
      'ذرا',
      'پلیز',
      'please',
      'کو',
      'کے لیے',
      'کے لئے',
      'میسج',
      'میسیج',
      'پیغام',
      'message',
      'msg',
      'واٹس ایپ',
      'whatsapp',
      'بھیجو',
      'بھیج دو',
      'بھیجیں',
      'کرو',
      'کر دو',
      'کرنا',
      'لکھو',
      'send',
    ];

    for (final word in commandWords) {
      name = name.replaceAll(word, ' ');
    }

    name = name.replaceAll(RegExp(r'[،,.!?]'), ' ');
    name = name.replaceAll(RegExp(r'\s+'), ' ').trim();

    if (name.isEmpty || name.length < 2) return null;

    return name;
  }

  Future<void> _handleVoiceCommand(String spokenText) async {
    final text = spokenText.toLowerCase();

    final isMessageCommand =
        text.contains('میسج') ||
        text.contains('میسیج') ||
        text.contains('پیغام') ||
        text.contains('message') ||
        text.contains('msg') ||
        text.contains('واٹس ایپ') ||
        text.contains('whatsapp');

    if (!isMessageCommand) {
      return;
    }

    final contactName = _extractContactName(spokenText);

    if (contactName == null) {
      await _speak('یار امیر، مجھے رابطے کا نام دوبارہ بتائیں۔');
      return;
    }

    _addMessage(spokenText, true);
    await _speak('$contactName کو تلاش کر رہی ہوں۔');

    if (!mounted) return;

    await _openContacts(initialSearch: contactName);
  }

  Future<void> _startListening() async {
    if (!_speechAvailable) {
      _showMessage('مائیک کی سہولت دستیاب نہیں۔');
      return;
    }

    if (_isBusy) return;

    await _tts.stop();

    if (_speech.isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    try {
      await _speech.listen(
        onResult: (result) async {
          if (!mounted) return;

          setState(() {
            _controller.text = result.recognizedWords;
            _controller.selection = TextSelection.fromPosition(
              TextPosition(offset: _controller.text.length),
            );
          });

          if (result.finalResult) {
            setState(() => _isListening = false);

            final spokenText = result.recognizedWords.trim();

            if (spokenText.isNotEmpty) {
              await _handleVoiceCommand(spokenText);
            }
          }
        },
        localeId: 'ur_PK',
        listenFor: const Duration(seconds: 30),
        pauseFor: const Duration(seconds: 3),
      );

      if (mounted) {
        setState(() => _isListening = _speech.isListening);
      }
    } catch (e) {
      _showMessage('مائیک شروع نہیں ہو سکا۔');
    }
  }

  Future<void> _openContacts({String initialSearch = ''}) async {
    try {
      final permission =
          await FlutterContacts.requestPermission(readonly: true);

      if (!permission) {
        _showMessage('رابطوں تک رسائی کی اجازت نہیں ملی۔');
        return;
      }

      final contacts =
          await FlutterContacts.getContacts(withProperties: true);

      if (!mounted) return;

      if (contacts.isEmpty) {
        _showMessage('موبائل میں کوئی رابطہ نہیں ملا۔');
        return;
      }

      final selectedContact = await showModalBottomSheet<Contact>(
        context: context,
        isScrollControlled: true,
        backgroundColor: const Color(0xFF191D32),
        builder: (context) {
          return _ContactPicker(
            contacts: contacts,
            initialSearch: initialSearch,
          );
        },
      );

      if (selectedContact != null && mounted) {
        await _composeWhatsAppMessage(selectedContact);
      }
    } catch (e) {
      _showMessage('رابطے حاصل نہیں ہو سکے۔ دوبارہ کوشش کریں۔');
    }
  }

  Future<void> _composeWhatsAppMessage(Contact contact) async {
    if (contact.phones.isEmpty) {
      _showMessage('اس رابطے کا فون نمبر محفوظ نہیں ہے۔');
      return;
    }

    final phone = contact.phones.first.number;
    final name = contact.displayName;
    final messageController = TextEditingController();

    await _speak('یار امیر، $name کے لیے کیا پیغام بھیجنا ہے؟');

    if (!mounted) {
      messageController.dispose();
      return;
    }

    final message = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text('پیغام برائے $name'),
          content: TextField(
            controller: messageController,
            autofocus: true,
            minLines: 2,
            maxLines: 5,
            textDirection: TextDirection.rtl,
            decoration: const InputDecoration(
              hintText: 'اپنا WhatsApp پیغام لکھیں...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('منسوخ'),
            ),
            FilledButton(
              onPressed: () {
                final value = messageController.text.trim();
                if (value.isNotEmpty) {
                  Navigator.pop(dialogContext, value);
                }
              },
              child: const Text('پیغام تیار کریں'),
            ),
          ],
        );
      },
    );

    messageController.dispose();

    if (message == null || message.isEmpty || !mounted) return;

    await _speak('یار امیر، $name کے لیے آپ کا پیغام یہ ہے: $message');

    if (!mounted) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('پیغام کی تصدیق'),
          content: Text(
            'رابطہ: $name\n\nپیغام:\n$message\n\nکیا WhatsApp کھول دوں؟',
            textDirection: TextDirection.rtl,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, false),
              child: const Text('نہیں'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: const Text('WhatsApp کھولیں'),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await _openWhatsApp(phone, message);
    }
  }

  Future<void> _openWhatsApp(String phone, String message) async {
    String number = phone.replaceAll(RegExp(r'[^0-9]'), '');

    if (number.startsWith('0')) {
      number = '92${number.substring(1)}';
    }

    if (number.isEmpty) {
      _showMessage('فون نمبر درست نہیں ہے۔');
      return;
    }

    final uri = Uri.https(
      'wa.me',
      '/$number',
      {'text': message},
    );

    final selectedAccount = await showDialog<String>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text('WhatsApp اکاؤنٹ منتخب کریں'),
          content: const Text(
            'آپ کس WhatsApp اکاؤنٹ سے پیغام بھیجنا چاہتے ہیں؟',
            textDirection: TextDirection.rtl,
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext, null),
              child: const Text('منسوخ'),
            ),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'com.whatsapp.w4b');
              },
              child: const Text('دوستوں والا Business'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.pop(dialogContext, 'com.whatsapp');
              },
              child: const Text('پرائیویٹ WhatsApp'),
            ),
          ],
        );
      },
    );

    if (selectedAccount == null) return;

    try {
      final intent = AndroidIntent(
        action: 'android.intent.action.VIEW',
        data: uri.toString(),
        package: selectedAccount,
      );

      await intent.launch();

      _showMessage(
        'WhatsApp کھل گیا تو پیغام چیک کریں اور خود Send دبائیں۔',
      );
    } catch (e) {
      _showMessage(
        'منتخب WhatsApp نہیں کھل سکا۔ دیکھیں کہ وہ موبائل میں انسٹال ہے یا نہیں۔',
      );
    }
  }

  @override
  void dispose() {
    _speech.stop();
    _tts.stop();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        appBar: AppBar(
          backgroundColor: const Color(0xFF191D32),
          title: const Row(
            children: [
              Icon(Icons.graphic_eq, color: Color(0xFFAA9AFF)),
              SizedBox(width: 10),
              Text(
                'صدا',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          actions: [
            IconButton(
              onPressed: () => _openContacts(),
              icon: const Icon(
                Icons.contacts,
                color: Color(0xFFAA9AFF),
              ),
              tooltip: 'WhatsApp رابطے',
            ),
            IconButton(
              onPressed: () async {
                await _tts.stop();
                if (mounted) {
                  setState(() => _isSpeaking = false);
                }
              },
              icon: const Icon(Icons.volume_off),
              tooltip: 'آواز بند کریں',
            ),
          ],
        ),
        body: Column(
          children: [
            Expanded(
              child: ListView.builder(
                controller: _scrollController,
                padding: const EdgeInsets.all(16),
                itemCount: _messages.length,
                itemBuilder: (context, index) {
                  final message = _messages[index];

                  return Align(
                    alignment: message.isUser
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    child: Container(
                      constraints: const BoxConstraints(maxWidth: 300),
                      margin: const EdgeInsets.symmetric(vertical: 7),
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: message.isUser
                            ? const Color(0xFF6555B9)
                            : const Color(0xFF242940),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Text(
                        message.text,
                        style: const TextStyle(
                          fontSize: 16,
                          height: 1.6,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
            if (_isBusy)
              const Padding(
                padding: EdgeInsets.all(8),
                child: Text(
                  'صدا جواب تیار کر رہی ہے...',
                  style: TextStyle(color: Colors.white70),
                ),
              ),
            Container(
              padding: const EdgeInsets.all(12),
              color: const Color(0xFF191D32),
              child: SafeArea(
                child: Row(
                  children: [
                    IconButton(
                      onPressed: _startListening,
                      icon: Icon(
                        _isListening ? Icons.stop_circle : Icons.mic,
                        color: _isListening
                            ? Colors.redAccent
                            : const Color(0xFFAA9AFF),
                        size: 30,
                      ),
                      tooltip: 'بولنے کے لیے دبائیں',
                    ),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textDirection: TextDirection.rtl,
                        minLines: 1,
                        maxLines: 4,
                        decoration: InputDecoration(
                          hintText: 'اپنا پیغام لکھیں...',
                          filled: true,
                          fillColor: const Color(0xFF292E46),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(25),
                            borderSide: BorderSide.none,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      onPressed: _sendMessage,
                      icon: const Icon(
                        Icons.send_rounded,
                        color: Color(0xFFAA9AFF),
                        size: 28,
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

class _ContactPicker extends StatefulWidget {
  final List<Contact> contacts;
  final String initialSearch;

  const _ContactPicker({
    required this.contacts,
    this.initialSearch = '',
  });

  @override
  State<_ContactPicker> createState() => _ContactPickerState();
}

class _ContactPickerState extends State<_ContactPicker> {
  late String searchText;
  late TextEditingController searchController;

  @override
  void initState() {
    super.initState();
    searchText = widget.initialSearch;
    searchController = TextEditingController(text: searchText);
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.contacts.where((contact) {
      return contact.displayName
          .toLowerCase()
          .contains(searchText.toLowerCase());
    }).toList();

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.75,
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text(
                'WhatsApp رابطہ منتخب کریں',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: searchController,
                autofocus: true,
                onChanged: (value) {
                  setState(() => searchText = value);
                },
                decoration: const InputDecoration(
                  hintText: 'رابطہ تلاش کریں...',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: filtered.isEmpty
                  ? const Center(child: Text('کوئی رابطہ نہیں ملا۔'))
                  : ListView.builder(
                      itemCount: filtered.length,
                      itemBuilder: (context, index) {
                        final contact = filtered[index];

                        return ListTile(
                          leading: const CircleAvatar(
                            child: Icon(Icons.person),
                          ),
                          title: Text(contact.displayName),
                          subtitle: Text(
                            contact.phones.isNotEmpty
                                ? contact.phones.first.number
                                : 'نمبر موجود نہیں',
                          ),
                          onTap: () {
                            Navigator.pop(context, contact);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
