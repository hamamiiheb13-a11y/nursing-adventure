import 'package:flutter_test/flutter_test.dart';
import 'package:nursing_adventure/models/gastro_quest_content.dart';
import 'package:nursing_adventure/models/gastro_question.dart';
import 'package:nursing_adventure/models/gastro_world.dart';
import 'package:nursing_adventure/models/game_progress.dart';

void main() {
  group('Gastro Quest Rebuilt Content (8 Verbatim PDF QCMs & 9 Pedagogical Infos)', () {
    test('Contains 8 required PDF QCMs, 9 Info modules, zero deleted questions, and zero boss/bacteria names', () {
      expect(gastroQuestQuestions.length, 8);
      expect(gastroQuestInfoCards.length, 9);
      expect(GastroWorld.worlds.length, 7);

      // Required Category B QCM IDs: Q2, Q3, Q5, Q7, Q12, Q16, Q27, Q30
      final qIds = gastroQuestQuestions.map((q) => q.id).toSet();
      expect(qIds, equals({2, 3, 5, 7, 12, 16, 27, 30}));

      // Category A Deleted IDs: Q1, Q6, Q8, Q20, Q22, Q33 must NEVER appear
      expect(deletedPdfQuestionNumbers, equals({1, 6, 8, 20, 22, 33}));
      for (final deletedId in deletedPdfQuestionNumbers) {
        expect(qIds.contains(deletedId), false);
        expect(findGastroQuestQuestionById(deletedId), isNull);
        for (final info in gastroQuestInfoCards) {
          expect(info.sourceQuestionNumbers.contains(deletedId), false);
        }
      }

      // Ambiguity resolved cleanly: Q16 appears ONLY once as a QCM, not inside Info Q14+Q15
      final nutritionInfo = gastroQuestInfoCards.firstWhere((c) => c.id == 'info_q14_q15');
      expect(nutritionInfo.sourceQuestionNumbers, equals([14, 15]));
      expect(nutritionInfo.sourceQuestionNumbers.contains(16), false);

      // All 7 Worlds contain zero boss or bacteria names
      const forbiddenNames = [
        'helicobacter',
        'colossus',
        'behemoth',
        'hydra',
        'chromosoma',
        'auto-immuno',
        'alpha-cure',
        'boss',
        'bactér',
      ];
      for (int i = 0; i < 7; i++) {
        final w = GastroWorld.worlds[i];
        expect(w.id, i + 1);
        expect(w.organZone.isNotEmpty, true);
        expect(w.acquiredSkills.isNotEmpty, true);
        final combined = '${w.name} ${w.subtitle} ${w.description} ${w.bossName} ${w.bossDescription}'.toLowerCase();
        for (final forbidden in forbiddenNames) {
          expect(combined.contains(forbidden), false, reason: 'World ${w.id} leaked $forbidden');
        }
      }

      // Legacy Hospital Services / Endoscopy question list remains strictly untouched
      expect(allGastroQuestions.length, 27);
    });

    test('Every rebuilt QCM & Info card has valid verbatim options, explanations, and stage mapping', () {
      for (final q in gastroQuestQuestions) {
        expect(q.questionText.isNotEmpty, true);
        expect(q.options.length, greaterThanOrEqualTo(3));
        expect(q.correctOptionIndex, inInclusiveRange(0, q.options.length - 1));
        expect(q.explanation.isNotEmpty, true);
        expect(q.anatomicalTheme.isNotEmpty, true);
        expect(q.ficheTitle.isNotEmpty, true);
        expect(q.fichePoints.isNotEmpty, true);
        expect(q.worldId, inInclusiveRange(1, 7));
        for (final opt in q.options) {
          expect(opt.isNotEmpty, true);
        }
      }

      for (final info in gastroQuestInfoCards) {
        expect(info.title.isNotEmpty, true);
        expect(info.structuredPoints.isNotEmpty, true);
        expect(info.keyTakeaway.isNotEmpty, true);
        expect(info.stageId, inInclusiveRange(1, 7));
      }
    });

    test('Schema v2 migration resets stale v1 1..27 question history while preserving audio & profile', () {
      final legacyV1Json = {
        'playerId': 'legacy-nurse',
        'playerName': 'Amine',
        'currentStage': 3,
        'totalScore': 1400,
        'totalXP': 500,
        'musicEnabled': false,
        'sfxEnabled': true,
        'questionsAnswered': {'1': true, '6': false, '8': true},
        'revisionQueue': [6, 20],
        'masteredQuestions': [1, 8, 22],
      };
      final migrated = GameProgress.fromJson(legacyV1Json);
      expect(migrated.schemaVersion, GameProgress.currentSchemaVersion);
      expect(migrated.playerId, 'legacy-nurse');
      expect(migrated.playerName, 'Amine');
      expect(migrated.musicEnabled, false);
      expect(migrated.questionsAnswered, isEmpty);
      expect(migrated.revisionQueue, isEmpty);
      expect(migrated.masteredQuestions, isEmpty);
      expect(migrated.currentStage, 1);
    });
  });

  group('GameProgress Logic & Persistence', () {
    test('Initial progress starts at Stage 1 unlocked', () {
      final progress = GameProgress();
      expect(progress.currentStage, 1);
      expect(progress.isWorldUnlocked(1), true);
      expect(progress.isWorldUnlocked(2), false);
      expect(progress.completedCount, 0);
      expect(progress.totalXP, 0);
    });

    test('Completing Stage 1 unlocks Stage 2 and updates stats', () {
      final progress = GameProgress();
      progress.answerQuestion(27, true);
      progress.markInfoViewed('info_28_25_26');
      progress.completeStage(1, 3, 500);

      expect(progress.isWorldCompleted(1), true);
      expect(progress.currentStage, 2);
      expect(progress.isWorldUnlocked(2), true);
      expect(progress.isWorldUnlocked(3), false);
      expect(progress.viewedInfoIds.contains('info_28_25_26'), true);
      expect(progress.totalXP, 410); // 50 QCM + 60 Info + 3*100 stage
      expect(progress.getStars(1), 3);
      expect(progress.correctCount, 1);
    });

    test('Incorrect answer adds question to revision queue', () {
      final progress = GameProgress();
      progress.answerQuestion(1, false);

      expect(progress.revisionQueue.contains(1), true);
      expect(progress.masteredQuestions.contains(1), false);
      expect(progress.questionsInRevisionCount, 1);

      // Answering correctly later removes it from revision and masters it
      progress.answerQuestion(1, true);
      expect(progress.revisionQueue.contains(1), false);
      expect(progress.masteredQuestions.contains(1), true);
    });

    test('Serialization and deserialization preserve full state', () {
      final progress = GameProgress();
      progress.answerQuestion(1, true, selectedOptionIndex: 0);
      progress.answerQuestion(2, false, selectedOptionIndex: 1);
      progress.completeStage(1, 3, 1000);

      final jsonString = progress.serialize();
      final restored = GameProgress.deserialize(jsonString);

      expect(restored.currentStage, 2);
      expect(restored.completedCount, 1);
      expect(restored.getStars(1), 3);
      expect(restored.userAnswers[1], 0);
      expect(restored.userAnswers[2], 1);
      expect(restored.questionsAnswered[1], true);
      expect(restored.questionsAnswered[2], false);
      expect(restored.revisionQueue.contains(2), true);
    });

    test('Completing all 7 stages unlocks final state', () {
      final progress = GameProgress();
      for (int i = 1; i <= 7; i++) {
        progress.completeStage(i, 3, 1000);
      }
      expect(progress.completedCount, 7);
      for (int i = 1; i <= 7; i++) {
        expect(progress.isWorldCompleted(i), true);
      }
    });
  });
}
