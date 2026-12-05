import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mememaid/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'harness.dart';

/// Copies tool/screenshots/library (made-up memes) somewhere scratch and
/// returns it: Memes is the folder being sorted, Stickers a favourite.
String library() {
  final root = Directory.systemTemp.createTempSync('mememaid');
  for (final f in Directory(
    'tool/screenshots/library',
  ).listSync(recursive: true)) {
    final rel = f.path.substring('tool/screenshots/library/'.length);
    if (f is Directory) {
      Directory('${root.path}/$rel').createSync(recursive: true);
    }
    if (f is File && !rel.endsWith('.keep')) {
      File('${root.path}/$rel').parent.createSync(recursive: true);
      f.copySync('${root.path}/$rel');
    }
  }
  return root.path;
}

/// Lets real file IO started from initState finish.
Future<void> settle(WidgetTester tester) async {
  // Each await in the scan needs a real IO turn and then a pump.
  for (var i = 0; i < 200; i++) {
    await tester.runAsync(
      () => Future.delayed(const Duration(milliseconds: 10)),
    );
    await tester.pump(const Duration(milliseconds: 20));
    if (i > 20 && find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      break;
    }
  }
  await loadImages(tester);
}

void main() {
  setUpAll(loadFonts);

  Future<void> run(WidgetTester tester, String name, Size size) async {
    phone(tester, logical: size);
    final root = library();
    // ignore: invalid_use_of_visible_for_testing_member
    SharedPreferences.setMockInitialValues({
      'recent_roots': ['$root/Memes'],
      'favorite_folders': ['$root/Stickers', '$root/Memes/reactions'],
    });
    // permission_handler: every permission reads as granted (1).
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(
          const MethodChannel('flutter.baseflow.com/permissions/methods'),
          (call) async => call.method == 'checkPermissionStatus' ? 1 : null,
        );
    await tester.pumpWidget(const MememaidApp());
    await settle(tester);
    await shoot(tester, name);
    await finish(tester);
  }

  testWidgets('phone', (tester) => run(tester, 'home', const Size(412, 915)));
  testWidgets(
    'tablet',
    (tester) => run(tester, 'tablet', const Size(800, 1280)),
  );
  testWidgets(
    'tablet landscape',
    (tester) => run(tester, 'tablet-landscape', const Size(1280, 800)),
  );
}
