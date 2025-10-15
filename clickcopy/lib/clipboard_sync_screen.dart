import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:convert';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'saved_item.dart';
import 'user_details_screen.dart';
import 'dart:math';

const String wsUrl = 'ws://0.0.0.0:8080';

class ClipboardSyncScreen extends StatefulWidget {
  const ClipboardSyncScreen({super.key});

  @override
  State<ClipboardSyncScreen> createState() => _ClipboardSyncScreenState();
}

class _ClipboardSyncScreenState extends State<ClipboardSyncScreen>
    with SingleTickerProviderStateMixin {
  List<SavedItem> _savedItems = [];
  WebSocketChannel? _channel;
  bool _isConnected = false;
  late AnimationController _bgController;

  @override
  void initState() {
    super.initState();
    _loadItems();
    _connectWebSocket();
    _bgController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 8),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _channel?.sink.close();
    _bgController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    final prefs = await SharedPreferences.getInstance();
    final keys = prefs.getKeys();
    final List<SavedItem> loadedItems = [];

    for (var key in keys) {
      final jsonString = prefs.getString(key);
      if (jsonString != null) {
        loadedItems.add(SavedItem.fromJson(jsonDecode(jsonString)));
      }
    }

    setState(() {
      _savedItems = loadedItems
        ..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    });
  }

  Future<void> _saveNewItem(String name, String content) async {
    final prefs = await SharedPreferences.getInstance();
    final newItem = SavedItem(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: name,
      content: content,
      timestamp: DateTime.now(),
    );

    await prefs.setString(newItem.id, jsonEncode(newItem.toJson()));
    _loadItems();
  }

  void _connectWebSocket() {
    try {
      _channel = WebSocketChannel.connect(Uri.parse(wsUrl));
      setState(() => _isConnected = true);

      _channel?.stream.listen((data) {
        String newContent = data.toString();
        _promptAndSave(newContent);
      }, onError: (error) {
        setState(() => _isConnected = false);
        _showConnectionFailure();
      }, onDone: () {
        setState(() => _isConnected = false);
      });

    } catch (e) {
      setState(() => _isConnected = false);
    }
  }

  void _showConnectionFailure() {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Connection lost. Check PC server & Wi-Fi.'),
          backgroundColor: Colors.redAccent,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  void _promptAndSave(String clipboardContent) {
    TextEditingController nameController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('PC Copy Received!'),
          content: TextField(
            controller: nameController,
            style: const TextStyle(color: Colors.white),
            decoration: const InputDecoration(
              hintText: 'e.g., Shopping List Link',
              labelText: 'Give it a Name',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: Colors.grey)),
            ),
            ElevatedButton(
              onPressed: () {
                if (nameController.text.trim().isNotEmpty) {
                  _saveNewItem(nameController.text.trim(), clipboardContent);
                  Navigator.pop(context);
                }
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.tealAccent[400],
                foregroundColor: Colors.black,
              ),
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text('ClickCopy Vault',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.white)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 12.0),
            child: Icon(
              _isConnected ? Icons.cloud_done : Icons.cloud_off,
              color: _isConnected ? Colors.tealAccent[400] : Colors.redAccent,
              size: 20,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.refresh, color: Colors.white70),
            onPressed: _loadItems,
            tooltip: 'Reload Items',
          ),
          IconButton(
            icon: const Icon(Icons.person, color: Colors.white70),
            tooltip: 'User Details',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => const UserDetailsScreen(
                    username: 'demo_user', // Replace with actual user data
                    email: 'demo@email.com',
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: _bgController,
        builder: (context, child) {
          return Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Colors.tealAccent.withOpacity(0.3),
                  Colors.blue.withOpacity(0.3),
                  Colors.purpleAccent.withOpacity(0.3),
                  Colors.orangeAccent.withOpacity(0.2),
                ],
                stops: [
                  0.1 + 0.2 * sin(_bgController.value * 2 * pi),
                  0.4 + 0.2 * cos(_bgController.value * 2 * pi),
                  0.7 - 0.2 * sin(_bgController.value * 2 * pi),
                  1.0,
                ],
              ),
            ),
            child: child,
          );
        },
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 24.0, horizontal: 16.0),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: Colors.tealAccent[400],
                      child: Icon(Icons.copy, color: Colors.white, size: 32),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Text(
                        "Welcome to your Clipboard Vault!",
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.white.withOpacity(0.95),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: _savedItems.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(32.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.content_paste_off,
                                  size: 80, color: Colors.purpleAccent),
                              const SizedBox(height: 16),
                              const Text(
                                'Nothing saved yet.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.bold,
                                    color: Colors.white),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Copy something on your PC to sync it here instantly.',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                    fontSize: 15,
                                    color: Colors.white.withOpacity(0.8)),
                              ),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.only(bottom: 80),
                        itemCount: _savedItems.length,
                        itemBuilder: (context, index) {
                          final item = _savedItems[index];
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 500),
                            curve: Curves.easeInOut,
                            margin: const EdgeInsets.symmetric(
                                horizontal: 16.0, vertical: 8.0),
                            child: Card(
                              elevation: 8,
                              shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18)),
                              color: Colors.white.withOpacity(0.93),
                              child: ListTile(
                                leading: CircleAvatar(
                                  backgroundColor: Colors.tealAccent[400],
                                  child: Icon(Icons.link, color: Colors.white),
                                ),
                                title: Text(item.name,
                                    style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                        fontSize: 17,
                                        color: Colors.black)),
                                subtitle: Text(
                                  item.content,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                      color: Colors.black87, fontSize: 14),
                                ),
                                trailing: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Text(
                                      '${item.timestamp.day}/${item.timestamp.month}',
                                      style: const TextStyle(
                                          fontSize: 12, color: Colors.grey),
                                    ),
                                    Text(
                                      '${item.timestamp.hour}:${item.timestamp.minute.toString().padLeft(2, '0')}',
                                      style: const TextStyle(
                                          fontSize: 10, color: Colors.grey),
                                    ),
                                  ],
                                ),
                                onTap: () {
                                  showModalBottomSheet(
                                    context: context,
                                    backgroundColor: Colors.white,
                                    shape: const RoundedRectangleBorder(
                                      borderRadius: BorderRadius.vertical(
                                          top: Radius.circular(24)),
                                    ),
                                    builder: (context) => Padding(
                                      padding: const EdgeInsets.all(24.0),
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            item.name,
                                            style: const TextStyle(
                                                fontSize: 20,
                                                fontWeight: FontWeight.bold),
                                          ),
                                          const SizedBox(height: 12),
                                          Text(
                                            item.content,
                                            style: const TextStyle(
                                                fontSize: 16,
                                                color: Colors.black87),
                                          ),
                                          const SizedBox(height: 24),
                                          Align(
                                            alignment: Alignment.centerRight,
                                            child: ElevatedButton.icon(
                                              icon: const Icon(Icons.copy),
                                              label: const Text('Copy'),
                                              onPressed: () {
                                                Navigator.pop(context);
                                                ScaffoldMessenger.of(context)
                                                    .showSnackBar(
                                                  SnackBar(
                                                    content: const Text(
                                                        'Copied to clipboard!'),
                                                    backgroundColor:
                                                        Colors.tealAccent[400],
                                                  ),
                                                );
                                              },
                                              style: ElevatedButton.styleFrom(
                                                backgroundColor:
                                                    Colors.tealAccent[400],
                                                foregroundColor: Colors.black,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                },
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
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          _promptAndSave("https://www.flutter.dev/docs/new-widget-of-the-week");
        },
        tooltip: 'Test Copy',
        child: const Icon(Icons.add),
      ),
    );
  }
}