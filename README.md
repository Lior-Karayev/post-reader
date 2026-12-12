# Post Reader

A Flutter app for Lab 2, "Calling a REST API from Flutter". It loads posts from
[JSONPlaceholder](https://jsonplaceholder.typicode.com), shows them in a list,
sends a new post, and has an Ask AI screen that uses the Google Gemini API.

## Run it

```bash
flutter pub get
flutter run
```

Everything except Ask AI works without a key.

## Ask AI

Create a Gemini API key in [Google AI Studio](https://aistudio.google.com/apikey)
and pass it in at run time. The key is never stored in the source code.

```bash
flutter run --dart-define=AI_API_KEY=your_key_here
```

On Linux or macOS with an Android phone connected, `./run_with_key.sh` asks for
the key at a hidden prompt, installs the app and saves a screenshot of the answer.

A key passed this way is embedded in the built app, so don't share that build.

## Code

| File | What it does |
|---|---|
| `lib/post.dart` | `Post` model with `fromJson` and `toJson` |
| `lib/api_service.dart` | `fetchPosts()` and `createPost()` |
| `lib/main.dart` | Post list with loading, error and data states |
| `lib/ai_service.dart` | Sends a question to Gemini and returns the answer |
| `lib/ask_ai_screen.dart` | Ask AI screen |

Run the tests with `flutter test`.

## Screenshots

| Loading | Post list | Created post | AI answer |
|---|---|---|---|
| <img src="screenshots/01_loading_spinner.png" width="200" alt="Loading spinner"> | <img src="screenshots/02_post_list.png" width="200" alt="Post list"> | <img src="screenshots/03_created_post.png" width="200" alt="Created post #101 message"> | <img src="screenshots/04_ai_answer.png" width="200" alt="Answer from Gemini"> |
