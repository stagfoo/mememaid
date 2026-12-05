import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mememaid/model/sort_plan.dart';
import 'package:mememaid/ui/filmstrip.dart';

/// Filing an image should bring the next unfiled one to the centre, skipping
/// any already queued, and leave the strip alone when nothing is left after it.
void main() {
  final images = [
    for (final n in ['a', 'b', 'c', 'd'])
      ImageEntry(path: '/root/$n.jpg', modified: DateTime(2026)),
  ];

  Future<(GlobalKey<FilmstripState>, List<ImageEntry?>)> pump(
    WidgetTester tester,
    SortPlan plan,
  ) async {
    final key = GlobalKey<FilmstripState>();
    final focused = <ImageEntry?>[];
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SizedBox(
            height: 300,
            child: Filmstrip(
              key: key,
              images: images,
              plan: plan,
              folderLabels: const {'/root/Memes': 'Memes'},
              onUnassign: (_) {},
              onDragStarted: () {},
              onDragEnded: () {},
              onFocusedChanged: focused.add,
            ),
          ),
        ),
      ),
    );
    await tester.pump();
    return (key, focused);
  }

  testWidgets('moves to the next unfiled image, skipping filed ones', (
    tester,
  ) async {
    final plan = const SortPlan()
        .assign('/root/a.jpg', '/root/Memes')
        .assign('/root/b.jpg', '/root/Memes');
    final (key, focused) = await pump(tester, plan);
    expect(focused.last, images[0]);

    key.currentState!.advanceFrom(images[0]);
    await tester.pumpAndSettle();
    expect(focused.last?.path, images[2].path, reason: focused.map((f) => f?.path).join(","));
  });

  testWidgets('stays put when everything after is filed', (tester) async {
    final plan = const SortPlan().assign('/root/d.jpg', '/root/Memes');
    final (key, focused) = await pump(tester, plan);

    key.currentState!.advanceFrom(images[3]);
    await tester.pumpAndSettle();
    expect(focused.last, images[0]);
  });
}
