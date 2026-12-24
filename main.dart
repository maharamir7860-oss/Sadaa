
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:url_launcher/url_launcher.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const SadaaApp());
}

// ============================================================
// 1. صداء ایپ کا مرکزی ڈیزائن
// ============================================================

class SadaaApp extends StatelessWidget {
  const SadaaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'صداء',
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF087E68),
          brightness: Brightness.light,
        ),
        scaffoldBackgroundColor: const Color(0xFFF4F8F6),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0xFF087E68),
          foregroundColor: Colors.white,
          centerTitle: true,
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: SadaaHome(),
      ),
    );
  }
}

// ============================================================
// 2. مرکزی اسکرین
// ============================================================

class SadaaHome extends StatefulWidget {
  const SadaaHome({super.key});

  @override
  State<SadaaHome> createState() => _SadaaHomeState();
}

class _SadaaHomeState extends State<SadaaHome> {
  final stt.SpeechToText _speech = stt.SpeechToText();

  final TextEditingController _nameController =
      TextEditingController();

  final TextEditingController _messageController =
      TextEditingController();

  bool _speechReady = false;
  bool _initializingSpeech = false;
  bool _isListening = false;
  bool _isSearching = false;
  bool _isOpeningWhatsApp = false;

  String _status = 'صداء میں خوش آمدید!';
  String _speechError = '';

  List<Contact> _matches = [];

  Contact? _selectedContact;

  String? _selectedPhone;

  List<String> _availablePhones = [];

