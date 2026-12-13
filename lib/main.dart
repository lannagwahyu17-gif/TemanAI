
import 'package:flutter/material.dart';
import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await LocalDatabase.instance.database;
  runApp(const TemanAIApp());
}

class Character {
  final String id;
  final String name;
  final String description;
  final String emoji;
  final String mood;

  const Character({
    required this.id,
    required this.name,
    required this.description,
    required this.emoji,
    required this.mood,
  });
}

const characters = [
  Character(
    id: 'alya',
    name: 'Alya',
    description: 'Ceria, ramah, dan suka bercanda.',
    emoji: '😊',
    mood: 'Senang',
  ),
  Character(
    id: 'nara',
    name: 'Nara',
    description: 'Tenang, dewasa, dan perhatian.',
    emoji: '😌',
    mood: 'Tenang',
  ),
  Character(
    id: 'kiara',
    name: 'Kiara',
    description: 'Ceria, spontan, dan sedikit usil.',
    emoji: '😜',
    mood: 'Jahil',
  ),
];

class LocalDatabase {
  LocalDatabase._();
  static final instance = LocalDatabase._();

  Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;

    final location = join(await getDatabasesPath(), 'temanai.db');

    _database = await openDatabase(
      location,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE messages (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            character_id TEXT NOT NULL,
            sender TEXT NOT NULL,
            message TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE memories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            character_id TEXT NOT NULL,
            memory TEXT NOT NULL,
            created_at TEXT NOT NULL
          )
        ''');
      },
    );

    return _database!;
  }

  Future<void> saveMessage(
    String characterId,
    String sender,
    String message,
  ) async {
    final db = await database;
    await db.insert('messages', {
      'character_id': characterId,
      'sender': sender,
      'message': message,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getMessages(
    String characterId,
  ) async {
    final db = await database;
    return db.query(
      'messages',
      where: 'character_id = ?',
      whereArgs: [characterId],
      orderBy: 'id ASC',
    );
  }

  Future<void> saveMemory(String characterId, String memory) async {
    final db = await database;
    await db.insert('memories', {
      'character_id': characterId,
      'memory': memory,
      'created_at': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getMemories(
    String characterId,
  ) async {
    final db = await database;
    return db.query(
      'memories',
      where: 'character_id = ?',
      whereArgs: [characterId],
      orderBy: 'id DESC',
    );
  }
}

class TemanAIApp extends StatelessWidget {
  const TemanAIApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TemanAI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: const Color(0xFF8065D8),
        brightness: Brightness.dark,
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'TemanAI',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Teman AI kamu',
            style: TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text('Pilih karakter untuk memulai percakapan.'),
          const SizedBox(height: 20),
          for (final character in characters)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.all(12),
                leading: CircleAvatar(
                  radius: 28,
                  child: Text(
                    character.emoji,
                    style: const TextStyle(fontSize: 27),
                  ),
                ),
                title: Text(
                  character.name,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${character.description}\nMood: ${character.mood}',
                ),
                isThreeLine: true,
                trailing: const Icon(Icons.chevron_right),
                onTap: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChatPage(character: character),
                    ),
                  );
                },
              ),
            ),
        ],
      ),
    );
  }
}

class ChatPage extends StatefulWidget {
  final Character character;

  const ChatPage({super.key, required this.character});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final controller = TextEditingController();
  List<Map<String, Object?>> messages = [];
  bool loading = true;

  @override
  void initState() {
    super.initState();
    loadMessages();
  }

  Future<void> loadMessages() async {
    final data = await LocalDatabase.instance.getMessages(
      widget.character.id,
    );

    if (!mounted) return;

    setState(() {
      messages = data;
      loading = false;
    });
  }

  Future<void> sendMessage() async {
    final text = controller.text.trim();
    if (text.isEmpty) return;

    controller.clear();

    await LocalDatabase.instance.saveMessage(
      widget.character.id,
      'user',
      text,
    );

    await loadMessages();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final character = widget.character;

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Text(character.emoji),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(character.name),
                Text(
                  'Mood: ${character.mood}',
                  style: const TextStyle(fontSize: 11),
                ),
              ],
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: loading
                ? const Center(child: CircularProgressIndicator())
                : messages.isEmpty
                    ? Center(
                        child: Text(
                          'Mulai percakapan dengan ${character.name}!',
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: messages.length,
                        itemBuilder: (context, index) {
                          final item = messages[index];
                          final isUser = item['sender'] == 'user';

                          return Align(
                            alignment: isUser
                                ? Alignment.centerRight
                                : Alignment.centerLeft,
                            child: Container(
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.all(12),
                              constraints: const BoxConstraints(
                                maxWidth: 280,
                              ),
                              decoration: BoxDecoration(
                                color: isUser
                                    ? Colors.deepPurple
                                    : Colors.grey.shade800,
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Text(item['message'].toString()),
                            ),
                          );
                        },
                      ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: controller,
                      decoration: const InputDecoration(
                        hintText: 'Tulis pesan...',
                        border: OutlineInputBorder(),
                      ),
                      onSubmitted: (_) => sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: sendMessage,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
