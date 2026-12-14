import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:intl/intl.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
import '../services/neurabot_api_service.dart';
import 'dart:async';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  final DatabaseReference _chatRef = FirebaseDatabase.instance.ref('chat_logs');
  final DatabaseReference _arduinoResponseRef =
      FirebaseDatabase.instance.ref('ArduinoResponses');
  final DatabaseReference _commandRef =
      FirebaseDatabase.instance.ref('commands');
  final DatabaseReference _commandLogRef =
      FirebaseDatabase.instance.ref('command_logs');
  final DatabaseReference _learnedCommandsRef =
      FirebaseDatabase.instance.ref('learned_commands');

  final FlutterLocalNotificationsPlugin _localNotificationsPlugin =
      FlutterLocalNotificationsPlugin();
  final stt.SpeechToText _speech = stt.SpeechToText();
  final NeuraBotApiService _neuraBotService = NeuraBotApiService();

  List<Map<String, String>> _messages = [];
  List<String> _memorySuggestions = [];

  bool _isListening = false;
  bool _isBotTyping = false;
  bool _showScrollDown = false;

  late StreamSubscription<DatabaseEvent> _chatSubscription;
  late StreamSubscription<DatabaseEvent> _arduinoSubscription;

  @override
  void initState() {
    super.initState();
    _initializeNotifications();
    _listenToChat();
    _listenToArduinoResponses();
    _listenToLearnedCommands();
    _scrollController.addListener(_handleScroll);
  }

  void _initializeNotifications() async {
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');
    const InitializationSettings initSettings =
        InitializationSettings(android: androidSettings);
    await _localNotificationsPlugin.initialize(initSettings);
  }

  void _handleScroll() {
    final atBottom = _scrollController.offset >=
        _scrollController.position.maxScrollExtent - 300;
    setState(() => _showScrollDown = !atBottom);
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

  void _listenToChat() {
    _chatSubscription = _chatRef.onChildAdded.listen((event) {
      final msg = Map<String, String>.from(event.snapshot.value as Map);
      if (!_isDuplicate(msg)) _addMessage(msg);
    });
  }

  void _listenToArduinoResponses() {
    _arduinoSubscription = _arduinoResponseRef.onChildAdded.listen((event) {
      final response = event.snapshot.value.toString();
      final timestamp = DateFormat('HH:mm:ss').format(DateTime.now());
      final msg = {
        'sender': 'Arduino',
        'text': response,
        'timestamp': timestamp
      };
      _chatRef.push().set(msg);
      _showNotification(response);
    });
  }

  Future<void> _showNotification(String response) async {
    const androidDetails = AndroidNotificationDetails(
        'arduino_channel', 'Arduino Responses',
        importance: Importance.max, priority: Priority.high);
    await _localNotificationsPlugin.show(
        DateTime.now().millisecondsSinceEpoch ~/ 1000,
        'Arduino Response',
        response,
        NotificationDetails(android: androidDetails));
  }

  void _listenToLearnedCommands() {
    _learnedCommandsRef.onValue.listen((event) {
      if (!event.snapshot.exists) return;
      final data = Map<String, dynamic>.from(event.snapshot.value as Map);
      final sorted = data.entries.toList()
        ..sort((a, b) => (b.value as int).compareTo(a.value as int));
      setState(() {
        _memorySuggestions = sorted.take(5).map((e) => e.key).toList();
      });
    });
  }

  bool _isDuplicate(Map<String, String> msg) {
    return _messages.any((m) =>
        m['text'] == msg['text'] &&
        m['timestamp'] == msg['timestamp'] &&
        m['sender'] == msg['sender']);
  }

  void _addMessage(Map<String, String> msg) {
    setState(() => _messages.add(msg));
    _scrollToBottom();
  }

  Future<void> _sendMessage(String input) async {
    final text = input.trim();
    if (text.isEmpty) return;

    final timestamp = DateFormat('HH:mm:ss').format(DateTime.now());
    final userMsg = {'sender': 'User', 'text': text, 'timestamp': timestamp};

    _chatRef.push().set(userMsg);
    _commandLogRef.push().set(userMsg);
    _messageController.clear();
    _scrollToBottom();

    setState(() => _isBotTyping = true);

    try {
      final reply = await _neuraBotService.getNeuraReply(text);

      final botMsg = {
        'sender': 'NeuraBot',
        'text': reply['smart_reply'] ?? 'No response',
        'timestamp': DateFormat('HH:mm:ss').format(DateTime.now())
      };

      _chatRef.push().set(botMsg);

      if (reply['send_command'] != null) {
        _commandRef.set(reply['send_command']);
        _learnedCommandsRef
            .child(reply['send_command'])
            .set(ServerValue.increment(1));
      }
    } catch (_) {
      _chatRef.push().set({
        'sender': 'NeuraBot',
        'text': 'Error: Could not connect to AI.',
        'timestamp': DateFormat('HH:mm:ss').format(DateTime.now())
      });
    }

    setState(() => _isBotTyping = false);
    _scrollToBottom();
  }

  void _deleteMessage(int index) {
    final msg = _messages[index];
    setState(() => _messages.removeAt(index));
    // Optionally remove from Firebase if necessary
    _chatRef
        .orderByChild("timestamp")
        .equalTo(msg['timestamp'])
        .once()
        .then((event) {
      if (event.snapshot.exists) {
        final key = event.snapshot.children.first.key;
        if (key != null) _chatRef.child(key).remove();
      }
    });
  }

  void _toggleListening() async {
    if (_isListening) {
      _speech.stop();
      setState(() => _isListening = false);
    } else {
      final available = await _speech.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            setState(() => _isListening = false);
          }
        },
        onError: (_) => setState(() => _isListening = false),
      );

      if (available) {
        setState(() => _isListening = true);
        _speech.listen(onResult: (result) {
          setState(() {
            _messageController.text = result.recognizedWords;
          });
        });
      }
    }
  }

  @override
  void dispose() {
    _chatSubscription.cancel();
    _arduinoSubscription.cancel();
    _scrollController.removeListener(_handleScroll);
    _messageController.dispose();
    _scrollController.dispose();
    _speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('NeuraHome Chat'),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
      body: Stack(
        children: [
          Column(
            children: [
              if (_memorySuggestions.isNotEmpty)
                _buildSuggestionsSection(
                    'Most Frequent Commands', _memorySuggestions),
              Expanded(
                child: ListView.builder(
                  controller: _scrollController,
                  padding: const EdgeInsets.all(8),
                  itemCount: _messages.length + (_isBotTyping ? 1 : 0),
                  itemBuilder: (context, index) {
                    if (_isBotTyping && index == _messages.length) {
                      return Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: const [
                            CircularProgressIndicator(strokeWidth: 2),
                            SizedBox(width: 8),
                            Text("NeuraBot is typing..."),
                          ],
                        ),
                      );
                    }

                    final msg = _messages[index];
                    final isUser = msg['sender'] == 'User';

                    return GestureDetector(
                      onLongPress: () => _deleteMessage(index),
                      child: Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Row(
                          mainAxisAlignment: isUser
                              ? MainAxisAlignment.end
                              : MainAxisAlignment.start,
                          children: [
                            if (!isUser)
                              const CircleAvatar(
                                backgroundColor: Colors.green,
                                radius: 14,
                                child: Icon(Icons.smart_toy,
                                    color: Colors.white, size: 16),
                              ),
                            if (!isUser) const SizedBox(width: 6),
                            Flexible(
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                margin: const EdgeInsets.symmetric(vertical: 4),
                                decoration: BoxDecoration(
                                  color: isUser
                                      ? Colors.blueAccent
                                      : Colors.grey[300],
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(msg['text'] ?? '',
                                        style: TextStyle(
                                            color: isUser
                                                ? Colors.white
                                                : Colors.black,
                                            fontSize: 16)),
                                    const SizedBox(height: 4),
                                    Text(msg['timestamp'] ?? '',
                                        style: TextStyle(
                                            color: isUser
                                                ? Colors.white70
                                                : Colors.black54,
                                            fontSize: 12)),
                                  ],
                                ),
                              ),
                            ),
                            if (isUser) const SizedBox(width: 6),
                            if (isUser)
                              const CircleAvatar(
                                backgroundColor: Colors.blue,
                                radius: 14,
                                child: Icon(Icons.person,
                                    color: Colors.white, size: 16),
                              ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
              _buildInputSection(),
            ],
          ),
          if (_showScrollDown)
            Positioned(
              right: 16,
              bottom: 100,
              child: FloatingActionButton.small(
                backgroundColor: Colors.deepPurple,
                onPressed: _scrollToBottom,
                child: const Icon(Icons.arrow_downward),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildSuggestionsSection(String title, List<String> suggestions) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.memory, color: Colors.deepPurple),
              const SizedBox(width: 8),
              Text(title,
                  style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.deepPurple)),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8.0,
            runSpacing: 8.0,
            children: suggestions.map((cmd) {
              return GestureDetector(
                onTap: () => _sendMessage(cmd),
                child: Chip(
                  label: Text(cmd, style: const TextStyle(color: Colors.white)),
                  backgroundColor: Colors.deepPurple,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildInputSection() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
      color: Colors.grey[200],
      child: Row(
        children: [
          Expanded(
            child: TextField(
              controller: _messageController,
              decoration: const InputDecoration(
                hintText: 'Type your message...',
                border: InputBorder.none,
              ),
              onSubmitted: _sendMessage,
            ),
          ),
          IconButton(
            icon: Icon(_isListening ? Icons.mic : Icons.mic_none),
            onPressed: _toggleListening,
            color: _isListening
                ? Colors.red
                : Theme.of(context).colorScheme.primary,
          ),
          IconButton(
            icon: const Icon(Icons.send),
            onPressed: () => _sendMessage(_messageController.text),
            color: Theme.of(context).colorScheme.primary,
          ),
        ],
      ),
    );
  }
}
