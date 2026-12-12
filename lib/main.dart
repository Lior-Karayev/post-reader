import 'package:flutter/material.dart';
import 'api_service.dart';
import 'ask_ai_screen.dart';
import 'post.dart';

void main() => runApp(const MaterialApp(home: PostListScreen()));

class PostListScreen extends StatefulWidget {
  const PostListScreen({super.key, this.api});
  final ApiService? api;

  @override
  State<PostListScreen> createState() => _PostListScreenState();
}

class _PostListScreenState extends State<PostListScreen> {
  late final ApiService _api = widget.api ?? ApiService();
  late Future<List<Post>> _postsFuture;

  @override
  void initState() {
    super.initState();
    _postsFuture = _api.fetchPosts(); // start the request ONCE
  }

  Future<void> _refresh() async {
    // Block body: an arrow `() => _postsFuture = ...` would return the Future
    // from the setState callback, which Flutter rejects with an assertion.
    setState(() {
      _postsFuture = _api.fetchPosts();
    });
    try {
      await _postsFuture;
    } catch (_) {
      // FutureBuilder shows the error; don't let RefreshIndicator crash.
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Post Reader'),
        actions: [
          IconButton(
            tooltip: 'Ask AI',
            icon: const Icon(Icons.smart_toy_outlined),
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const AskAiScreen()),
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<Post>>(
        future: _postsFuture,
        builder: (context, snapshot) {
          // 1. Waiting
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          // 2. Error
          if (snapshot.hasError) {
            return Center(
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                Text('Error: ${snapshot.error}'),
                const SizedBox(height: 12),
                ElevatedButton(onPressed: _refresh, child: const Text('Retry')),
              ]),
            );
          }
          // 3. Data
          final posts = snapshot.data!;
          return RefreshIndicator(
            onRefresh: _refresh,
            child: ListView.separated(
              itemCount: posts.length,
              separatorBuilder: (_, _) => const Divider(height: 1),
              itemBuilder: (context, i) => ListTile(
                leading: CircleAvatar(child: Text('${posts[i].id}')),
                title: Text(posts[i].title,
                    maxLines: 1, overflow: TextOverflow.ellipsis),
                subtitle: Text(posts[i].body,
                    maxLines: 2, overflow: TextOverflow.ellipsis),
              ),
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        child: const Icon(Icons.send),
        onPressed: () async {
          final messenger = ScaffoldMessenger.of(context);
          try {
            final created = await _api.createPost(
              const Post(
                  userId: 1, title: 'Hello from Flutter', body: 'My first POST'),
            );
            messenger.showSnackBar(
              SnackBar(content: Text('Created post #${created.id}')),
            );
          } catch (e) {
            messenger.showSnackBar(SnackBar(content: Text('Error: $e')));
          }
        },
      ),
    );
  }
}
