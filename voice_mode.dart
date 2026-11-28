import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

/// Sends the user's spoken text to Sofia and streams back the reply text.
typedef VoiceAsk = Stream<String> Function(String text);

enum _VoiceState { idle, listening, thinking, speaking }

class VoiceModeScreen extends StatefulWidget {
  final VoiceAsk onAsk;

  const VoiceModeScreen({super.key, required this.onAsk});

  @override
  State<VoiceModeScreen> createState() => _VoiceModeScreenState();
}

class _VoiceModeScreenState extends State<VoiceModeScreen>
    with SingleTickerProviderStateMixin {
  final stt.SpeechToText _stt = stt.SpeechToText();
  final FlutterTts _tts = FlutterTts();
  late final AnimationController _pulse;

  _VoiceState _state = _VoiceState.idle;
  String _heard = '';
  String _reply = '';
  String _hint = '';

  bool _active = true;
  bool _sttReady = false;
  bool _gotFinal = false;
  bool _restartPending = false;
  int _turn = 0;
  int _emptyCycles = 0;

  final List<String> _speechQueue = [];
  bool _speakerRunning = false;
  Completer<void>? _utterDone;

  @override
  void initState() {
    super.initState();
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
    _init();
  }

  @override
  void dispose() {
    _active = false;
    _turn++;
    _pulse.dispose();
    _stt.cancel();
    _tts.stop();
    super.dispose();
  }

  // ----------------------------------------------------------
  // SETUP
  // ----------------------------------------------------------

  Future<void> _init() async {
    _tts.setCompletionHandler(_finishUtterance);
    _tts.setCancelHandler(_finishUtterance);
    _tts.setErrorHandler((dynamic message) => _finishUtterance());

    try {
      await _tts.setSpeechRate(0.5);
      await _tts.setPitch(1.0);
      await _tts.setVolume(1.0);
    } catch (_) {}

    try {
      _sttReady = await _stt.initialize(
        onStatus: _onSttStatus,
        onError: _onSttError,
      );
    } catch (_) {
      _sttReady = false;
    }

    if (!mounted) return;

    if (!_sttReady) {
      setState(() {
        _state = _VoiceState.idle;
        _hint = 'Voice input is not available on this device.';
      });
      return;
    }

    _listen();
  }

  void _finishUtterance() {
    final c = _utterDone;
    if (c != null && !c.isCompleted) {
      c.complete();
    }
  }

  // ----------------------------------------------------------
  // LISTENING
  // ----------------------------------------------------------

  void _onSttStatus(String status) {
    if (status == 'done' || status == 'notListening') {
      _onListenEnded();
    }
  }

  void _onSttError(stt.SpeechRecognitionError error) {
    _onListenEnded();
  }

  void _onListenEnded() {
    if (!_active ||
        _state != _VoiceState.listening ||
        _gotFinal ||
        _restartPending) {
      return;
    }

    _restartPending = true;
    final myTurn = _turn;

    Future.delayed(const Duration(milliseconds: 400), () {
      _restartPending = false;
      if (!_active ||
          myTurn != _turn ||
          _state != _VoiceState.listening ||
          _gotFinal) {
        return;
      }

      _emptyCycles++;
      if (_emptyCycles >= 3) {
        if (mounted) {
          setState(() {
            _state = _VoiceState.idle;
          });
        }
        return;
      }

      _listen();
    });
  }

  Future<void> _listen() async {
    if (!_active || !_sttReady) return;

    final myTurn = ++_turn;
    _gotFinal = false;
    _speechQueue.clear();

    try {
      await _tts.stop();
    } catch (_) {}

    if (!mounted || myTurn != _turn) return;

    setState(() {
      _state = _VoiceState.listening;
      _heard = '';
      _hint = '';
    });

    try {
      await _stt.listen(
        onResult: (result) {
          if (!_active || myTurn != _turn) return;

          setState(() => _heard = result.recognizedWords);

          if (result.finalResult && !_gotFinal) {
            _gotFinal = true;
            final text = result.recognizedWords.trim();

            if (text.isEmpty) {
              _gotFinal = false;
              _onListenEnded();
            } else {
              _emptyCycles = 0;
              _ask(text, myTurn);
            }
          }
        },
        localeId: 'hi-IN',
        listenFor: const Duration(seconds: 45),
        pauseFor: const Duration(seconds: 3),
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          listenMode: stt.ListenMode.dictation,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _VoiceState.idle;
        _hint = 'Could not start listening: $e';
      });
    }
  }

  // ----------------------------------------------------------
  // ASKING SOFIA
  // ----------------------------------------------------------

  Future<void> _ask(String text, int myTurn) async {
    if (!mounted) return;

    setState(() {
      _state = _VoiceState.thinking;
      _reply = '';
    });

    final pending = StringBuffer();
    final full = StringBuffer();

    try {
      await for (final chunk in widget.onAsk(text)) {
        if (!_active || myTurn != _turn) return;

        full.write(chunk);
        pending.write(chunk);

        if (mounted) {
          setState(() => _reply = full.toString());
        }

        _flushPending(pending, myTurn, false);
      }

      if (!_active || myTurn != _turn) return;
      _flushPending(pending, myTurn, true);
    } catch (e) {
      if (!_active || myTurn != _turn) return;

      final msg = e.toString().split('\n').first;
      if (mounted) {
        setState(() => _reply = 'Error: $msg');
      }
      _enqueueSpeech('माफ़ कीजिए, अभी जवाब नहीं मिल पाया।', myTurn);
    }

    while (_active &&
        myTurn == _turn &&
        (_speakerRunning || _speechQueue.isNotEmpty)) {
      if (!_speakerRunning && _speechQueue.isNotEmpty) {
        _runSpeaker(myTurn);
      }
      await Future.delayed(const Duration(milliseconds: 150));
    }

    if (_active && myTurn == _turn) {
      _listen();
    }
  }

  // ----------------------------------------------------------
  // SPEAKING
  // ----------------------------------------------------------

  int _lastBoundary(String t, bool atEnd) {
    for (int i = t.length - 1; i >= 0; i--) {
      final c = t[i];
      if (c == '\n' || c == '।' || c == '?' || c == '!') {
        return i + 1;
      }
      if (c == '.') {
        final isLast = i + 1 == t.length;
        if (isLast && atEnd) return i + 1;
        if (!isLast && (t[i + 1] == ' ' || t[i + 1] == '\n')) return i + 1;
      }
    }
    return -1;
  }

  void _flushPending(StringBuffer pending, int myTurn, bool flush) {
    final text = pending.toString();
    final cut = flush ? text.length : _lastBoundary(text, false);
    if (cut <= 0) return;

    final ready = text.substring(0, cut);
    final rest = text.substring(cut);

    pending.clear();
    pending.write(rest);

    _enqueueSpeech(ready, myTurn);
  }

  String _speakable(String s) {
    var t = s;
    t = t.replaceAllMapped(
      RegExp(r'\[([^\]]*)\]\([^)]*\)'),
      (m) => m.group(1) ?? '',
    );
    t = t.replaceAll(RegExp(r'[*#`>~|]'), '');
    t = t.replaceAll(
      RegExp(r'[\u{1F300}-\u{1FAFF}\u{2600}-\u{27BF}]', unicode: true),
      '',
    );
    t = t.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t;
  }

  bool _hasDevanagari(String s) {
    return RegExp(r'[\u0900-\u097F]').hasMatch(s);
  }

  void _enqueueSpeech(String text, int myTurn) {
    final clean = _speakable(text);
    if (clean.isEmpty) return;

    _speechQueue.add(clean);
    _runSpeaker(myTurn);
  }

  Future<void> _runSpeaker(int myTurn) async {
    if (_speakerRunning) return;
    _speakerRunning = true;

    try {
      while (_speechQueue.isNotEmpty && _active && myTurn == _turn) {
        final sentence = _speechQueue.removeAt(0);

        if (mounted) {
          setState(() => _state = _VoiceState.speaking);
        }

        await _tts.setLanguage(_hasDevanagari(sentence) ? 'hi-IN' : 'en-IN');

        if (!_active || myTurn != _turn) break;

        _utterDone = Completer<void>();
        await _tts.speak(sentence);
        await _utterDone!.future.timeout(
          const Duration(seconds: 90),
          onTimeout: () {},
        );
      }
    } catch (_) {
      // ignore speech errors, the conversation loop continues
    } finally {
      _speakerRunning = false;
    }
  }

  // ----------------------------------------------------------
  // USER TAPS
  // ----------------------------------------------------------

  void _onOrbTap() {
    switch (_state) {
      case _VoiceState.listening:
        _stt.stop();
        break;
      case _VoiceState.thinking:
      case _VoiceState.speaking:
        _listen();
        break;
      case _VoiceState.idle:
        _emptyCycles = 0;
        _listen();
        break;
    }
  }

  String _statusLabel() {
    switch (_state) {
      case _VoiceState.listening:
        return 'Listening…';
      case _VoiceState.thinking:
        return 'Thinking…';
      case _VoiceState.speaking:
        return 'Tap to interrupt';
      case _VoiceState.idle:
        return 'Tap to talk';
    }
  }

  // ----------------------------------------------------------
  // UI
  // ----------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final active =
        _state == _VoiceState.listening || _state == _VoiceState.speaking;

    final Color orbColor;
    switch (_state) {
      case _VoiceState.listening:
        orbColor = const Color(0xFFE8D0B5);
        break;
      case _VoiceState.thinking:
        orbColor = const Color(0xFF8A8A90);
        break;
      case _VoiceState.speaking:
        orbColor = const Color(0xFFFFFFFF);
        break;
      case _VoiceState.idle:
        orbColor = const Color(0xFF3A3A3F);
        break;
    }

    return Scaffold(
      backgroundColor: const Color(0xFF0D0D0F),
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: Alignment.topRight,
              child: IconButton(
                tooltip: 'Close',
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
              ),
            ),
            const Spacer(),
            GestureDetector(
              onTap: _onOrbTap,
              child: AnimatedBuilder(
                animation: _pulse,
                builder: (context, child) {
                  final scale = active ? 1.0 + 0.12 * _pulse.value : 1.0;
                  return Transform.scale(scale: scale, child: child);
                },
                child: Container(
                  width: 170,
                  height: 170,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: orbColor,
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x44E8D0B5),
                        blurRadius: 40,
                        spreadRadius: 8,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Text(
              _statusLabel(),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.w500,
              ),
            ),
            if (_hint.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 10, 24, 0),
                child: Text(
                  _hint,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFB0B0B6), fontSize: 14),
                ),
              ),
            const SizedBox(height: 18),
            Expanded(
              flex: 2,
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    if (_heard.isNotEmpty)
                      Text(
                        _heard,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Color(0xFFB0B0B6),
                          fontSize: 16,
                          fontStyle: FontStyle.italic,
                        ),
                      ),
                    const SizedBox(height: 14),
                    if (_reply.isNotEmpty)
                      Text(
                        _reply,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          height: 1.4,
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
