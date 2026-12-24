// Renders the main screens to PNG files in docs/screens, with the real
// Roboto font and the demo data, so the app can be looked at without a
// phone or an emulator.
//
// Run from the project folder:
//   flutter test tool/screenshots.dart
//
// It writes docs/overview-en.png, -de.png and -dark.png (all screens side
// by side) and the single pictures to docs/screens. It is not part of
// `flutter test`: it compares nothing and always writes the files again.
// The wheel lands by chance, so that picture changes from run to run.
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:outing_picker/app/app.dart';
import 'package:outing_picker/domain/quiz.dart';
import 'package:outing_picker/l10n/app_strings.dart';

import '../test/fakes.dart';

const _size = Size(390, 844);
const _folder = 'docs/screens';
final _shot = GlobalKey();

/// The answers of the person the demo was first made for.
const _answers = {
  'interest': ['games_tech', 'sport_action'],
  'dealbreaker': ['museums'],
  'energy': ['full_power'],
  'novelty': ['surprise_me'],
  'crowds': ['dont_mind'],
  'company': ['partner'],
  'food': ['special_places'],
  'transport': ['public_transport'],
};

Future<void> _loadFonts() async {
  final root = Platform.environment['FLUTTER_ROOT'];
  if (root == null) {
    fail('FLUTTER_ROOT is not set. Run this with "flutter test".');
  }
  final fonts = '$root/bin/cache/artifacts/material_fonts';
  Future<ByteData> read(String name) async =>
      ByteData.sublistView(await File('$fonts/$name').readAsBytes());
  final roboto = FontLoader('Roboto');
  for (final weight in ['Regular', 'Medium', 'Bold', 'Black']) {
    roboto.addFont(read('Roboto-$weight.ttf'));
  }
  await roboto.load();
  final icons = FontLoader('MaterialIcons')
    ..addFont(read('MaterialIcons-Regular.otf'));
  await icons.load();
}

/// The pictures of the walk that is running, for the overview.
final _taken = <ui.Image>[];

Future<void> _writePng(ui.Image image, String path) async {
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

Future<void> _save(WidgetTester tester, String name) async {
  await tester.pumpAndSettle();
  final boundary = tester.renderObject<RenderRepaintBoundary>(
    find.byKey(_shot),
  );
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 2);
    await _writePng(image, '$_folder/$name.png');
    _taken.add(image);
  });
}

/// Puts all pictures of one walk side by side in `docs/overview-<name>.png`.
Future<void> _saveOverview(WidgetTester tester, String name) async {
  const columns = 5;
  const gap = 16.0;
  final rows = (_taken.length / columns).ceil();
  final width = columns * _size.width + (columns + 1) * gap;
  final height = rows * _size.height + (rows + 1) * gap;
  await tester.runAsync(() async {
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder)
      ..drawRect(
        Rect.fromLTWH(0, 0, width, height),
        Paint()..color = const Color(0xFF8A8480),
      );
    for (final (index, image) in _taken.indexed) {
      final cell = Rect.fromLTWH(
        gap + (index % columns) * (_size.width + gap),
        gap + (index ~/ columns) * (_size.height + gap),
        _size.width,
        _size.height,
      );
      canvas.drawImageRect(
        image,
        Rect.fromLTWH(0, 0, image.width.toDouble(), image.height.toDouble()),
        cell,
        Paint()..filterQuality = FilterQuality.high,
      );
    }
    final picture = recorder.endRecording();
    final overview = await picture.toImage(width.round(), height.round());
    await _writePng(overview, 'docs/overview-$name.png');
    overview.dispose();
    picture.dispose();
    for (final image in _taken) {
      image.dispose();
    }
    _taken.clear();
  });
}

void main() {
  setUpAll(_loadFonts);

  for (final language in supportedLanguageCodes) {
    testWidgets('screens in $language', (tester) async {
      // Real shadows instead of the outlines tests draw by default.
      debugDisableShadows = false;
      try {
        await _walk(tester, language, name: language);
      } finally {
        debugDisableShadows = true;
      }
    });
  }

  testWidgets('screens in the dark theme', (tester) async {
    debugDisableShadows = false;
    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);
    try {
      await _walk(tester, 'en', name: 'dark');
    } finally {
      debugDisableShadows = true;
    }
  });
}

/// Walks through the app in [language] and saves each screen as
/// `<name>-<number>-<screen>.png`.
Future<void> _walk(
  WidgetTester tester,
  String language, {
  required String name,
}) async {
  final s = stringsFor(language);
  final test = TestServices();
  tester.view.physicalSize = _size * 2;
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
  tester.platformDispatcher.localesTestValue = [Locale(language)];
  addTearDown(tester.platformDispatcher.clearLocalesTestValue);
  await tester.pumpWidget(
    RepaintBoundary(
      key: _shot,
      child: OutingPickerApp(services: test.services),
    ),
  );
  await _save(tester, '$name-1-welcome');

  await tester.tap(byKey('welcome-start'));
  await tester.pumpAndSettle();
  for (final question in quizQuestions) {
    final answers = _answers[question.id]!;
    if (question.multi) {
      for (final answer in answers) {
        await tapVisible(tester, byKey('option-${question.id}-$answer'));
      }
      if (question == quizQuestions.first) {
        await scrollToTop(tester);
        await _save(tester, '$name-2-quiz');
      }
      await tester.tap(byKey('quiz-continue'));
      await tester.pumpAndSettle();
    } else {
      await tapVisible(
        tester,
        byKey('option-${question.id}-${answers.single}'),
      );
    }
  }

  await tapVisible(tester, find.text(s.money(200)));
  await scrollToTop(tester);
  await _save(tester, '$name-3-request');

  await tester.tap(byKey('submit-request'));
  await tester.pumpAndSettle();
  await _save(tester, '$name-4-picks');

  await tapVisible(tester, byKey('spin-offer'));
  await tester.tap(byKey('wheel-spin'));
  await tester.pumpAndSettle();
  await scrollTo(tester, byKey('wheel-again'));
  await _save(tester, '$name-5-wheel');

  await tapVisible(tester, byKey('wheel-choose'));
  await _save(tester, '$name-6-plan');
  await scrollTo(tester, byKey('plan-share'));
  await _save(tester, '$name-7-plan-budget');

  await tapVisible(tester, byKey('demo-day-jump'));
  await _save(tester, '$name-8-day-after');

  await tester.tap(byKey('open-checkin'));
  await tester.pumpAndSettle();
  await tester.tap(byKey('went-yes'));
  await tester.pumpAndSettle();
  await tester.tap(byKey('star-5'));
  await _save(tester, '$name-9-checkin');

  await tester.tap(byKey('checkin-save'));
  await tester.pumpAndSettle();
  await tapVisible(tester, find.text(s.checkinNext));
  await tester.tap(byKey('open-profile'));
  await _save(tester, '$name-10-profile');
  await _saveOverview(tester, name);
}
