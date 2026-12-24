import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:nursing_adventure/arcade/checkpoint_question_dialog.dart';
import 'package:nursing_adventure/arcade/pedagogical_info_overlay.dart';
import 'package:nursing_adventure/models/game_progress.dart';
import 'package:nursing_adventure/models/gastro_quest_content.dart';
import 'package:nursing_adventure/models/gastro_world.dart';
import 'package:nursing_adventure/screens/capsule_warriors_briefing_screen.dart';
import 'package:nursing_adventure/screens/capsule_warriors_final_screen.dart';
import 'package:nursing_adventure/screens/capsule_warriors_how_to_play_screen.dart';
import 'package:nursing_adventure/screens/capsule_warriors_pause_screen.dart';
import 'package:nursing_adventure/screens/capsule_warriors_review_screen.dart';
import 'package:nursing_adventure/screens/capsule_warriors_settings_screen.dart';
import 'package:nursing_adventure/screens/capsule_warriors_stage_victory_screen.dart';
import 'package:nursing_adventure/screens/capsule_warriors_world_select_screen.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  Future<void> pumpAtSize(
    WidgetTester tester,
    Size size,
    Widget child,
  ) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(MaterialApp(home: child));
    await tester.pump(const Duration(milliseconds: 250));
  }

  group('Responsive Mobile Portrait & Landscape Screens (Zero Overflow & Rebuilt MICI Content)', () {
    testWidgets('WorldSelectScreen renders cleanly in portrait & landscape with 8 QCM & 9 Infos', (tester) async {
      final progress = GameProgress();
      await pumpAtSize(tester, const Size(360, 780), CapsuleWarriorsWorldSelectScreen(progress: progress));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('8 QCM'), findsWidgets);
      expect(find.textContaining('9 INFOS'), findsWidgets);
      expect(find.textContaining('33'), findsNothing);

      await pumpAtSize(tester, const Size(740, 340), CapsuleWarriorsWorldSelectScreen(progress: progress));
      expect(tester.takeException(), isNull);
    });

    testWidgets('BriefingScreen renders cleanly in portrait & landscape', (tester) async {
      final progress = GameProgress();
      final world2 = GastroWorld.getWorldForLevel(2);
      await pumpAtSize(
        tester,
        const Size(360, 780),
        CapsuleWarriorsBriefingScreen(world: world2, stageId: 2, progress: progress),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('COMMENCER LA MISSION'), findsOneWidget);
      expect(find.text('APERÇU DU PROCHAIN ENVIRONNEMENT'), findsOneWidget);

      await pumpAtSize(
        tester,
        const Size(740, 340),
        CapsuleWarriorsBriefingScreen(world: world2, stageId: 2, progress: progress),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('APERÇU DU PROCHAIN ENVIRONNEMENT'), findsOneWidget);
    });

    testWidgets('CheckpointQuestionDialog fits 5 PDF options cleanly on short mobile landscape', (tester) async {
      final q12 = findGastroQuestQuestionById(12)!; // 5 options (A..E)
      expect(q12.options.length, 5);

      int? validatedIdx;
      bool? validatedCorrect;

      await pumpAtSize(
        tester,
        const Size(740, 340),
        Scaffold(
          body: CheckpointQuestionDialog(
            question: q12,
            checkpointIndex: 1,
            onAnswerValidated: (idx, isCorrect) {
              validatedIdx = idx;
              validatedCorrect = isCorrect;
            },
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('90s'), findsOneWidget);
      for (final opt in q12.options) {
        expect(find.textContaining(opt), findsOneWidget);
      }

      // Verify generous 90s comfort timer never locks out or closes when elapsing past 0s
      await tester.pump(const Duration(seconds: 92));
      expect(find.text('Temps libre'), findsOneWidget);
      expect(find.text('Valider ma réponse'), findsOneWidget);

      // Select the correct option, validate, inspect centered Comprendre la réponse window, then continue
      await tester.tap(find.textContaining(q12.options[q12.correctOptionIndex]));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Valider ma réponse'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      expect(find.text('Comprendre la réponse'), findsOneWidget);
      expect(find.text('Bonne réponse'), findsOneWidget);
      expect(find.text('RÉPONSE EXACTE'), findsOneWidget);
      expect(find.text('EXPLICATION SCIENTIFIQUE'), findsOneWidget);
      expect(find.textContaining(q12.explanation), findsOneWidget);
      expect(find.textContaining('POURQUOI LES AUTRES CHOIX NE CONVIENNENT PAS'), findsOneWidget);
      expect(find.text('Poursuivre la mission'), findsOneWidget);

      await tester.tap(find.text('Poursuivre la mission'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(validatedIdx, q12.correctOptionIndex);
      expect(validatedCorrect, true);

      // Verify wrong answer shows Réponse incorrecte + exact answer + continues cleanly (never blocks)
      final wrongIdx = (q12.correctOptionIndex + 1) % q12.options.length;
      await pumpAtSize(
        tester,
        const Size(740, 340),
        Scaffold(
          body: CheckpointQuestionDialog(
            question: q12,
            checkpointIndex: 2,
            onAnswerValidated: (idx, isCorrect) {
              validatedIdx = idx;
              validatedCorrect = isCorrect;
            },
          ),
        ),
      );
      await tester.tap(find.textContaining(q12.options[wrongIdx]));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Valider ma réponse'));
      await tester.pump(const Duration(milliseconds: 350));
      expect(tester.takeException(), isNull);
      expect(find.text('Comprendre la réponse'), findsOneWidget);
      expect(find.text('Réponse incorrecte'), findsOneWidget);
      expect(find.text('RÉPONSE EXACTE'), findsOneWidget);
      await tester.tap(find.text('Poursuivre la mission'));
      await tester.pump(const Duration(milliseconds: 100));
      expect(validatedIdx, wrongIdx);
      expect(validatedCorrect, false);
    });

    testWidgets('SettingsScreen exposes independent Music & SFX switches and persists flags', (tester) async {
      final progress = GameProgress();
      await pumpAtSize(tester, const Size(400, 820), CapsuleWarriorsSettingsScreen(progress: progress));
      expect(tester.takeException(), isNull);

      final musicSwitch = find.byKey(const Key('music_toggle_switch'));
      final sfxSwitch = find.byKey(const Key('sfx_toggle_switch'));
      expect(musicSwitch, findsOneWidget);
      expect(sfxSwitch, findsOneWidget);

      await tester.tap(musicSwitch);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.textContaining('MUSIQUE BIO-GASTRIQUE : DÉSACTIVÉE'), findsOneWidget);
      expect(find.textContaining('EFFETS SONORES & TIRS : DÉSACTIVÉS'), findsNothing);
      expect(progress.musicEnabled, false);
      expect(progress.sfxEnabled, true);

      await tester.tap(sfxSwitch);
      await tester.pump(const Duration(milliseconds: 150));
      expect(find.textContaining('EFFETS SONORES & TIRS : DÉSACTIVÉS'), findsOneWidget);
      expect(progress.sfxEnabled, false);
    });

    testWidgets('Review, Final, Settings, Pause, Victory & Tutorial fit portrait & landscape cleanly', (tester) async {
      final progress = GameProgress();

      await pumpAtSize(tester, const Size(360, 780), CapsuleWarriorsReviewScreen(progress: progress));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('33'), findsNothing);

      await pumpAtSize(tester, const Size(360, 780), CapsuleWarriorsFinalScreen(progress: progress));
      expect(tester.takeException(), isNull);
      expect(find.textContaining('/ 8'), findsWidgets);
      expect(find.textContaining('33'), findsNothing);

      final sampleInfo = gastroQuestInfoCards.first;
      bool infoContinued = false;
      await pumpAtSize(
        tester,
        const Size(740, 340),
        Scaffold(
          body: PedagogicalInfoOverlay(
            info: sampleInfo,
            encounterIndex: 1,
            onContinue: () => infoContinued = true,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.text('SAVOIR MÉDICAL • À APPRENDRE'), findsOneWidget);
      expect(find.text(sampleInfo.title), findsOneWidget);
      await pumpAtSize(
        tester,
        const Size(360, 780),
        Scaffold(
          body: PedagogicalInfoOverlay(
            info: sampleInfo,
            encounterIndex: 1,
            onContinue: () => infoContinued = true,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(infoContinued, false);

      await pumpAtSize(tester, const Size(360, 780), CapsuleWarriorsSettingsScreen(progress: progress));
      expect(tester.takeException(), isNull);

      await pumpAtSize(tester, const Size(740, 340), CapsuleWarriorsSettingsScreen(progress: progress));
      expect(tester.takeException(), isNull);

      await pumpAtSize(tester, const Size(360, 780), const CapsuleWarriorsHowToPlayScreen());
      expect(tester.takeException(), isNull);

      await pumpAtSize(
        tester,
        const Size(740, 340),
        Scaffold(
          body: CapsuleWarriorsPauseScreen(
            stageId: 1,
            score: 1200,
            onResume: () {},
            onRestart: () {},
            onQuit: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);

      await pumpAtSize(
        tester,
        const Size(360, 780),
        Scaffold(
          body: CapsuleWarriorsStageVictoryScreen(
            stageId: 1,
            score: 2400,
            starsOverride: 3,
            questionsCorrect: 4,
            questionsTotal: 4,
            onNextStage: () {},
            onReplay: () {},
            onStageMap: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      expect(find.textContaining('Helicobacter'), findsNothing);
      expect(find.textContaining('Secteur stabilisé'), findsOneWidget);
      expect(find.textContaining('ERREURS'), findsOneWidget);
      expect(find.textContaining('COMPÉTENCES CLINIQUES ACQUISES'), findsOneWidget);

      await pumpAtSize(
        tester,
        const Size(740, 340),
        Scaffold(
          body: CapsuleWarriorsStageVictoryScreen(
            stageId: 1,
            score: 2400,
            starsOverride: 2,
            questionsCorrect: 3,
            questionsTotal: 4,
            onNextStage: () {},
            onReplay: () {},
            onStageMap: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });
}