  // ----------------------------------------------------------
  // ایپ شروع ہونے پر
  // ----------------------------------------------------------

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _messageController.dispose();
    _speech.cancel();
    super.dispose();
  }

  // ==========================================================
  // 3. پیغام دکھانے کا فنکشن
  // ==========================================================

  void _showMessage(String message) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 3),
        ),
      );
  }

  // ==========================================================
  // 4. مائیکروفون کی اجازت اور آواز کی سہولت
  // ==========================================================

  Future<bool> _initializeSpeech() async {
    if (_speechReady) return true;

    if (_initializingSpeech) return false;

    _initializingSpeech = true;

    try {
      final permission = await Permission.microphone.request();

      if (!permission.isGranted) {
        _showMessage(
          'مائیکروفون کی اجازت نہیں ملی۔ '
          'فون کی ترتیبات میں اجازت فعال کریں۔',
        );
        return false;
      }

      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;

          setState(() {
            _isListening = status == 'listening';
          });
        },
        onError: (error) {
          if (!mounted) return;

          setState(() {
            _isListening = false;
            _speechError = error.errorMsg;
            _status =
                'آواز شناخت نہیں ہو سکی۔ دوبارہ کوشش کریں۔';
          });
        },
      );

      if (!available) {
        _showMessage(
          'اس فون میں آواز شناخت کی سہولت دستیاب نہیں۔',
        );
        return false;
      }

      _speechReady = true;

      return true;
    } catch (e) {
      _showMessage(
        'آواز کی سہولت شروع کرنے میں مسئلہ پیش آیا۔',
      );
      return false;
    } finally {
      _initializingSpeech = false;
    }
  }

  // ==========================================================
  // 5. فون میں دستیاب اردو زبان تلاش کرنا
  // ==========================================================

  Future<String?> _getUrduLocale() async {
    try {
      final locales = await _speech.locales();

      if (locales.isEmpty) return null;

      for (final locale in locales) {
        if (locale.localeId.toLowerCase() == 'ur_pk') {
          return locale.localeId;
        }
      }

      for (final locale in locales) {
        if (locale.localeId.toLowerCase().startsWith('ur')) {
          return locale.localeId;
        }
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  // ==========================================================
  // 6. آواز سننا
  // ==========================================================

  Future<void> _startListening({
    required bool forContactName,
  }) async {
    if (_isListening) {
      await _speech.stop();
    }

    final ready = await _initializeSpeech();

    if (!ready) return;

    final locale = await _getUrduLocale();

    if (locale == null) {
      _showMessage(
        'آپ کے فون میں اردو آواز شناخت کی زبان موجود نہیں۔ '
        'اردو زبان کی سہولت انسٹال کریں۔',
      );
      return;
    }

    if (!mounted) return;

    setState(() {
      _isListening = true;
      _speechError = '';
      _status = forContactName
          ? 'رابطے کا نام سن رہا ہوں...'
          : 'آپ کا اردو پیغام سن رہا ہوں...';
    });

    try {
      await _speech.listen(
        localeId: locale,
        listenFor: Duration(
          seconds: forContactName ? 12 : 30,
        ),
        pauseFor: const Duration(seconds: 4),
        partialResults: true,
        onResult: (result) {
          if (!mounted) return;

          final recognized = result.recognizedWords.trim();

          if (recognized.isEmpty) return;

          setState(() {
            if (forContactName) {
              _nameController.text = recognized;
            } else {
              _messageController.text =
                  UrduRoman.transliterate(recognized);
            }
          });

          if (result.finalResult && forContactName) {
            _findContact();
          }
        },
      );
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _isListening = false;
        _status = 'آواز شروع نہیں ہو سکی۔ دوبارہ کوشش کریں۔';
      });
    }
  }

  // ==========================================================
  // 7. رابطے کے نام کو صاف کرنا
  // ==========================================================

  String _normalizeName(String value) {
    return value
        .replaceAll(RegExp(r'[\u064B-\u065F\u0670]'), '')
        .replaceAll('ي', 'ی')
        .replaceAll('ك', 'ک')
        .replaceAll(RegExp(r'[\s،,.!?؟؛:()\-]'), '')
        .trim()
        .toLowerCase();
  }

  // ==========================================================
  // 8. رابطوں کی فہرست میں تلاش کرنا
  // ==========================================================

  Future<void> _findContact() async {
    if (_isSearching) return;

    final query = _normalizeName(_nameController.text);

    if (query.isEmpty) {
      _showMessage('براہ کرم رابطے کا نام بولیں یا لکھیں۔');
      return;
    }

    setState(() {
      _isSearching = true;
      _matches = [];
      _selectedContact = null;
      _selectedPhone = null;
      _availablePhones = [];
      _status = 'رابطے تلاش کیے جا رہے ہیں...';
    });

    try {
      final permission = await Permission.contacts.request();

      if (!permission.isGranted) {
        _showMessage(
          'رابطوں تک رسائی کی اجازت نہیں ملی۔',
        );
        return;
      }

      final contacts = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
      );

      // پہلے مکمل نام کی مماثلت تلاش کریں۔
      final exactMatches = contacts.where((contact) {
        return _normalizeName(contact.displayName) == query &&
            contact.phones.isNotEmpty;
      }).toList();

      // اگر مکمل نام نہ ملے تو جزوی مماثلت تلاش کریں۔
      final partialMatches = contacts.where((contact) {
        final name = _normalizeName(contact.displayName);

        return name.contains(query) &&
            contact.phones.isNotEmpty;
      }).toList();

      final results = exactMatches.isNotEmpty
          ? exactMatches
          : partialMatches;

      if (!mounted) return;

      setState(() {
        _matches = results;

        if (results.isEmpty) {
          _status = 'کوئی رابطہ نہیں ملا۔ نام دوبارہ چیک کریں۔';
        } else if (results.length == 1) {
          _selectContact(results.first);
          _status = 'رابطہ کامیابی سے مل گیا۔';
        } else {
          _status =
              'ایک سے زیادہ رابطے ملے۔ درست رابطہ منتخب کریں۔';
        }
      });
    } catch (_) {
      _showMessage(
        'رابطوں کی فہرست پڑھنے میں مسئلہ پیش آیا۔',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSearching = false;
        });
      }
    }
  }

  // ==========================================================
  // 9. رابطہ منتخب کرنا
  // ==========================================================

  void _selectContact(Contact contact) {
    if (contact.phones.isEmpty) {
      _showMessage('اس رابطے میں کوئی فون نمبر موجود نہیں۔');
      return;
    }

    setState(() {
      _selectedContact = contact;

      _availablePhones = contact.phones
          .map((phone) => phone.number.trim())
          .where((number) => number.isNotEmpty)
          .toSet()
          .toList();

      _selectedPhone = _availablePhones.isNotEmpty
          ? _availablePhones.first
          : null;
    });
  }

  // ==========================================================
  // 10. فون نمبر کو بین الاقوامی شکل میں تبدیل کرنا
  // ==========================================================

  String _formatPhoneNumber(String rawNumber) {
    String number = rawNumber.replaceAll(
      RegExp(r'[^0-9+]'),
      '',
    );

    if (number.startsWith('+')) {
      number = number.substring(1);
    } else if (number.startsWith('00')) {
      number = number.substring(2);
    } else if (number.startsWith('0')) {
      // پاکستان کا مقامی نمبر
      number = '92${number.substring(1)}';
    }

    return number;
  }

  // ==========================================================
  // 11. WhatsApp میں پیغام کا ڈرافٹ کھولنا
  // ==========================================================

  Future<void> _openWhatsAppDraft() async {
    if (_isOpeningWhatsApp) return;

    if (_selectedContact == null) {
      _showMessage('پہلے رابطہ منتخب کریں۔');
      return;
    }

    if (_selectedPhone == null || _selectedPhone!.isEmpty) {
      _showMessage('منتخب رابطے میں نمبر موجود نہیں۔');
      return;
    }

    final message = _messageController.text.trim();

    if (message.isEmpty) {
      _showMessage('پیغام خالی ہے۔ پہلے پیغام بولیں۔');
      return;
    }

    final phone = _formatPhoneNumber(_selectedPhone!);

    if (!RegExp(r'^[0-9]{8,15}$').hasMatch(phone)) {
      _showMessage(
        'فون نمبر درست نہیں۔ رابطے میں نمبر چیک کریں۔',
      );
      return;
    }

    setState(() {
      _isOpeningWhatsApp = true;
      _status = 'WhatsApp کھولا جا رہا ہے...';
    });

    try {
      final uri = Uri(
        scheme: 'whatsapp',
        host: 'send',
        queryParameters: {
          'phone': phone,
          'text': message,
        },
      );

      final opened = await launchUrl(
        uri,
        mode: LaunchMode.externalApplication,
      );

      if (!mounted) return;

      if (opened) {
        _showMessage(
          'WhatsApp کھل گیا۔ پیغام چیک کرکے خود بھیجیں۔',
        );
        setState(() {
          _status = 'WhatsApp میں ڈرافٹ تیار ہے۔';
        });
      } else {
        _showMessage(
          'WhatsApp نہیں کھل سکا۔ '
          'براہ کرم WhatsApp انسٹال یا اپ ڈیٹ کریں۔',
        );
      }
    } on PlatformException {
      _showMessage(
        'WhatsApp کھولنے میں مسئلہ پیش آیا۔',
      );
    } catch (_) {
      _showMessage(
        'WhatsApp دستیاب نہیں یا کھولنے میں خرابی ہوئی۔',
      );
    } finally {
      if (mounted) {
        setState(() {
          _isOpeningWhatsApp = false;
        });
      }
    }
  }

  // ==========================================================
  // 12. مکمل انٹرفیس
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'صداء',
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'ایپ کی معلومات',
            icon: const Icon(Icons.info_outline),
            onPressed: () {
              showAboutDialog(
                context: context,
                applicationName: 'صداء',
                applicationVersion: '1.0.0',
                applicationLegalese:
                    'ذاتی استعمال کے لیے اردو آواز سے پیغام تیار کرنے والی ایپ',
              );
            },
          ),
        ],
      ),

      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [

            // ایپ کا تعارف

            const SizedBox(height: 10),

            const Icon(
              Icons.record_voice_over_rounded,
              size: 65,
              color: Color(0xFF087E68),
            ),

            const SizedBox(height: 10),

            const Text(
              'بولیں اردو میں، لکھیں رومن اردو میں',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 8),

            const Text(
              'اپنی آواز سے رابطہ منتخب کریں اور WhatsApp پیغام تیار کریں۔',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14),
            ),

            const SizedBox(height: 22),

            // رابطے کا کارڈ

            _sectionCard(
              title: '۱۔ رابطے کا نام',
              icon: Icons.person,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  TextField(
                    controller: _nameController,
                    textAlign: TextAlign.right,
                    textDirection: TextDirection.rtl,
                    decoration: const InputDecoration(
                      hintText: 'مثلاً: علی بھائی',
                      border: OutlineInputBorder(),
                      prefixIcon: Icon(Icons.person_search),
                    ),
                  ),

                  const SizedBox(height: 12),

                  FilledButton.icon(
                    onPressed: _isListening
                        ? null
                        : () {
                            _startListening(
                              forContactName: true,
                            );
                          },
                    icon: const Icon(Icons.mic),
                    label: const Text('رابطے کا نام بولیں'),
                  ),

                  const SizedBox(height: 8),

                  OutlinedButton.icon(
                    onPressed:
                        _isSearching ? null : _findContact,
                    icon: const Icon(Icons.search),
                    label: const Text('رابطہ تلاش کریں'),
                  ),

                  if (_matches.length > 1) ...[
                    const Divider(height: 25),

                    const Text(
                      'درست رابطہ منتخب کریں:',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    ..._matches.map((contact) {
                      return RadioListTile<Contact>(
                        value: contact,
                        groupValue: _selectedContact,
                        title: Text(contact.displayName),
                        subtitle: Text(
                          contact.phones.first.number,
                        ),
                        onChanged: (value) {
                          if (value != null) {
                            _selectContact(value);
                          }
                        },
                      );
                    }),
                  ],

                  if (_selectedContact != null) ...[
                    const Divider(height: 25),

                    Text(
                      'منتخب رابطہ: ${_selectedContact!.displayName}',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF087E68),
                      ),
                    ),

                    const SizedBox(height: 10),

                    if (_availablePhones.length > 1)
                      DropdownButtonFormField<String>(
                        value: _selectedPhone,
                        isExpanded: true,
                        decoration: const InputDecoration(
                          labelText: 'فون نمبر منتخب کریں',
                          border: OutlineInputBorder(),
                        ),
                        items: _availablePhones.map((phone) {
                          return DropdownMenuItem<String>(
                            value: phone,
                            child: Text(
                              phone,
                              textDirection: TextDirection.ltr,
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedPhone = value;
                          });
                        },
                      )
                    else
                      Text(
                        'نمبر: ${_selectedPhone ?? ''}',
                        textDirection: TextDirection.ltr,
                        textAlign: TextAlign.right,
                      ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 16),

            // پیغام کا کارڈ

            _sectionCard(
              title: '۲۔ اپنا پیغام بولیں',
              icon: Icons.message,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [

                  FilledButton.icon(
                    onPressed: _isListening
                        ? null
                        : () {
                            _startListening(
                              forContactName: false,
                            );
                          },
                    icon: const Icon(Icons.mic),
                    label: const Text(
                      'اردو میں پیغام بولیں',
                    ),
                  ),

                  const SizedBox(height: 14),

                  const Text(
                    'رومن اردو پیغام (آپ اسے ایڈٹ بھی کر سکتے ہیں):',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 8),

                  TextField(
                    controller: _messageController,
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.left,
                    minLines: 4,
                    maxLines: 7,
                    keyboardType: TextInputType.multiline,
                    decoration: const InputDecoration(
                      hintText: 'Assalam o Alaikum...',
                      border: OutlineInputBorder(),
                      alignLabelWithHint: true,
                    ),
                  ),

                  const SizedBox(height: 8),

                  OutlinedButton.icon(
                    onPressed: () {
                      setState(() {
                        _messageController.clear();
                      });
                    },
                    icon: const Icon(Icons.delete_outline),
                    label: const Text('پیغام صاف کریں'),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // WhatsApp بٹن

            SizedBox(
              height: 55,
              child: FilledButton.icon(
                onPressed: _isOpeningWhatsApp
                    ? null
                    : _openWhatsAppDraft,
                icon: const Icon(Icons.chat),
                label: const Text(
                  'WhatsApp میں ڈرافٹ کھولیں',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: FilledButton.styleFrom(
                  backgroundColor: const Color(0xFF087E68),
                  foregroundColor: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 18),

            // اسٹیٹس

            Card(
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [

                    const Text(
                      'ایپ کی موجودہ حالت',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 8),

                    Text(
                      _status,
                      textAlign: TextAlign.center,
                    ),

                    if (_isListening ||
                        _isSearching ||
                        _isOpeningWhatsApp)
                      const Padding(
                        padding: EdgeInsets.only(top: 12),
                        child: CircularProgressIndicator(),
                      ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 12),

            const Text(
              'آپ کی حفاظت ہماری ترجیح ہے۔ صداء آپ کی اجازت کے بغیر کوئی پیغام نہیں بھیجتی۔ WhatsApp میں آخری Send بٹن ہمیشہ آپ کے اختیار میں ہے۔',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),

            const SizedBox(height: 25),
          ],
        ),
      ),
    );
  }

  // ==========================================================
  // 13. کارڈ بنانے کا مشترکہ فنکشن
  // ==========================================================

  Widget _sectionCard({
    required String title,
    required IconData icon,
    required Widget child,
  }) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [

            Row(
              children: [
                Icon(
                  icon,
                  color: const Color(0xFF087E68),
                ),

                const SizedBox(width: 8),

                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 15),

            child,
          ],
        ),
      ),
    );
  }
}

// ============================================================
// 14. اردو سے رومن اردو تبدیل کرنے کا مکمل مقامی کوڈ
// ============================================================

class UrduRoman {

  // عام اردو الفاظ کے لیے بہتر نتائج کی لغت۔

  static const Map<String, String> _dictionary = {

    'السلام': 'Assalam',
    'علیکم': 'Alaikum',
    'وعلیکم': 'Wa Alaikum',
    'سلام': 'Salam',
    'آپ': 'Aap',
    'بھائی': 'Bhai',
    'بہن': 'Behan',
    'کیسے': 'Kaise',
    'کیسی': 'Kaisi',
    'ہیں': 'Hain',
    'ہے': 'Hai',
    'ہو': 'Ho',
    'ہوں': 'Hoon',
    'ہم': 'Hum',
    'میں': 'Main',
    'میرا': 'Mera',
    'میری': 'Meri',
    'آپکا': 'Aapka',
    'آپکی': 'Aapki',
    'کیا': 'Kya',
    'حال': 'Haal',
    'خیریت': 'Khairiyat',
    'ٹھیک': 'Theek',
    'شکریہ': 'Shukriya',
    'بہت': 'Bohat',
    'اچھا': 'Achha',
    'اچھی': 'Achhi',
    'نہیں': 'Nahi',
    'ہاں': 'Haan',
    'جی': 'Ji',
    'آج': 'Aaj',
    'کل': 'Kal',
    'ابھی': 'Abhi',
    'بعد': 'Baad',
    'پھر': 'Phir',
    'بات': 'Baat',
    'کرو': 'Karo',
    'کریں': 'Karein',
    'کرنا': 'Karna',
    'کروں': 'Karoon',
    'کہاں': 'Kahan',
    'کب': 'Kab',
    'کیوں': 'Kyun',
    'کون': 'Kaun',
    'کبھی': 'Kabhi',
    'گھر': 'Ghar',
    'آؤ': 'Aao',
    'آنا': 'Aana',
    'جانا': 'Jana',
    'جاؤ': 'Jao',
    'رہا': 'Raha',
    'رہی': 'Rahi',
    'رہے': 'Rahe',
    'اللہ': 'Allah',
    'حافظ': 'Hafiz',
    'خدا': 'Khuda',
    'مصروف': 'Masroof',
    'دوست': 'Dost',
    'پیار': 'Pyar',
    'محبت': 'Mohabbat',
    'جلدی': 'Jaldi',
    'مجھے': 'Mujhe',
    'تمہیں': 'Tumhein',
    'تم': 'Tum',
    'آپکو': 'Aapko',
    'اور': 'Aur',
    'لیکن': 'Lekin',
    'کیونکہ': 'Kyunke',
    'اگر': 'Agar',
    'تو': 'To',
    'اب': 'Ab',
    'نمبر': 'Number',
    'پیغام': 'Paigham',
  };

  // مرکب حروف کی میپنگ۔

  static const Map<String, String> _pairs = {

    'بھ': 'bh',
    'پھ': 'ph',
    'تھ': 'th',
    'ٹھ': 'th',
    'جھ': 'jh',
    'چھ': 'chh',
    'کھ': 'kh',
    'گھ': 'gh',
    'دھ': 'dh',
    'ڈھ': 'dh',
    'ڑھ': 'rh',

    'چ': 'ch',
    'ش': 'sh',
    'خ': 'kh',
    'غ': 'gh',
    'ژ': 'zh',

  };

  // عام اردو حروف کی میپنگ۔

  static const Map<String, String> _letters = {

    'ا': 'a',
    'آ': 'aa',
    'ب': 'b',
    'پ': 'p',
    'ت': 't',
    'ٹ': 't',
    'ث': 's',
    'ج': 'j',
    'ح': 'h',
    'د': 'd',
    'ڈ': 'd',
    'ذ': 'z',
    'ر': 'r',
    'ڑ': 'r',
    'ز': 'z',
    'س': 's',
    'ص': 's',
    'ض': 'z',
    'ط': 't',
    'ظ': 'z',
    'ع': '',
    'ف': 'f',
    'ق': 'q',
    'ک': 'k',
    'گ': 'g',
    'ل': 'l',
    'م': 'm',
    'ن': 'n',
    'ں': 'n',
    'و': 'o',
    'ہ': 'h',
    'ھ': 'h',
    'ء': '',
    'ئ': 'i',
    'ی': 'i',
    'ے': 'e',
    'ؤ': 'o',
    'ۃ': 'h',

    'َ': 'a',
    'ِ': 'i',
    'ُ': 'u',
    'ّ': '',
    'ٰ': 'a',

    '،': ',',
    '۔': '.',
    '؟': '?',
    '؛': ';',
  };

  // مکمل پیغام تبدیل کرنے کا فنکشن۔

  static String transliterate(String input) {

    final words = input.trim().split(RegExp(r'\s+'));

    final result = <String>[];

    for (final word in words) {

      if (word.isEmpty) continue;

      // اگر لفظ پہلے سے انگریزی یا نمبر ہے تو اسے محفوظ رکھیں۔

      if (RegExp(r'^[a-zA-Z0-9.,!?;:]+$').hasMatch(word)) {
        result.add(word);
        continue;
      }

      // لغت میں موجود الفاظ کو ترجیح دیں۔

      final known = _dictionary[word];

      if (known != null) {
        result.add(known);
        continue;
      }

      // نامعلوم لفظ کو حرف بہ حرف تبدیل کریں۔

      result.add(_convertUnknownWord(word));
    }

    return result.join(' ');
  }

  // نامعلوم لفظ کی تبدیلی۔

  static String _convertUnknownWord(String word) {

    final output = StringBuffer();

    int index = 0;

    while (index < word.length) {

      // پہلے مرکب حروف چیک کریں۔

      bool foundPair = false;

      if (index + 1 < word.length) {

        final pair = word.substring(index, index + 2);

        if (_pairs.containsKey(pair)) {

          output.write(_pairs[pair]);

          index += 2;

          foundPair = true;
        }
      }

      if (foundPair) continue;

      final character = word[index];

      if (_letters.containsKey(character)) {

        output.write(_letters[character]);

      } else if (RegExp(r'[0-9a-zA-Z]').hasMatch(character)) {

        output.write(character);

      } else if (character == ' ') {

        output.write(' ');

      } else if (RegExp(r'[,،.!?؟;؛:]').hasMatch(character)) {

        output.write(character);

      } else {

        // غیر معروف حروف کو ضائع نہ کریں۔

        output.write(character);
      }

      index++;
    }

    return output.toString();
  }
}
