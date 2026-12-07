// The app's files on the web: the page's local storage.
import 'package:web/web.dart' as web;

/// The text kept as [name], if there is one.
Future<String?> loadText(String name) async =>
    web.window.localStorage.getItem(name);

/// Keeps [text] as [name].
Future<void> saveText(String name, String text) async =>
    web.window.localStorage.setItem(name, text);
