import 'package:flutter/material.dart';
import 'ai_service.dart';

class AskAiScreen extends StatefulWidget {
  const AskAiScreen({super.key, this.ai});
  final AiService? ai;

  @override
  State<AskAiScreen> createState() => _AskAiScreenState();
}

class _AskAiScreenState extends State<AskAiScreen> {
  late final AiService _ai = widget.ai ?? AiService();
  final _controller = TextEditingController();
  Future<String>? _answerFuture; // null until the first question is sent

  void _send() {
    final prompt = _controller.text.trim();
    if (prompt.isEmpty) return;
    FocusScope.of(context).unfocus();
    // Block body: an arrow would return the Future from the setState callback,
    // which Flutter rejects with an assertion.
    setState(() {
      // FutureBuilder shows any error; ignore() only stops an instant failure
      // (such as a missing key) from also being reported as unhandled.
      _answerFuture = _ai.ask(prompt)..ignore();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ask AI')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(children: [
              Expanded(
                child: TextField(
                  controller: _controller,
                  decoration: const InputDecoration(
                    labelText: 'Your question',
                    border: OutlineInputBorder(),
                  ),
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _send(),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.icon(
                onPressed: _send,
                icon: const Icon(Icons.send),
                label: const Text('Send'),
              ),
            ]),
            const SizedBox(height: 16),
            Expanded(
              child: _answerFuture == null
                  ? const Center(child: Text('Ask something to get started.'))
                  : FutureBuilder<String>(
                      future: _answerFuture,
                      builder: (context, snapshot) {
                        // 1. Waiting
                        if (snapshot.connectionState ==
                            ConnectionState.waiting) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        // 2. Error
                        if (snapshot.hasError) {
                          return Center(
                            child: Text('Error: ${snapshot.error}',
                                style: TextStyle(
                                    color:
                                        Theme.of(context).colorScheme.error)),
                          );
                        }
                        // 3. Data
                        return SingleChildScrollView(
                          child: SelectableText(snapshot.data!),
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
