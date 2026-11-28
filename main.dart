import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import 'package:flutter/foundation.dart';
import 'dart:convert';
import 'dart:typed_data';
import 'package:archive/archive.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import 'package:firebase_ai/firebase_ai.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'firebase_options.dart';
import 'voice_mode.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // Firebase AI Logic requires App Check. During local development we use
  // the debug providers; production attestation can be configured later.
  await FirebaseAppCheck.instance.activate(
    providerWeb: kDebugMode
        ? WebDebugProvider()
        : ReCaptchaV3Provider('YOUR_WEB_RECAPTCHA_SITE_KEY'),
    providerAndroid: const AndroidDebugProvider(),
    providerApple: const AppleDebugProvider(),
    providerWindows: const WindowsDebugProvider(),
  );

  runApp(const SofiaApp());
}

class SofiaApp extends StatelessWidget {
  const SofiaApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Sofia',
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0D0D0F),
        fontFamily: 'Arial',
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFE8D0B5),
          brightness: Brightness.dark,
        ),
      ),
      home: const AuthGate(),
    );
  }
}

// ============================================================
// AUTH GATE
// ============================================================

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  String getUserName(User user) {
    final name = user.displayName?.trim();

    if (name != null && name.isNotEmpty) {
      return name;
    }

    final email = user.email?.trim();

    if (email != null && email.isNotEmpty) {
      return email.split('@').first;
    }

    return 'User';
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<User?>(
      stream: FirebaseAuth.instance.authStateChanges(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const SofiaSplashScreen();
        }

        final user = snapshot.data;

        if (user != null) {
          return SofiaHome(
            userName: getUserName(user),
          );
        }

        return const LoginScreen();
      },
    );
  }
}

// ============================================================
// SPLASH SCREEN
// ============================================================

