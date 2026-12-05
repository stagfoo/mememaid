import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mememaid/data/favorite_folders.dart';
import 'package:mememaid/model/sort_plan.dart';
import 'package:mememaid/ui/folder_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('FavoriteFolders', () {
    setUp(() {
      // ignore: invalid_use_of_visible_for_testing_member
      SharedPreferences.setMockInitialValues({});
    });

    test('keeps the order they were added, without duplicates', () async {
      final store = FavoriteFolders();
      await store.add('/a/Reactions');
      await store.add('/b/Cats');
      expect(await store.add('/a/Reactions'), ['/a/Reactions', '/b/Cats']);
      expect(await store.load(), ['/a/Reactions', '/b/Cats']);
    });

    test('removes one', () async {
      final store = FavoriteFolders();
      await store.add('/a/Reactions');
      await store.add('/b/Cats');
      expect(await store.remove('/a/Reactions'), ['/b/Cats']);
    });

    test('stops at the cap', () async {
      final store = FavoriteFolders();
      for (var i = 0; i < FavoriteFolders.max; i++) {
        await store.add('/f/$i');
      }
      final after = await store.add('/f/one-too-many');
      expect(after.length, FavoriteFolders.max);
      expect(after.contains('/f/one-too-many'), isFalse);
      expect(FavoriteFolders.isFull(after), isTrue);
    });
  });

  group('FolderGrid favourites', () {
    final image = ImageEntry(path: '/root/cat.jpg', modified: DateTime(2026));
    const local = FolderEntry(path: '/root/Dogs');
    const favorite = FolderEntry(path: '/elsewhere/Reactions', imageCount: 9);

    Widget harness({
      List<FolderEntry> favorites = const [favorite],
      required void Function(ImageEntry, FolderEntry) onDrop,
    }) {
      return MaterialApp(
        home: Scaffold(
          body: Column(
            children: [
              Draggable<ImageEntry>(
                data: image,
                feedback: const SizedBox(width: 60, height: 60),
                child: const SizedBox(
                  width: 60,
                  height: 60,
                  child: Text('drag'),
                ),
              ),
              Expanded(
                child: FolderGrid(
                  folders: const [local],
                  favorites: favorites,
                  rootName: 'root',
                  plan: const SortPlan(),
                  onDrop: onDrop,
                  onOpen: (_) {},
                  onAssignFocused: null,
                  onCreate: () {},
                ),
              ),
            ],
          ),
        ),
      );
    }

    testWidgets('shows favourites under their own heading', (tester) async {
      await tester.pumpWidget(harness(onDrop: (_, _) {}));
      expect(find.text('Favourites'), findsOneWidget);
      expect(find.text('In root'), findsOneWidget);
      expect(find.text('Reactions'), findsOneWidget);
      expect(find.text('Dogs'), findsOneWidget);
      expect(
        tester.getTopLeft(find.text('Reactions')).dy,
        lessThan(tester.getTopLeft(find.text('Dogs')).dy),
      );
    });

    testWidgets('no headings without favourites', (tester) async {
      await tester.pumpWidget(harness(favorites: const [], onDrop: (_, _) {}));
      expect(find.text('Favourites'), findsNothing);
      expect(find.text('In root'), findsNothing);
    });

    testWidgets('a favourite outside the folder takes a drop', (tester) async {
      FolderEntry? dropped;
      await tester.pumpWidget(harness(onDrop: (_, f) => dropped = f));
      final gesture = await tester.startGesture(
        tester.getCenter(find.text('drag')),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await gesture.moveTo(tester.getCenter(find.text('Reactions')));
      await tester.pump();
      await gesture.up();
      await tester.pumpAndSettle();
      expect(dropped?.path, '/elsewhere/Reactions');
    });
  });
}
