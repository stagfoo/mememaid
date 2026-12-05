import 'package:shared_preferences/shared_preferences.dart';

/// Folders pinned as favourites. They are offered as drop targets whichever
/// folder is being sorted, so a "Reactions" folder elsewhere on the device
/// doesn't have to be a subfolder of every folder you sort.
///
/// Kept in the order they were added: the grid shows them that way, so a
/// favourite never jumps to a new spot under your thumb.
class FavoriteFolders {
  static const _key = 'favorite_folders';

  /// More than this and the pinned section crowds out the folder you're sorting.
  static const max = 20;

  Future<List<String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getStringList(_key) ?? const [];
  }

  /// Adds [path] at the end, unless it is already there or the list is full
  /// (see [isFull]).
  Future<List<String>> add(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getStringList(_key) ?? const [];
    if (existing.contains(path) || existing.length >= max) return existing;
    final updated = [...existing, path];
    await prefs.setStringList(_key, updated);
    return updated;
  }

  static bool isFull(List<String> favorites) => favorites.length >= max;

  Future<List<String>> remove(String path) async {
    final prefs = await SharedPreferences.getInstance();
    final updated = (prefs.getStringList(_key) ?? const [])
        .where((p) => p != path)
        .toList();
    await prefs.setStringList(_key, updated);
    return updated;
  }
}
