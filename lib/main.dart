import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:google_mlkit_translation/google_mlkit_translation.dart';
import 'package:fluttertoast/fluttertoast.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تایپ صوتی هوشمند',
      theme: ThemeData(primarySwatch: Colors.indigo),
      home: const VoiceTranslatorScreen(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class VoiceTranslatorScreen extends StatefulWidget {
  const VoiceTranslatorScreen({super.key});
  @override
  State<VoiceTranslatorScreen> createState() => _VoiceTranslatorScreenState();
}

class _VoiceTranslatorScreenState extends State<VoiceTranslatorScreen> {
  final stt.SpeechToText _speech = stt.SpeechToText();
  bool _isListening = false;
  String _text = '';
  String _translatedText = '';
  String _sourceLang = 'fa'; // fa یا en
  String _targetLang = 'en';

  late OnDeviceTranslator _translator;

  @override
  void initState() {
    super.initState();
    _translator = OnDeviceTranslator(
      sourceLanguage: TranslateLanguage.persian,
      targetLanguage: TranslateLanguage.english,
    );
    _initSpeech();
  }

  void _initSpeech() async {
    await _speech.initialize(
      onStatus: (val) => debugPrint('Status: $val'),
      onError: (val) => debugPrint('Error: $val'),
    );
  }

  void _listen() async {
    if (!_isListening) {
      bool available = await _speech.initialize();
      if (available) {
        setState(() => _isListening = true);
        _speech.listen(
          localeId: _sourceLang == 'fa' ? 'fa-IR' : 'en-US',
          partialResults: true,
          onResult: (val) {
            String newText = val.recognizedWords;

            // علائم نگارشی
            final punctuationMap = {
              'ویرگول': ',', 'کام': ',',
              'نقطه': '.', 'نق': '.',
              'سوال': '?', 'سو': '?',
              'تعجب': '!', 'تع': '!',
              'خط تیره': '-', 'تیره': '-', 'خط': '-',
              'پرانتز باز': '(', 'باز': '(',
              'پرانتز بسته': ')', 'بسته': ')',
              'دونقطه': ':',
            };

            punctuationMap.forEach((key, value) {
              newText = newText.replaceAll(' $key', value);
              newText = newText.replaceAll(key, value);
            });

            newText = newText.replaceAllMapped(RegExp(r'([.,!?])\s*'), (m) => '${m[1]} ');

            setState(() => _text = newText);
          },
        );
      }
    } else {
      setState(() => _isListening = false);
      _speech.stop();
    }
  }

  void _translate() async {
    if (_text.trim().isEmpty) return;
    try {
      final translated = await _translator.translateText(_text);
      setState(() => _translatedText = translated);
      Fluttertoast.showToast(msg: "ترجمه شد ✓", toastLength: Toast.LENGTH_SHORT);
    } catch (e) {
      Fluttertoast.showToast(msg: "خطا در ترجمه");
    }
  }

  void _switchLanguages() {
    setState(() {
      final temp = _sourceLang;
      _sourceLang = _targetLang;
      _targetLang = temp;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('تایپ صوتی + ترجمه')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(_sourceLang == 'fa' ? 'فارسی' : 'English', style: const TextStyle(fontSize: 18)),
                IconButton(icon: const Icon(Icons.swap_horiz, size: 32), onPressed: _switchLanguages),
                Text(_targetLang == 'en' ? 'English' : 'فارسی', style: const TextStyle(fontSize: 18)),
              ],
            ),
            const SizedBox(height: 20),

            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(border: Border.all(color: Colors.grey), borderRadius: BorderRadius.circular(8)),
                child: SingleChildScrollView(child: Text(_text.isEmpty ? 'اینجا صحبت کن...' : _text, style: const TextStyle(fontSize: 20))),
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(border: Border.all(color: Colors.indigo), borderRadius: BorderRadius.circular(8)),
                child: SingleChildScrollView(child: Text(_translatedText.isEmpty ? 'ترجمه اینجا ظاهر می‌شود...' : _translatedText, style: const TextStyle(fontSize: 20))),
              ),
            ),

            const SizedBox(height: 20),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                FloatingActionButton.large(
                  onPressed: _listen,
                  backgroundColor: _isListening ? Colors.red : Colors.indigo,
                  child: Icon(_isListening ? Icons.stop : Icons.mic, size: 40),
                ),
                ElevatedButton.icon(
                  onPressed: _translate,
                  icon: const Icon(Icons.translate),
                  label: const Text('ترجمه'),
                  style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16)),
                ),
              ],
            ),

            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text('دستورات: کام ، نق ، سو ، تع ، خط ، باز ، بسته', style: TextStyle(color: Colors.grey)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    _translator.close();
    super.dispose();
  }
}
