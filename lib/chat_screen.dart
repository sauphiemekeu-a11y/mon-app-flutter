import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _controller = TextEditingController();
  
  // 🔑 REMPLACEZ CECI PAR VOTRE CLÉ OPENAI (Elle commence par sk-...)
  static const String _apiKey = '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';
  
  // Historique des messages pour le contexte
  final List<Map<String, String>> messages = [
    {"sender": "ai", "text": "🤖 Bonjour ! Je suis le nouvel assistant ChatGPT de SuperGest. Que voulez-vous savoir sur vos données ?"}
  ];
  
  // Liste interne pour envoyer l'historique à l'API OpenAI
  final List<Map<String, String>> _apiContext = [
    {"role": "system", "content": "Tu es l'assistant intelligent de l'application SuperGest. Réponds de manière concise et utile."}
  ];

  bool _isLoading = false;

  Future<void> _sendMessage() async {
    final userMessage = _controller.text.trim();
    if (userMessage.isEmpty) return;

    _controller.clear();
    setState(() {
      messages.add({"sender": "user", "text": userMessage});
      _apiContext.add({"role": "user", "content": userMessage});
      _isLoading = true;
    });

    try {
      // Configuration de la requête vers l'API OpenAI
      final response = await http.post(
        Uri.parse('https://api.openai.com/v1/chat/completions'),
        headers: {
          'Content-Type': 'application/json; charset=utf-8',
          'Authorization': 'Bearer $_apiKey',
        },
        body: jsonEncode({
          'model': 'gpt-4o-mini', // Modèle performant et économique de ChatGPT
          'messages': _apiContext,
        }),
      );

      if (response.statusCode == 200) {
        // Décodage de la réponse si succès
        final data = jsonDecode(utf8.decode(response.bodyBytes));
        final aiText = data['choices'][0]['message']['content'];

        setState(() {
          messages.add({"sender": "ai", "text": aiText});
          _apiContext.add({"role": "assistant", "content": aiText});
          _isLoading = false;
        });
      } else {
        // En cas d'erreur API (ex: clé invalide, plus de crédits)
        print("🚨 ERREUR OPENAI (Code ${response.statusCode}): ${response.body}");
        setState(() {
          messages.add({
            "sender": "ai", 
            "text": "Erreur serveur OpenAI. Regardez la console VS Code pour les détails."
          });
          _isLoading = false;
        });
      }
    } catch (e) {
      // En cas de problème de connexion internet
      print("🚨 ERREUR RÉSEAU : $e");
      setState(() {
        messages.add({
          "sender": "ai", 
          "text": "Erreur de connexion. Vérifiez votre accès internet."
        });
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Assistant SuperGest (ChatGPT)"),
        backgroundColor: Colors.teal, // Changé en Teal pour marquer la différence
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.all(8.0),
              itemCount: messages.length,
              itemBuilder: (context, index) {
                final msg = messages[index];
                bool isUser = msg["sender"] == "user";
                return Align(
                  alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 4.0),
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: isUser ? Colors.teal[100] : Colors.grey[300],
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: Text(
                      msg["text"]!,
                      style: const TextStyle(
                        fontSize: 16,
                        color: Colors.black87, 
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.all(8.0),
              child: SizedBox(
                height: 20,
                width: 20,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            ),
          const Divider(height: 1),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 4.0),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: "Posez votre question à ChatGPT...",
                      border: InputBorder.none,
                    ),
                    onSubmitted: (_) => _sendMessage(),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.send, color: Colors.teal),
                  onPressed: _isLoading ? null : _sendMessage,
                )
              ],
            ),
          )
        ],
      ),
    );
  }
}