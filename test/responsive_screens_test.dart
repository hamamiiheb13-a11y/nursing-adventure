import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

      // Select the correct option, validate, inspect centered Comprendre la réponse window
      final q12CorrectOpt = find.textContaining(q12.options[q12.correctOptionIndex]);
      await tester.ensureVisible(q12CorrectOpt);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(q12CorrectOpt);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Valider ma réponse'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
      expect(find.text('Comprendre la réponse'), findsOneWidget);
      expect(find.text('Bonne réponse'), findsOneWidget);
      expect(find.text('RÉPONSE EXACTE'), findsOneWidget);
      expect(find.text('EXPLICATION SCIENTIFIQUE'), findsOneWidget);
      expect(find.textContaining(q12.explanation, findRichText: true), findsOneWidget);
      expect(find.textContaining('POURQUOI LES AUTRES CHOIX NE CONVIENNENT PAS'), findsOneWidget);

      // Button MUST be disabled during the mandatory 15s countdown — clicking/Enter/Space must NOT close!
      final continueBtn1 = tester.widget<ElevatedButton>(
        find.byKey(const ValueKey('explanation_continue_button')),
      );
      expect(continueBtn1.onPressed, isNull);
      await tester.tap(find.byKey(const ValueKey('explanation_continue_button')), warnIfMissed: false);
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.sendKeyEvent(LogicalKeyboardKey.space);
      await tester.pump(const Duration(seconds: 5));
      expect(validatedIdx, isNull);

      // Complete remaining 10s + smooth 260ms exit -> auto-resumes gameplay!
      await tester.pump(const Duration(milliseconds: 10500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
      expect(validatedIdx, q12.correctOptionIndex);
      expect(validatedCorrect, true);

      // Verify wrong answer shows Réponse incorrecte + Votre choix + exact answer + auto-continues after 15s
      validatedIdx = null;
      validatedCorrect = null;
      final wrongIdx = (q12.correctOptionIndex + 1) % q12.options.length;
      await pumpAtSize(
        tester,
        const Size(740, 340),
        Scaffold(
          body: CheckpointQuestionDialog(
            key: const ValueKey('q12_wrong_mob'),
            question: q12,
            checkpointIndex: 2,
            onAnswerValidated: (idx, isCorrect) {
              validatedIdx = idx;
              validatedCorrect = isCorrect;
            },
          ),
        ),
      );
      final q12WrongOpt = find.textContaining(q12.options[wrongIdx]);
      await tester.ensureVisible(q12WrongOpt);
      await tester.pump(const Duration(milliseconds: 60));
      await tester.tap(q12WrongOpt);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.tap(find.text('Valider ma réponse'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 700));
      expect(tester.takeException(), isNull);
      expect(find.text('Comprendre la réponse'), findsOneWidget);
      expect(find.text('Réponse incorrecte'), findsOneWidget);
      expect(find.text('VOTRE CHOIX'), findsOneWidget);
      expect(find.text('RÉPONSE EXACTE'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 15500));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 350));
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

    testWidgets('All 9 Info Cards lock continue button for full 15s, ignore clicks/keys, pause accurately, and auto-dismiss', (tester) async {
      for (final info in gastroQuestInfoCards) {
        bool continued = false;
        await pumpAtSize(
          tester,
          const Size(1280, 720),
          Scaffold(
            body: PedagogicalInfoOverlay(
              key: ValueKey('desk_${info.id}'),
              info: info,
              encounterIndex: 1,
              onContinue: () => continued = true,
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: 'Desktop overflow on ${info.id}');
        expect(find.text(info.keyTakeaway), findsOneWidget);

        await pumpAtSize(
          tester,
          const Size(740, 340),
          Scaffold(
            body: PedagogicalInfoOverlay(
              key: ValueKey('mob_${info.id}'),
              info: info,
              encounterIndex: 1,
              onContinue: () => continued = true,
            ),
          ),
        );
        expect(tester.takeException(), isNull, reason: 'Mobile landscape overflow on ${info.id}');
        expect(find.text(info.keyTakeaway), findsOneWidget);

        // Wait for entrance animation (580ms) -> button MUST be strictly disabled!
        await tester.pump(const Duration(milliseconds: 650));
        final btn = tester.widget<ElevatedButton>(
          find.byKey(const ValueKey('info_continue_button')),
        );
        expect(btn.onPressed, isNull, reason: 'Info ${info.id} button must be disabled during 15s lock');
        await tester.tap(find.byKey(const ValueKey('info_continue_button')), warnIfMissed: false);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);

        // At 14.5s post-animation -> MUST still be open!
        await tester.pump(const Duration(milliseconds: 14500));
        await tester.tap(find.byKey(const ValueKey('info_continue_button')), warnIfMissed: false);
        await tester.pump(const Duration(milliseconds: 100));
        expect(continued, false, reason: 'Info ${info.id} closed early before 15s elapsed');

        // Remaining ~0.4s + 280ms reverse exit animation -> MUST auto-dismiss cleanly!
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(continued, true, reason: 'Info ${info.id} did not auto-dismiss after 15s');
      }

      // Pause/resume countdown via lifecycle inactive/resumed
      bool lifecycleContinued = false;
      await pumpAtSize(
        tester,
        const Size(1280, 720),
        Scaffold(
          body: PedagogicalInfoOverlay(
            key: const ValueKey('lifecycle_pause_test'),
            info: gastroQuestInfoCards.first,
            encounterIndex: 1,
            onContinue: () => lifecycleContinued = true,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 650));
      await tester.pump(const Duration(seconds: 5));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 15));
      expect(lifecycleContinued, false, reason: 'Info countdown must pause when tab/app is inactive');
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 9));
      expect(lifecycleContinued, false, reason: 'Info countdown resumed from wrong remaining time');
      await tester.pump(const Duration(milliseconds: 1600));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));
      expect(lifecycleContinued, true, reason: 'Info countdown should finish after remaining 10s');
    });

    testWidgets('All 8 QCM explanations render brightly with zero overflow, lock button for full 15s, and auto-dismiss', (tester) async {
      for (final q in gastroQuestQuestions) {
        bool validatedCalled = false;
        await pumpAtSize(
          tester,
          const Size(1280, 720),
          Scaffold(
            body: CheckpointQuestionDialog(
              key: ValueKey('exp_desk_${q.id}'),
              question: q,
              checkpointIndex: 1,
              onAnswerValidated: (_, _) => validatedCalled = true,
            ),
          ),
        );
        final targetOpt1 = find.textContaining(q.options[q.correctOptionIndex]);
        await tester.ensureVisible(targetOpt1);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tap(targetOpt1);
        await tester.pump(const Duration(milliseconds: 120));
        await tester.tap(find.text('Valider ma réponse'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull, reason: 'Desktop explanation overflow on Q${q.id}');
        expect(find.text('Comprendre la réponse'), findsOneWidget);
        expect(find.textContaining(q.explanation, findRichText: true), findsOneWidget);

        // Button MUST be strictly disabled during full 15s countdown
        final btn = tester.widget<ElevatedButton>(
          find.byKey(const ValueKey('explanation_continue_button')),
        );
        expect(btn.onPressed, isNull, reason: 'Q${q.id} button must be disabled during 15s lock');
        await tester.tap(find.byKey(const ValueKey('explanation_continue_button')), warnIfMissed: false);
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.sendKeyEvent(LogicalKeyboardKey.space);

        // Wait 14.5 seconds -> MUST still be open!
        await tester.pump(const Duration(milliseconds: 14500));
        await tester.pump(const Duration(milliseconds: 100));
        expect(validatedCalled, false, reason: 'Q${q.id} explanation closed early');

        // After remaining ~0.4s + 260ms exit animation -> MUST auto-dismiss cleanly!
        await tester.pump(const Duration(milliseconds: 600));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 350));
        expect(validatedCalled, true, reason: 'Q${q.id} explanation did not auto-dismiss after 15s');

        // Verify mobile landscape (740x340) zero overflow on explanation
        bool mobCalled = false;
        await pumpAtSize(
          tester,
          const Size(740, 340),
          Scaffold(
            body: CheckpointQuestionDialog(
              key: ValueKey('exp_mob_${q.id}'),
              question: q,
              checkpointIndex: 2,
              onAnswerValidated: (_, _) => mobCalled = true,
            ),
          ),
        );
        final targetOptDesk = find.textContaining(q.options[q.correctOptionIndex]);
        await tester.ensureVisible(targetOptDesk);
        await tester.pump(const Duration(milliseconds: 60));
        await tester.tap(targetOptDesk);
        await tester.pump(const Duration(milliseconds: 120));
        await tester.tap(find.text('Valider ma réponse'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 700));
        expect(tester.takeException(), isNull, reason: 'Mobile landscape explanation overflow on Q${q.id}');
        expect(mobCalled, false);
      }
    });

    testWidgets('HowToPlay does not auto-advance and PauseScreen exposes working inline audio controls', (tester) async {
      await pumpAtSize(tester, const Size(1280, 720), const CapsuleWarriorsHowToPlayScreen());
      expect(find.text('ÉTAPE 1 / 6'), findsOneWidget);
      await tester.pump(const Duration(seconds: 12));
      expect(find.text('ÉTAPE 1 / 6'), findsOneWidget);

      final progress = GameProgress();
      await pumpAtSize(
        tester,
        const Size(740, 340),
        Scaffold(
          body: CapsuleWarriorsPauseScreen(
            stageId: 2,
            score: 850,
            progress: progress,
            onResume: () {},
            onRestart: () {},
            onQuit: () {},
          ),
        ),
      );
      expect(tester.takeException(), isNull);
      await tester.tap(find.byKey(const Key('pause_music_toggle')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(progress.musicEnabled, false);
      await tester.tap(find.byKey(const Key('pause_sfx_toggle')));
      await tester.pump(const Duration(milliseconds: 120));
      expect(progress.sfxEnabled, false);
    });
  });
}