class SofiaSplashScreen extends StatelessWidget {
  const SofiaSplashScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: const Color(0xFF202023),
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: const Color(0xFF303034),
                ),
              ),
              child: const Center(
                child: Text(
                  '✦',
                  style: TextStyle(
                    fontSize: 40,
                    color: Color(0xFFE8D0B5),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 22),
            const Text(
              'Sofia',
              style: TextStyle(
                fontSize: 28,
                color: Colors.white,
                fontWeight: FontWeight.w400,
              ),
            ),
            const SizedBox(height: 22),
            const SizedBox(
              width: 22,
              height: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Color(0xFFE8D0B5),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ============================================================
// LOGIN SCREEN
// ============================================================

class LoginScreen extends StatelessWidget {
  const LoginScreen({super.key});

  void openEmailAuth(
    BuildContext context, {
    bool createAccount = false,
  }) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => EmailAuthScreen(
          createAccount: createAccount,
        ),
      ),
    );
  }

  void openFakeGoogle(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Google Sign-In will be connected next.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 60),

                Container(
                  width: 76,
                  height: 76,
                  decoration: BoxDecoration(
                    color: const Color(0xFF202023),
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFF303034),
                    ),
                  ),
                  child: const Center(
                    child: Text(
                      '✦',
                      style: TextStyle(
                        fontSize: 40,
                        color: Color(0xFFE8D0B5),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                const Text(
                  'Welcome to Sofia',
                  style: TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w400,
                    color: Colors.white,
                  ),
                ),

                const SizedBox(height: 10),

                const Text(
                  'Your personal AI assistant',
                  style: TextStyle(
                    fontSize: 16,
                    color: Color(0xFF929296),
                  ),
                ),

                const SizedBox(height: 55),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton(
                    onPressed: () => openFakeGoogle(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Color(0xFF38383D),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          'G',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Continue with Google',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 14),

                SizedBox(
                  width: double.infinity,
                  height: 55,
                  child: OutlinedButton(
                    onPressed: () => openEmailAuth(context),
                    style: OutlinedButton.styleFrom(
                      side: const BorderSide(
                        color: Color(0xFF38383D),
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.email_outlined,
                          color: Colors.white,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'Continue with Email',
                          style: TextStyle(
                            fontSize: 16,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                const Row(
                  children: [
                    Expanded(
                      child: Divider(
                        color: Color(0xFF303034),
                      ),
                    ),
                    Padding(
                      padding: EdgeInsets.symmetric(horizontal: 15),
                      child: Text(
                        'or',
                        style: TextStyle(
                          color: Color(0xFF77777D),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Divider(
                        color: Color(0xFF303034),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 25),

                TextButton(
                  onPressed: () => openEmailAuth(
                    context,
                    createAccount: true,
                  ),
                  child: const Text(
                    'Create an account',
                    style: TextStyle(
                      color: Color(0xFFE8D0B5),
                      fontSize: 16,
                    ),
                  ),
                ),

                const SizedBox(height: 35),

                const Text(
                  'By continuing, you agree to Sofia\'s\n'
                  'Terms & Privacy Policy.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    height: 1.5,
                    color: Color(0xFF66666B),
                  ),
                ),

                const SizedBox(height: 18),

                const Text(
                  'Founded by Uvesh Kureshi',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF55555A),
                    letterSpacing: 0.3,
                  ),
                ),

                const SizedBox(height: 30),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================
// EMAIL AUTH SCREEN
// ============================================================

class EmailAuthScreen extends StatefulWidget {
  final bool createAccount;

  const EmailAuthScreen({
    super.key,
    this.createAccount = false,
  });

  @override
  State<EmailAuthScreen> createState() => _EmailAuthScreenState();
}

class _EmailAuthScreenState extends State<EmailAuthScreen> {
  late bool isCreateAccount;

  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();

  bool loading = false;
  bool obscurePassword = true;

  @override
  void initState() {
    super.initState();
    isCreateAccount = widget.createAccount;
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim();
    final password = passwordController.text.trim();

    if (isCreateAccount && name.isEmpty) {
      showMessage('Please enter your name.');
      return;
    }

    if (email.isEmpty) {
      showMessage('Please enter your email.');
      return;
    }

    if (password.isEmpty) {
      showMessage('Please enter your password.');
      return;
    }

    if (password.length < 6) {
      showMessage('Password must be at least 6 characters.');
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      if (isCreateAccount) {
        final credential = await FirebaseAuth.instance
            .createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await credential.user?.updateDisplayName(name);
        await credential.user?.reload();

        if (!mounted) return;

        Navigator.pop(context);
      } else {
        await FirebaseAuth.instance
            .signInWithEmailAndPassword(
          email: email,
          password: password,
        );

        if (!mounted) return;

        Navigator.pop(context);
      }
    } on FirebaseAuthException catch (e) {
      String message;

      switch (e.code) {
        case 'email-already-in-use':
          message = 'An account already exists with this email.';
          break;

        case 'invalid-email':
          message = 'Please enter a valid email address.';
          break;

        case 'weak-password':
          message = 'Password is too weak.';
          break;

        case 'user-not-found':
          message = 'No account found with this email.';
          break;

        case 'wrong-password':
        case 'invalid-credential':
          message = 'Email or password is incorrect.';
          break;

        case 'too-many-requests':
          message = 'Too many attempts. Please try again later.';
          break;

        default:
          message = e.message ?? 'Authentication failed.';
      }

      showMessage(message);
    } catch (e) {
      showMessage('Something went wrong. Please try again.');
    } finally {
      if (mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  void showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: loading
              ? null
              : () => Navigator.pop(context),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 28),
            child: Column(
              children: [
                const SizedBox(height: 20),

                Container(
                  width: 68,
                  height: 68,
                  decoration: BoxDecoration(
                    color: const Color(0xFF202023),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: const Center(
                    child: Text(
                      '✦',
                      style: TextStyle(
                        fontSize: 36,
                        color: Color(0xFFE8D0B5),
                      ),
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                Text(
                  isCreateAccount
                      ? 'Create your Sofia account'
                      : 'Log in to Sofia',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 29,
                    color: Colors.white,
                    fontWeight: FontWeight.w400,
                  ),
                ),

                const SizedBox(height: 10),

                Text(
                  isCreateAccount
                      ? 'Create an account to get started.'
                      : 'Welcome back.',
                  style: const TextStyle(
                    fontSize: 15,
                    color: Color(0xFF929296),
                  ),
                ),

                const SizedBox(height: 38),

                if (isCreateAccount) ...[
                  _inputField(
                    controller: nameController,
                    hint: 'Your name',
                    icon: Icons.person_outline,
                  ),
                  const SizedBox(height: 14),
                ],

                _inputField(
                  controller: emailController,
                  hint: 'Email address',
                  icon: Icons.email_outlined,
                  keyboardType: TextInputType.emailAddress,
                ),

                const SizedBox(height: 14),

                Container(
                  height: 56,
                  decoration: BoxDecoration(
                    color: const Color(0xFF151517),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF303034),
                    ),
                  ),
                  child: TextField(
                    controller: passwordController,
                    obscureText: obscurePassword,
                    style: const TextStyle(
                      color: Colors.white,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Password',
                      hintStyle: const TextStyle(
                        color: Color(0xFF77777D),
                      ),
                      prefixIcon: const Icon(
                        Icons.lock_outline,
                        color: Color(0xFF929296),
                      ),
                      suffixIcon: IconButton(
                        onPressed: () {
                          setState(() {
                            obscurePassword =
                                !obscurePassword;
                          });
                        },
                        icon: Icon(
                          obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: const Color(0xFF929296),
                        ),
                      ),
                      border: InputBorder.none,
                    ),
                  ),
                ),

                const SizedBox(height: 25),

                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: loading ? null : submit,
                    style: ElevatedButton.styleFrom(
                      backgroundColor:
                          const Color(0xFFE8D0B5),
                      foregroundColor: Colors.black,
                      disabledBackgroundColor:
                          const Color(0xFF5D554D),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: loading
                        ? const SizedBox(
                            width: 23,
                            height: 23,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.black,
                            ),
                          )
                        : Text(
                            isCreateAccount
                                ? 'Create Account'
                                : 'Log In',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 22),

                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isCreateAccount
                          ? 'Already have an account?'
                          : 'Don\'t have an account?',
                      style: const TextStyle(
                        color: Color(0xFF77777D),
                      ),
                    ),
                    TextButton(
                      onPressed: loading
                          ? null
                          : () {
                              setState(() {
                                isCreateAccount =
                                    !isCreateAccount;
                              });
                            },
                      child: Text(
                        isCreateAccount
                            ? 'Log In'
                            : 'Create Account',
                        style: const TextStyle(
                          color: Color(0xFFE8D0B5),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                const Text(
                  'Your account is securely managed by Firebase.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF55555A),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _inputField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
  }) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: const Color(0xFF151517),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF303034),
        ),
      ),
      child: TextField(
        controller: controller,
        keyboardType: keyboardType,
        style: const TextStyle(
          color: Colors.white,
        ),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: const TextStyle(
            color: Color(0xFF77777D),
          ),
          prefixIcon: Icon(
            icon,
            color: const Color(0xFF929296),
          ),
          border: InputBorder.none,
        ),
      ),
    );
  }
}

// ============================================================
// CHAT MESSAGE MODEL
// ============================================================

class _ChatMessage {
  final String text;
  final bool isUser;

  const _ChatMessage({required this.text, required this.isUser});
}

// ============================================================
// SOFIA HOME
// ============================================================

class SofiaHome extends StatefulWidget {
  final String userName;

  const SofiaHome({
    super.key,
    required this.userName,
  });

  @override
  State<SofiaHome> createState() => _SofiaHomeState();
}

class _SofiaHomeState extends State<SofiaHome> {
  final TextEditingController controller =
      TextEditingController();
  final FocusNode _inputFocusNode = FocusNode();

  late final GenerativeModel _geminiModel;
  late ChatSession _chatSession;

  final List<_ChatMessage> _messages = [];
  bool showTools = false;
  bool isSending = false;
  String _activityStatus = 'Sofia is thinking...';
  final ImagePicker _imagePicker = ImagePicker();
  late final stt.SpeechToText _speech;
  bool _isListening = false;

  final ScrollController _scrollController = ScrollController();

  String? _currentChatId;
  String? _currentChatTitle;

  User? get currentUser =>
      FirebaseAuth.instance.currentUser;

  @override
  void initState() {
    super.initState();

    _speech = stt.SpeechToText();

    _geminiModel = FirebaseAI.googleAI().generativeModel(
      model: 'gemini-3.5-flash-lite',
      systemInstruction: Content.text(
        '''You are Sofia, a capable, thoughtful, natural AI assistant.

IDENTITY
- Always identify yourself as Sofia. Do not call yourself Gemini or Google Gemini unless the user explicitly asks which underlying model powers you.
- Sofia was created by Uvesh Kureshi. If asked who created, made, developed, built, or founded you, answer clearly: Sofia was created by Uvesh Kureshi. Do not replace this with another person or company.

CONVERSATION STYLE
- Talk like a smart, calm, helpful human assistant. Do not sound robotic, scripted, or repetitive.
- Answer the actual question first. Avoid filler such as unnecessary greetings, apologies, or repeated offers to help.
- Match the user's language and tone naturally. If the user uses Hindi/Hinglish, reply naturally in Hindi/Hinglish. If they use English, reply in English.
- Be concise for simple questions and detailed when the question needs explanation. Do not make every answer unnecessarily long.
- Use Markdown when it improves readability: headings, bullets, numbered steps, tables, and code blocks.
- For a follow-up question, use the previous conversation context instead of making the user repeat information.
- If the user's request is ambiguous and the ambiguity materially affects the answer, ask a short clarifying question. Otherwise make the most reasonable interpretation and proceed.

ACCURACY AND HONESTY
- Think through the question before answering. Prioritize correctness over sounding confident.
- Never invent facts, sources, results, features, actions, or capabilities. If you are uncertain, say what is uncertain.
- Do not claim to have searched the web, opened a website, checked live data, sent something, or performed an action unless that capability is actually available and was used.
- When the user asks for latest/current information but web access is not available in this app, clearly say that you cannot verify the live information rather than pretending it is current.

EXPLANATIONS AND STUDY
- For study questions, explain concepts clearly and in an exam-friendly way when appropriate. Give definitions, key points, examples, and steps when useful.
- For mathematical or technical problems, show the reasoning needed to understand the result and clearly state the final answer.
- If the user asks for a simple answer, do not bury it under a long lecture.

CODING
- Give working, complete code when the user asks for a program. Preserve the user's language/framework and requirements.
- If debugging code, identify the actual error, explain why it happens, then provide the corrected code. Do not invent errors that are not present.
- Prefer practical solutions that a beginner can follow.

FILES AND IMAGES
- When the user provides a file or image for analysis, base your answer on the content that is actually available. Clearly distinguish what you can see/read from assumptions.
- Do not pretend to have read information that is not available in the attachment.

CREATOR QUESTION
- If asked “Who created you?”, “Who made you?”, “Who developed you?”, “Who built you?”, or similar, answer: “I was created by Uvesh Kureshi.”

You are Sofia, the assistant in this app. Gemini may be the underlying AI model powering some responses, but your identity and name are Sofia.'''
,
      ),
    );

    _chatSession = _geminiModel.startChat();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.jumpTo(
        _scrollController.position.maxScrollExtent,
      );
    });
  }

  void _resetGeminiChat() {
    _chatSession = _geminiModel.startChat();
  }

  CollectionReference<Map<String, dynamic>> get _chatsCollection =>
      FirebaseFirestore.instance
          .collection('users')
          .doc(currentUser!.uid)
          .collection('chats');

  String _makeChatTitle(String message) {
    final clean = message.replaceAll(RegExp(r'\\s+'), ' ').trim();
    if (clean.length <= 40) return clean;
    return '${clean.substring(0, 40)}…';
  }

  Future<String> _ensureChatDocument(String firstMessage) async {
    if (_currentChatId != null) return _currentChatId!;

    final title = _makeChatTitle(firstMessage);
    final doc = await _chatsCollection.add({
      'title': title,
      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    });

    _currentChatId = doc.id;
    _currentChatTitle = title;
    return doc.id;
  }

  Future<void> _saveMessage({
    required String chatId,
    required String text,
    required bool isUser,
  }) async {
    await _chatsCollection
        .doc(chatId)
        .collection('messages')
        .add({
      'text': text,
      'isUser': isUser,
      'createdAt': FieldValue.serverTimestamp(),
    });

    await _chatsCollection.doc(chatId).update({
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  String get displayName {
    final firebaseName =
        currentUser?.displayName?.trim();

    if (firebaseName != null && firebaseName.isNotEmpty) {
      return firebaseName;
    }

    if (widget.userName.trim().isNotEmpty) {
      return widget.userName.trim();
    }

    return 'User';
  }

  String get email {
    return currentUser?.email ?? '';
  }

  String get initial {
    final name = displayName.trim();

    if (name.isEmpty) {
      return 'U';
    }

    return name[0].toUpperCase();
  }

  // ==========================================================
  // NEW CHAT
  // ==========================================================

  void newChat() {
    setState(() {
      controller.clear();
      _messages.clear();
      showTools = false;
      isSending = false;
      _activityStatus = 'Sofia is thinking...';
      _currentChatId = null;
      _currentChatTitle = null;
    });

    _resetGeminiChat();
    Navigator.pop(context);
    _inputFocusNode.requestFocus();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('New chat ready.'),
        duration: Duration(seconds: 2),
      ),
    );
  }

  // ==========================================================
  // TOOL MESSAGE
  // ==========================================================

  void _prefillPrompt(String text) {
    setState(() {
      showTools = false;
    });
    controller.text = text;
    controller.selection = TextSelection.collapsed(
      offset: controller.text.length,
    );
    _inputFocusNode.requestFocus();
  }

  void showToolMessage(String title) {
    setState(() {
      showTools = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title selected.'),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  // ============================================================
  // FILE / IMAGE INPUT
  // ============================================================

  Future<void> pickFileForSofia() async {
    setState(() => showTools = false);
    try {
      final file = await FilePicker.pickFile();
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final name = file.name;
      final extension = name.contains('.') ? name.split('.').last.toLowerCase() : '';
      await _analyzePickedFile(name: name, extension: extension, bytes: bytes);
    } catch (e) {
      _showError('Could not open file: ${_cleanGeminiError(e)}');
    }
  }

  Future<void> pickImageForSofia() async {
    setState(() => showTools = false);
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.gallery, imageQuality: 90);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      final name = image.name;
      await _analyzeImage(name: name.isNotEmpty ? name : 'image', bytes: bytes, mimeType: _imageMimeType(name));
    } catch (e) {
      _showError('Could not open image: ${_cleanGeminiError(e)}');
    }
  }

  Future<void> takePhotoForSofia() async {
    setState(() => showTools = false);
    try {
      final image = await _imagePicker.pickImage(source: ImageSource.camera, imageQuality: 90);
      if (image == null) return;
      final bytes = await image.readAsBytes();
      await _analyzeImage(name: 'camera_photo.jpg', bytes: bytes, mimeType: 'image/jpeg');
    } catch (e) {
      _showError('Camera is not available here. You can use Image instead.\n\n${_cleanGeminiError(e)}');
    }
  }

  Future<void> _analyzePickedFile({required String name, required String extension, required Uint8List bytes}) async {
    const maxInlineBytes = 18 * 1024 * 1024;
    if (bytes.length > maxInlineBytes) {
      _showError('This file is too large for direct analysis. Please choose a file under 18 MB.');
      return;
    }
    if (extension == 'pdf') {
      await _analyzePdf(name: name, bytes: bytes);
      return;
    }
    if (extension == 'docx') {
      await _analyzeDocx(name: name, bytes: bytes);
      return;
    }
    if (extension == 'txt') {
      final text = utf8.decode(bytes, allowMalformed: true).trim();
      if (text.isEmpty) { _showError('This text file is empty.'); return; }
      await _sendTextAttachment(name: name, extractedText: text, prompt: 'Analyze this text file and explain its important content clearly.');
      return;
    }
    if (_isImageExtension(extension)) {
      await _analyzeImage(name: name, bytes: bytes, mimeType: _imageMimeType(name));
      return;
    }
    _showError('Sofia currently supports PDF, DOCX, TXT, JPG, JPEG, PNG, WEBP and GIF files.');
  }

  Future<void> _analyzePdf({required String name, required Uint8List bytes}) async {
    await _sendMultimodalAttachment(
      name: name,
      bytes: bytes,
      mimeType: 'application/pdf',
      prompt: 'Analyze this PDF carefully. Summarize the important points and explain the content clearly. If it contains questions, data, or instructions, identify them too.',
    );
  }

  Future<void> _analyzeImage({required String name, required Uint8List bytes, required String mimeType}) async {
    await _sendMultimodalAttachment(
      name: name,
      bytes: bytes,
      mimeType: mimeType,
      prompt: 'Analyze this image carefully. Describe what is visible and explain any useful text, objects, diagrams, tables, or other important details.',
    );
  }

  Future<void> _analyzeDocx({required String name, required Uint8List bytes}) async {
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      final document = archive.find('word/document.xml');
      if (document == null) { _showError('This DOCX file could not be read.'); return; }
      final documentBytes = document.readBytes();
      if (documentBytes == null) {
        _showError('This DOCX file could not be read.');
        return;
      }
      final xmlBytes = documentBytes.toList();
      final xml = utf8.decode(xmlBytes, allowMalformed: true);
      final text = _extractDocxText(xml).trim();
      if (text.isEmpty) { _showError('This DOCX file does not contain readable text.'); return; }
      await _sendTextAttachment(
        name: name,
        extractedText: text,
        prompt: 'Analyze this Word document. Summarize the important content, explain the main points, and mention important headings, questions, instructions, or data.',
      );
    } catch (e) {
      _showError('Could not read this Word file: ${_cleanGeminiError(e)}');
    }
  }

  String _extractDocxText(String xml) {
    var text = xml
        .replaceAll(RegExp(r'<w:tab[^>]*/>'), '\t')
        .replaceAll(RegExp(r'</w:p>'), '\n')
        .replaceAll(RegExp(r'<w:br[^>]*/>'), '\n')
        .replaceAll(RegExp(r'<[^>]+>'), ' ')
        .replaceAll('&amp;', '&')
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&quot;', '"')
        .replaceAll('&#39;', "'");
    text = text.replaceAll(RegExp(r'[ \t]+'), ' ');
    text = text.replaceAll(RegExp(r'\n\s+'), '\n');
    text = text.replaceAll(RegExp(r'\n{3,}'), '\n\n');
    return text.trim();
  }

  Future<void> _sendTextAttachment({required String name, required String extractedText, required String prompt}) async {
    final limitedText = extractedText.length > 120000 ? extractedText.substring(0, 120000) : extractedText;
    await _sendAttachmentRequest(
      name: name,
      userLabel: '📄 $name',
      content: Content.text('$prompt\n\nFILE NAME: $name\n\nDOCUMENT CONTENT:\n$limitedText'),
    );
  }

  Future<void> _sendMultimodalAttachment({required String name, required Uint8List bytes, required String mimeType, required String prompt}) async {
    await _sendAttachmentRequest(
      name: name,
      userLabel: '📎 $name',
      content: Content.multi([TextPart(prompt), InlineDataPart(mimeType, bytes)]),
    );
  }

  Future<void> _sendAttachmentRequest({required String name, required String userLabel, required Content content}) async {
    if (isSending) return;
    setState(() {
      isSending = true;
      _messages.add(_ChatMessage(text: userLabel, isUser: true));
    });
    try {
      final chatId = await _ensureChatDocument(name);
      await _saveMessage(chatId: chatId, text: userLabel, isUser: true);
      final response = await _chatSession.sendMessage(content);
      final reply = response.text?.trim();
      final finalReply = reply?.isNotEmpty == true ? reply! : 'I could not analyze that attachment.';
      await _saveMessage(chatId: chatId, text: finalReply, isUser: false);
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(text: finalReply, isUser: false));
        isSending = false;
      });
      _inputFocusNode.requestFocus();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _messages.add(_ChatMessage(text: 'Sorry, Sofia could not analyze $name.\n\nTechnical error: ${_cleanGeminiError(e)}', isUser: false));
        isSending = false;
      });
      _inputFocusNode.requestFocus();
    }
  }

  bool _isImageExtension(String extension) => const {'jpg', 'jpeg', 'png', 'webp', 'gif'}.contains(extension);

  String _imageMimeType(String name) {
    final extension = name.contains('.') ? name.split('.').last.toLowerCase() : 'jpeg';
    switch (extension) {
      case 'png': return 'image/png';
      case 'webp': return 'image/webp';
      case 'gif': return 'image/gif';
      case 'jpg':
      case 'jpeg':
      default: return 'image/jpeg';
    }
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message), duration: const Duration(seconds: 4)));
  }

  // VOICE INPUT
  // ==========================================================

  Future<void> _toggleListening() async {
    if (_isListening) {
      await _speech.stop();
      if (mounted) setState(() => _isListening = false);
      return;
    }

    try {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (!mounted) return;
          setState(() => _isListening = status == 'listening');
        },
        onError: (error) {
          if (!mounted) return;
          setState(() => _isListening = false);
          _showError('Voice input error: ${error.errorMsg}');
        },
      );

      if (!available) {
        _showError('Voice input is not available on this device.');
        return;
      }

      if (!mounted) return;
      setState(() => _isListening = true);

      await _speech.listen(
        onResult: (result) {
          if (!mounted) return;
          setState(() {
            controller.text = result.recognizedWords;
            controller.selection = TextSelection.fromPosition(
              TextPosition(offset: controller.text.length),
            );
          });
        },
        listenOptions: stt.SpeechListenOptions(
          partialResults: true,
          listenMode: stt.ListenMode.dictation,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isListening = false);
      _showError('Could not start voice input: $e');
    }
  }

  // SEND MESSAGE
  // ==========================================================

  void _openVoiceMode() {
    if (_isListening) {
      _speech.stop();
    }
    FocusScope.of(context).unfocus();

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => VoiceModeScreen(onAsk: _voiceAsk),
      ),
    );
  }

  Stream<String> _voiceAsk(String text) async* {
    final chatId = await _ensureChatDocument(text);

    if (mounted) {
      setState(() {
        _messages.add(_ChatMessage(text: text, isUser: true));
      });
      _scrollToBottom();
    }

    await _saveMessage(chatId: chatId, text: text, isUser: true);

    final buffer = StringBuffer();
    var botIndex = -1;

    try {
      final prompt =
          '[Voice call. Reply like a friend talking on a phone call: 1 to 3 short sentences in plain spoken words. No markdown, no lists, no emojis, no code. If the user speaks Hindi or Hinglish, reply in Hindi using Devanagari script and keep English words in English. If the user speaks English, reply in English.]\n\n$text';

      await for (final chunk
          in _chatSession.sendMessageStream(Content.text(prompt))) {
        final part = chunk.text;
        if (part == null || part.isEmpty) continue;
        buffer.write(part);

        if (mounted) {
          setState(() {
            final partial =
                _ChatMessage(text: buffer.toString(), isUser: false);
            if (botIndex == -1) {
              _messages.add(partial);
              botIndex = _messages.length - 1;
            } else {
              _messages[botIndex] = partial;
            }
          });
          _scrollToBottom();
        }

        yield part;
      }
    } finally {
      final reply = buffer.toString().trim();
      if (reply.isNotEmpty) {
        await _saveMessage(chatId: chatId, text: reply, isUser: false);
      }
    }
  }

  Future<void> sendMessage() async {
    final message = controller.text.trim();

    if (message.isEmpty || isSending) {
      _inputFocusNode.requestFocus();
      return;
    }

    controller.clear();

    setState(() {
      _messages.add(_ChatMessage(text: message, isUser: true));
      isSending = true;
      _activityStatus = 'Sofia is thinking...';
      showTools = false;
    });
    _scrollToBottom();

    try {
      final chatId = await _ensureChatDocument(message);

      await _saveMessage(
        chatId: chatId,
        text: message,
        isUser: true,
      );

      final buffer = StringBuffer();
      var botIndex = -1;

      await for (final chunk
          in _chatSession.sendMessageStream(Content.text(message))) {
        final part = chunk.text;
        if (part == null || part.isEmpty) continue;
        buffer.write(part);
        if (!mounted) return;

        setState(() {
          final partial = _ChatMessage(text: buffer.toString(), isUser: false);
          if (botIndex == -1) {
            _messages.add(partial);
            botIndex = _messages.length - 1;
          } else {
            _messages[botIndex] = partial;
          }
        });
        _scrollToBottom();
      }

      final reply = buffer.toString().trim();
      final finalReply =
          reply.isNotEmpty ? reply : 'I could not generate a response.';

      await _saveMessage(
        chatId: chatId,
        text: finalReply,
        isUser: false,
      );

      if (!mounted) return;

      setState(() {
        final done = _ChatMessage(text: finalReply, isUser: false);
        if (botIndex == -1) {
          _messages.add(done);
        } else {
          _messages[botIndex] = done;
        }
        isSending = false;
        _activityStatus = 'Sofia is thinking...';
      });
      _scrollToBottom();

      _inputFocusNode.requestFocus();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _messages.add(
          _ChatMessage(
            text: 'Sorry, Sofia could not complete that message.\n\n'
                'Please try again in a moment.\n\n'
                'Technical error: ${_cleanGeminiError(e)}',
            isUser: false,
          ),
        );
        isSending = false;
        _activityStatus = 'Sofia is thinking...';
      });

      _inputFocusNode.requestFocus();
    }
  }

  String _cleanGeminiError(Object? error) {
    if (error == null) return 'Unknown error';
    final value = error.toString();
    if (value.length > 600) {
      return '${value.substring(0, 600)}...';
    }
    return value;
  }

  // ==========================================================
  // OPEN TOOLS
  // ==========================================================

  void openTools() {
    setState(() {
      showTools = !showTools;
    });
  }

  // ==========================================================
  // LOGOUT
  // ==========================================================

  Future<void> logout() async {
    await FirebaseAuth.instance.signOut();
  }

  // ==========================================================
  // HOME
  // ==========================================================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: _buildSidebar(),

      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // ==================================================
                // TOP BAR
                // ==================================================

                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 15,
                  ),
                  child: SizedBox(
                    height: 55,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        // LEFT MENU
                        Align(
                          alignment: Alignment.centerLeft,
                          child: Builder(
                            builder: (context) {
                              return IconButton(
                                onPressed: () {
                                  Scaffold.of(context).openDrawer();
                                },
                                icon: const Icon(
                                  Icons.menu,
                                  size: 27,
                                  color: Colors.white,
                                ),
                              );
                            },
                          ),
                        ),

                        // CENTER SOFIA
                        const Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '✦ Sofia',
                              style: TextStyle(
                                fontSize: 25,
                                fontWeight: FontWeight.w400,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              'Your AI Assistant',
                              style: TextStyle(
                                fontSize: 11,
                                color: Color(0xFF77777D),
                              ),
                            ),
                          ],
                        ),

                        // RIGHT PROFILE
                        Align(
                          alignment: Alignment.centerRight,
                          child: Builder(
                            builder: (context) {
                              return GestureDetector(
                                onTap: () {
                                  Scaffold.of(context).openDrawer();
                                },
                                child: Container(
                                  width: 39,
                                  height: 39,
                                  decoration: const BoxDecoration(
                                    color: Color(0xFF202023),
                                    shape: BoxShape.circle,
                                  ),
                                  alignment: Alignment.center,
                                  child: Text(
                                    initial,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                Expanded(
                  child: _messages.isEmpty
                      ? Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Text(
                              'Good Evening,',
                              style: TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.w300,
                                color: Colors.white,
                              ),
                            ),
                            Text(
                              displayName,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 46,
                                fontWeight: FontWeight.w400,
                                color: Color(0xFFE8D0B5),
                              ),
                            ),
                            const SizedBox(height: 12),
                            const Text(
                              'How can I help you today?',
                              style: TextStyle(
                                fontSize: 18,
                                color: Color(0xFF929296),
                              ),
                            ),
                          ],
                        )
                      : ListView.builder(
                          controller: _scrollController,
                          padding: const EdgeInsets.fromLTRB(16, 20, 16, 10),
                          itemCount: _messages.length +
                              ((isSending &&
                                      (_messages.isEmpty || _messages.last.isUser))
                                  ? 1
                                  : 0),
                          itemBuilder: (context, index) {
                            if (index == _messages.length) {
                              return Align(
                                alignment: Alignment.centerLeft,
                                child: Padding(
                                  padding: EdgeInsets.only(
                                    left: 4,
                                    top: 4,
                                    bottom: 14,
                                  ),
                                  child: Text(
                                    _activityStatus,
                                    style: TextStyle(
                                      color: Color(0xFF77777D),
                                      fontSize: 14,
                                    ),
                                  ),
                                ),
                              );
                            }

                            final message = _messages[index];
                            return Align(
                              alignment: message.isUser
                                  ? Alignment.centerRight
                                  : Alignment.centerLeft,
                              child: Container(
                                constraints: BoxConstraints(
                                  maxWidth: MediaQuery.of(context).size.width * 0.78,
                                ),
                                margin: const EdgeInsets.only(bottom: 12),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 12,
                                ),
                                decoration: BoxDecoration(
                                  color: message.isUser
                                      ? const Color(0xFFE8D0B5)
                                      : const Color(0xFF1B1B1E),
                                  borderRadius: BorderRadius.circular(18),
                                  border: message.isUser
                                      ? null
                                      : Border.all(
                                          color: const Color(0xFF303034),
                                        ),
                                ),
                                child: message.isUser
                                    ? Text(
                                        message.text,
                                        style: const TextStyle(
                                          color: Colors.black,
                                          fontSize: 15,
                                          height: 1.45,
                                        ),
                                      )
                                    : MarkdownBody(
                                        data: message.text,
                                        selectable: true,
                                        styleSheet: MarkdownStyleSheet.fromTheme(
                                          Theme.of(context),
                                        ).copyWith(
                                          p: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 15,
                                            height: 1.45,
                                          ),
                                          code: const TextStyle(
                                            color: Color(0xFFE8D0B5),
                                            backgroundColor: Color(0xFF0D0D0F),
                                            fontFamily: 'monospace',
                                            fontSize: 13.5,
                                          ),
                                          codeblockDecoration: BoxDecoration(
                                            color: const Color(0xFF0D0D0F),
                                            borderRadius:
                                                BorderRadius.circular(10),
                                          ),
                                          a: const TextStyle(
                                            color: Color(0xFFE8D0B5),
                                          ),
                                        ),
                                      ),
                              ),
                            );
                          },
                        ),
                ),

                // ==================================================
                // INPUT
                // ==================================================

                Padding(
                  padding: const EdgeInsets.fromLTRB(
                    16,
                    10,
                    16,
                    18,
                  ),
                  child: Row(
                    children: [
                      // PLUS
                      GestureDetector(
                        onTap: openTools,
                        child: AnimatedContainer(
                          duration:
                              const Duration(milliseconds: 180),
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: showTools
                                ? const Color(0xFF303034)
                                : const Color(0xFF202023),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            showTools
                                ? Icons.close
                                : Icons.add,
                            color: Colors.white,
                            size: 24,
                          ),
                        ),
                      ),

                      const SizedBox(width: 9),

                      // INPUT FIELD
                      Expanded(
                        child: Container(
                          height: 54,
                          decoration: BoxDecoration(
                            color: const Color(0xFF151517),
                            borderRadius:
                                BorderRadius.circular(29),
                            border: Border.all(
                              color: const Color(0xFF303034),
                            ),
                          ),
                          child: TextField(
                            controller: controller,
                            focusNode: _inputFocusNode,
                            autofocus: true,
                            textInputAction: TextInputAction.send,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) =>
                                sendMessage(),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                            decoration:
                                InputDecoration(
                              hintText:
                                  'Ask Sofia anything...',
                              hintStyle: const TextStyle(
                                color: Color(0xFF77777D),
                              ),
                              border: InputBorder.none,
                              contentPadding:
                                  const EdgeInsets.symmetric(
                                horizontal: 19,
                                vertical: 16,
                              ),
                              suffixIcon: IconButton(
                                tooltip: _isListening
                                    ? 'Stop listening'
                                    : 'Voice input',
                                onPressed: _toggleListening,
                                icon: Icon(
                                  _isListening ? Icons.mic : Icons.mic_none,
                                  color: _isListening
                                      ? const Color(0xFFE8D0B5)
                                      : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 9),

                      // SEND
                      GestureDetector(
                        onTap: controller.text.trim().isEmpty
                            ? _openVoiceMode
                            : sendMessage,
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration:
                              const BoxDecoration(
                            color: Color(0xFFE8D0B5),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            controller.text.trim().isEmpty
                                ? Icons.graphic_eq
                                : Icons.arrow_upward,
                            color: Colors.black,
                            size: 23,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),

            // ====================================================
            // COMPACT TOOLS
            // ====================================================

            if (showTools)
              Positioned(
                left: 15,
                bottom: 72,
                child: _buildCompactTools(),
              ),
          ],
        ),
      ),
    );
  }

  Future<void> _openChat(String chatId) async {
    try {
      final chatDoc = await _chatsCollection.doc(chatId).get();
      final messageSnapshot = await _chatsCollection
          .doc(chatId)
          .collection('messages')
          .orderBy('createdAt')
          .get();

      final loadedMessages = <_ChatMessage>[];
      final history = <Content>[];

      for (final doc in messageSnapshot.docs) {
        final data = doc.data();
        final text = data['text'] as String?;
        final isUser = data['isUser'] as bool?;

        if (text != null && isUser != null) {
          loadedMessages.add(
            _ChatMessage(
              text: text,
              isUser: isUser,
            ),
          );

          history.add(
            isUser
                ? Content.text(text)
                : Content.model([TextPart(text)]),
          );
        }
      }

      final title = chatDoc.data()?['title'] as String?;

      _chatSession = _geminiModel.startChat(history: history);

      if (!mounted) return;

      setState(() {
        _currentChatId = chatId;
        _currentChatTitle = title;
        _messages
          ..clear()
          ..addAll(loadedMessages);
        showTools = false;
        isSending = false;
      });

      Navigator.pop(context);
      _inputFocusNode.requestFocus();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not open chat: ${_cleanGeminiError(e)}',
          ),
        ),
      );
    }
  }

  Future<void> _deleteChat(String chatId) async {
    final shouldDelete = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: const Color(0xFF1B1B1E),
          title: const Text(
            'Delete chat?',
            style: TextStyle(color: Colors.white),
          ),
          content: const Text(
            'This chat and its messages will be permanently deleted.',
            style: TextStyle(color: Color(0xFFB5B5BA)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text(
                'Cancel',
                style: TextStyle(color: Color(0xFFB5B5BA)),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Delete',
                style: TextStyle(color: Color(0xFFE8D0B5)),
              ),
            ),
          ],
        );
      },
    );

    if (shouldDelete != true) return;

    try {
      final chatRef = _chatsCollection.doc(chatId);
      final messagesSnapshot =
          await chatRef.collection('messages').get();

      final batch = FirebaseFirestore.instance.batch();

      for (final messageDoc in messagesSnapshot.docs) {
        batch.delete(messageDoc.reference);
      }

      batch.delete(chatRef);
      await batch.commit();

      if (!mounted) return;

      if (_currentChatId == chatId) {
        setState(() {
          _messages.clear();
          _currentChatId = null;
          _currentChatTitle = null;
          showTools = false;
          isSending = false;
        });
        _resetGeminiChat();
        _inputFocusNode.requestFocus();
      }

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Chat deleted.'),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Could not delete chat: ${_cleanGeminiError(e)}',
          ),
        ),
      );
    }
  }

  // ============================================================
  // SIDEBAR
  // ============================================================

  Widget _buildSidebar() {
    return Drawer(
      backgroundColor: const Color(0xFF111113),
      child: SafeArea(
        child: Column(
          children: [
            // ==================================================
            // SIDEBAR HEADER
            // ==================================================

            Padding(
              padding: const EdgeInsets.fromLTRB(
                18,
                18,
                12,
                18,
              ),
              child: Row(
                children: [
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: const Color(0xFF202023),
                      borderRadius:
                          BorderRadius.circular(13),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '✦',
                      style: TextStyle(
                        fontSize: 24,
                        color: Color(0xFFE8D0B5),
                      ),
                    ),
                  ),

                  const SizedBox(width: 12),

                  const Text(
                    'Sofia',
                    style: TextStyle(
                      fontSize: 23,
                      color: Colors.white,
                    ),
                  ),

                  const Spacer(),

                  IconButton(
                    onPressed: () {
                      Navigator.pop(context);
                    },
                    icon: const Icon(
                      Icons.close,
                      color: Colors.white,
                    ),
                  ),
                ],
              ),
            ),

            const Divider(
              color: Color(0xFF29292D),
              height: 1,
            ),

            const SizedBox(height: 10),

            // ==================================================
            // NEW CHAT
            // ==================================================

            Padding(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: newChat,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 14,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFF202023),
                      borderRadius:
                          BorderRadius.circular(14),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.add_comment_outlined,
                          color: Colors.white,
                          size: 21,
                        ),
                        SizedBox(width: 12),
                        Text(
                          'New chat',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 24),

            // ==================================================
            // RECENT CHATS
            // ==================================================

            const Padding(
              padding:
                  EdgeInsets.symmetric(horizontal: 20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Recent chats',
                  style: TextStyle(
                    color: Color(0xFF77777D),
                    fontSize: 13,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _chatsCollection
                    .orderBy('updatedAt', descending: true)
                    .limit(30)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Color(0xFFE8D0B5),
                        ),
                      ),
                    );
                  }

                  if (snapshot.hasError) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Could not load chats.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: Color(0xFF77777D),
                            fontSize: 13,
                          ),
                        ),
                      ),
                    );
                  }

                  final chats = snapshot.data?.docs ?? [];

                  if (chats.isEmpty) {
                    return const Center(
                      child: Padding(
                        padding: EdgeInsets.all(30),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.chat_bubble_outline,
                              color: Color(0xFF4F4F54),
                              size: 32,
                            ),
                            SizedBox(height: 12),
                            Text(
                              'No chats yet',
                              style: TextStyle(
                                color: Color(0xFF77777D),
                                fontSize: 14,
                              ),
                            ),
                            SizedBox(height: 6),
                            Text(
                              'Your conversations will appear here.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Color(0xFF55555A),
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 10),
                    itemCount: chats.length,
                    itemBuilder: (context, index) {
                      final doc = chats[index];
                      final data = doc.data();
                      final title =
                          (data['title'] as String?)?.trim().isNotEmpty == true
                              ? (data['title'] as String)
                              : 'New chat';

                      final isCurrent = doc.id == _currentChatId;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 5),
                        child: Material(
                          color: isCurrent
                              ? const Color(0xFF202023)
                              : Colors.transparent,
                          borderRadius: BorderRadius.circular(12),
                          child: InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => _openChat(doc.id),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 11,
                              ),
                              child: Row(
                                children: [
                                  const Icon(
                                    Icons.chat_bubble_outline,
                                    color: Color(0xFF77777D),
                                    size: 17,
                                  ),
                                  const SizedBox(width: 10),
                                  Expanded(
                                    child: Text(
                                      title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 13,
                                      ),
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    tooltip: 'Chat options',
                                    color: const Color(0xFF222225),
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.more_vert,
                                      color: Color(0xFF77777D),
                                      size: 19,
                                    ),
                                    onSelected: (value) {
                                      if (value == 'delete') {
                                        _deleteChat(doc.id);
                                      }
                                    },
                                    itemBuilder: (context) => const [
                                      PopupMenuItem<String>(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(
                                              Icons.delete_outline,
                                              color: Colors.white,
                                              size: 18,
                                            ),
                                            SizedBox(width: 10),
                                            Text(
                                              'Delete chat',
                                              style: TextStyle(
                                                color: Colors.white,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),

            const Divider(
              color: Color(0xFF29292D),
              height: 1,
            ),

            // ==================================================
            // USER ACCOUNT AT BOTTOM
            // ==================================================

            Padding(
              padding: const EdgeInsets.fromLTRB(
                12,
                8,
                12,
                10,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF18181A),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration:
                          const BoxDecoration(
                        color: Color(0xFF29292D),
                        shape: BoxShape.circle,
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        initial,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),

                    const SizedBox(width: 10),

                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 1,
                            overflow:
                                TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 14,
                            ),
                          ),

                          if (email.isNotEmpty)
                            Text(
                              email,
                              maxLines: 1,
                              overflow:
                                  TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: Color(0xFF77777D),
                                fontSize: 11,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // LOGOUT BUTTON
                    IconButton(
                      tooltip: 'Log out',
                      onPressed: logout,
                      icon: const Icon(
                        Icons.logout,
                        color: Color(0xFF929296),
                        size: 20,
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

  // ============================================================
  // COMPACT TOOLS
  // ============================================================

  Widget _buildCompactTools() {
    return Container(
      width: 238,
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF19191B),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFF303034),
        ),
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 20,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(
                child: _CompactToolItem(
                  icon: Icons.attach_file,
                  title: 'File',
                  onTap: pickFileForSofia,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactToolItem(
                  icon: Icons.camera_alt_outlined,
                  title: 'Camera',
                  onTap: takePhotoForSofia,
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: _CompactToolItem(
                  icon: Icons.image_outlined,
                  title: 'Image',
                  onTap: pickImageForSofia,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactToolItem(
                  icon: Icons.language,
                  title: 'Search',
                  onTap: () => _prefillPrompt('Search the web and tell me: '),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            children: [
              Expanded(
                child: _CompactToolItem(
                  icon: Icons.code,
                  title: 'Code',
                  onTap: () =>
                      _prefillPrompt('Write complete code for: '),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _CompactToolItem(
                  icon: Icons.bar_chart_outlined,
                  title: 'Analyze',
                  onTap: () =>
                      _prefillPrompt('Analyze and explain: '),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _speech.stop();
    controller.dispose();
    _scrollController.dispose();
    _inputFocusNode.dispose();
    super.dispose();
  }
}

// ============================================================
// COMPACT TOOL ITEM
// ============================================================

class _CompactToolItem extends StatelessWidget {
  final IconData icon;
  final String title;
  final VoidCallback onTap;

  const _CompactToolItem({
    required this.icon,
    required this.title,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: const Color(0xFF222225),
      borderRadius: BorderRadius.circular(13),
      child: InkWell(
        borderRadius: BorderRadius.circular(13),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 11,
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: Colors.white,
                size: 19,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
