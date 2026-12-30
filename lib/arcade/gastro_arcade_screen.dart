import 'dart:math' as math;
import 'dart:ui';
import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/scheduler.dart';
import 'package:google_fonts/google_fonts.dart';

import '../models/game_progress.dart';
import '../services/storage_service.dart';
import '../theme/capsule_theme.dart';
import '../widgets/rotation_warning_overlay.dart';
import 'arcade_game_controller.dart';
import 'arcade_game_painter.dart';
import 'arcade_hud_overlay.dart';
import 'checkpoint_question_dialog.dart';
import 'pedagogical_info_overlay.dart';
import '../screens/capsule_warriors_pause_screen.dart';
import '../screens/capsule_warriors_revision_stage_screen.dart';
import '../screens/capsule_warriors_stage_victory_screen.dart';
import '../screens/capsule_warriors_briefing_screen.dart';
import '../screens/capsule_warriors_final_screen.dart';

class GastroArcadeScreen extends StatefulWidget {
  final int stageId;
  final int? level;
  final int? revisionNumber;
  final bool isBonusRevisionChallenge;
  final GameProgress? progress;

  const GastroArcadeScreen({
    super.key,
    int? stageId,
    this.level,
    this.revisionNumber,
    this.isBonusRevisionChallenge = false,
    this.progress,
  }) : stageId = stageId ?? level ?? 1;

  @override
  State<GastroArcadeScreen> createState() => _GastroArcadeScreenState();
}

class _GastroArcadeScreenState extends State<GastroArcadeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final ArcadeGameController _controller;
  late final Ticker _ticker;
  Duration _lastElapsed = Duration.zero;
  bool _showStageTransitionBanner = true;
  bool _overlayReadingPaused = false;

  final FocusNode _focusNode = FocusNode();
  Offset? _mousePosition;
  final Set<LogicalKeyboardKey> _pressedKeys = {};

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);

    final progress = widget.progress ?? StorageService().currentProgress;

    _controller = ArcadeGameController(
      level: widget.stageId,
      progress: progress,
      revisionNumber: widget.revisionNumber,
      isBonusRevisionChallenge: widget.isBonusRevisionChallenge,
    );

    _ticker = createTicker(_onTick);
    _controller.addListener(_syncTickerState);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _controller.start();
      _syncTickerState();
      _focusNode.requestFocus();
      Future.delayed(const Duration(milliseconds: 1400), () {
        if (mounted) {
          setState(() => _showStageTransitionBanner = false);
        }
      });
    });
  }

  void _syncTickerState() {
    if (!mounted) return;
    final shouldTick = _controller.state == GameState.playing ||
        _controller.state == GameState.bossIntro ||
        _controller.state == GameState.bossFight ||
        _controller.state == GameState.bossDefeatAnim;
    if (shouldTick && !_ticker.isActive) {
      _lastElapsed = Duration.zero;
      _ticker.start();
    } else if (!shouldTick && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      _pressedKeys.clear();
      _controller.setShooting(false);
      _controller.clearPointerTarget();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.removeListener(_syncTickerState);
    _ticker.dispose();
    _controller.audio.stopBgm();
    _controller.dispose();
    _focusNode.dispose();

    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);

    super.dispose();
  }

  void _onTick(Duration elapsed) {
    if (_lastElapsed == Duration.zero) {
      _lastElapsed = elapsed;
      return;
    }
    final dt = ((elapsed - _lastElapsed).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _lastElapsed = elapsed;
    _controller.update(dt);
  }

  void _handleKeyEvent(KeyEvent event) {
    final bool isGameplayActive = _controller.state == GameState.playing ||
        _controller.state == GameState.bossFight ||
        _controller.state == GameState.bossIntro;

    if (event is KeyDownEvent &&
        (event.logicalKey == LogicalKeyboardKey.escape ||
            event.logicalKey == LogicalKeyboardKey.keyP)) {
      if (isGameplayActive) {
        _controller.pause();
      } else if (_controller.state == GameState.paused) {
        _controller.resume();
      } else if (_controller.state == GameState.checkpoint ||
          _controller.state == GameState.info) {
        setState(() => _overlayReadingPaused = !_overlayReadingPaused);
      }
      return;
    }

    if (!isGameplayActive) {
      // Ne laisse aucune touche de tir ou de déplacement interférer avec les écrans éducatifs
      if (event is KeyUpEvent) {
        _pressedKeys.remove(event.logicalKey);
        if (event.logicalKey == LogicalKeyboardKey.space) {
          _controller.setShooting(false);
        }
      }
      return;
    }

    if (event is KeyDownEvent) {
      _pressedKeys.add(event.logicalKey);
    } else if (event is KeyUpEvent) {
      _pressedKeys.remove(event.logicalKey);
    }

    if (event.logicalKey == LogicalKeyboardKey.space) {
      if (event is KeyDownEvent) {
        _controller.setShooting(true, _mousePosition);
      } else if (event is KeyUpEvent) {
        _controller.setShooting(false);
      }
    }

    if ((event.logicalKey == LogicalKeyboardKey.keyQ ||
            event.logicalKey == LogicalKeyboardKey.keyF) &&
        event is KeyDownEvent) {
      _controller.triggerSpecialSkill();
    }

    if ((event.logicalKey == LogicalKeyboardKey.keyE ||
            event.logicalKey == LogicalKeyboardKey.shiftLeft ||
            event.logicalKey == LogicalKeyboardKey.shiftRight) &&
        event is KeyDownEvent) {
      _controller.activateShield();
    }

    final bool isUp = _pressedKeys.contains(LogicalKeyboardKey.keyW) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowUp);
    final bool isDown = _pressedKeys.contains(LogicalKeyboardKey.keyS) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowDown);
    final bool isLeft = _pressedKeys.contains(LogicalKeyboardKey.keyA) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowLeft);
    final bool isRight = _pressedKeys.contains(LogicalKeyboardKey.keyD) ||
        _pressedKeys.contains(LogicalKeyboardKey.arrowRight);

    _controller.updateKeyboardDirection(isUp, isDown, isLeft, isRight);
  }

  void _saveAndExit() {
    _controller.audio.stopBgm();
    StorageService().saveProgress(_controller.progress);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bool isDesktopWide = media.size.width > 960 &&
        (!kIsWeb || defaultTargetPlatform == TargetPlatform.windows || defaultTargetPlatform == TargetPlatform.macOS || defaultTargetPlatform == TargetPlatform.linux || media.size.width > 1100);
    final bool isTouchLayout = media.size.width < 920 || media.size.height < 520;

    return RotationWarningWrapper(
      child: Scaffold(
        backgroundColor: CapsuleColors.deepOcean,
        body: KeyboardListener(
          focusNode: _focusNode,
          autofocus: true,
          onKeyEvent: _handleKeyEvent,
          child: Center(
            child: Container(
              constraints: isDesktopWide
                  ? const BoxConstraints(maxWidth: 1280, maxHeight: 780)
                  : const BoxConstraints.expand(),
              decoration: isDesktopWide
                  ? BoxDecoration(
                      border: Border.symmetric(
                        vertical: BorderSide(color: CapsuleColors.cardBorder, width: 1.5),
                      ),
                    )
                  : null,
              child: Stack(
                children: [
                  // 1. Live 2D Canvas isolated in RepaintBoundary + Manual Mouse Cursor & Canvas Touch Steering
                  Positioned.fill(
                    child: MouseRegion(
                      onHover: (event) {
                        _mousePosition = event.localPosition;
                        if (_controller.state == GameState.playing ||
                            _controller.state == GameState.bossFight ||
                            _controller.state == GameState.bossIntro) {
                          _controller.setPointerTargetScreen(event.localPosition);
                        }
                      },
                      onExit: (_) {
                        _controller.clearPointerTarget();
                      },
                      child: Listener(
                        onPointerDown: (event) {
                          _mousePosition = event.localPosition;
                          if (event.kind == PointerDeviceKind.touch ||
                              event.kind == PointerDeviceKind.stylus) {
                            if (_controller.state == GameState.playing ||
                                _controller.state == GameState.bossFight ||
                                _controller.state == GameState.bossIntro) {
                              _controller.setPointerTargetScreen(event.localPosition);
                            }
                          } else if (event.kind == PointerDeviceKind.mouse &&
                              (_controller.state == GameState.playing ||
                                  _controller.state == GameState.bossFight)) {
                            _controller.setPointerTargetScreen(event.localPosition);
                            _controller.setShooting(true, _mousePosition);
                          }
                        },
                        onPointerMove: (event) {
                          _mousePosition = event.localPosition;
                          if (_controller.state == GameState.playing ||
                              _controller.state == GameState.bossFight ||
                              _controller.state == GameState.bossIntro) {
                            _controller.setPointerTargetScreen(event.localPosition);
                          }
                        },
                        onPointerUp: (event) {
                          if (event.kind == PointerDeviceKind.mouse) {
                            _controller.setShooting(false);
                          } else {
                            _controller.clearPointerTarget();
                          }
                        },
                        onPointerCancel: (event) {
                          if (event.kind == PointerDeviceKind.mouse) {
                            _controller.setShooting(false);
                          } else {
                            _controller.clearPointerTarget();
                          }
                        },
                        child: RepaintBoundary(
                          child: ClipRect(
                            child: CustomPaint(
                              painter: ArcadeGamePainter(controller: _controller),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 2. Reactive HUD & Interactive Overlays (only rebuild when needed)
                  Positioned.fill(
                    child: RepaintBoundary(
                      child: AnimatedBuilder(
                        animation: _controller,
                        builder: (context, _) {
                          return Stack(
                            children: [
                              // Clean Responsive HUD Overlay
                              Positioned.fill(
                                child: ArcadeHudOverlay(
                                  controller: _controller,
                                  isMobileTouch: isTouchLayout,
                                  onPause: _controller.pause,
                                  onResume: _controller.resume,
                                  onExitToMap: _saveAndExit,
                                  onTutorialComplete: () {
                                    _controller.progress.hasSeenTutorial = true;
                                    StorageService().saveProgress(_controller.progress);
                                  },
                                ),
                              ),

                              // 3. Educational Question Dialog (QCM Checkpoints)
                              if (_controller.state == GameState.checkpoint &&
                                  _controller.activeCheckpoint?.question != null)
                                Positioned.fill(
                                  child: CheckpointQuestionDialog(
                                    question: _controller.activeCheckpoint!.question!,
                                    checkpointIndex: _controller.activeCheckpoint!.index,
                                    isRevisionMode: _controller.activeCheckpoint!.isRevision,
                                    totalQuestionsInStage: _controller.qcmCheckpoints.length,
                                    playerHearts: _controller.player.hearts,
                                    playerMaxHearts: _controller.player.maxHearts,
                                    damageMultiplier: _controller.player.knowledgeDamageMultiplier,
                                    isPaused: _overlayReadingPaused,
                                    onAnswerValidated: (selectedIdx, isCorrect) {
                                      _overlayReadingPaused = false;
                                      _pressedKeys.clear();
                                      _controller.setShooting(false);
                                      _controller.clearPointerTarget();
                                      _controller.answerCheckpoint(
                                        selectedOptionIndex: selectedIdx,
                                        isCorrect: isCorrect,
                                      );
                                      StorageService().saveProgress(_controller.progress);
                                      _focusNode.requestFocus();
                                    },
                                  ),
                                ),

                              // 3B. Integrated Pedagogical Information Sequence (Non-QCM learning cards)
                              if (_controller.state == GameState.info &&
                                  _controller.activeInfoCard != null)
                                Positioned.fill(
                                  child: PedagogicalInfoOverlay(
                                    info: _controller.activeInfoCard!,
                                    encounterIndex: _controller.activeInfoCheckpoint?.index ?? 1,
                                    isPaused: _overlayReadingPaused,
                                    onContinue: () {
                                      _overlayReadingPaused = false;
                                      _pressedKeys.clear();
                                      _controller.setShooting(false);
                                      _controller.clearPointerTarget();
                                      _controller.completeInfoCard();
                                      StorageService().saveProgress(_controller.progress);
                                      _focusNode.requestFocus();
                                    },
                                  ),
                                ),

                              // 4. Stage Victory Overlay (with real Star, Weapon & Post-Stage-7 Revision)
                              if (_controller.state == GameState.victory)
                                Positioned.fill(
                                  child: CapsuleWarriorsStageVictoryScreen(
                                    stageId: _controller.level,
                                    revisionNumber: _controller.revisionNumber,
                                    isBonusRevisionChallenge:
                                        _controller.isBonusRevisionChallenge,
                                    score: _controller.score,
                                    starsOverride: _controller.lastStarsEarned,
                                    questionsCorrect: _controller.qcmCheckpoints.isNotEmpty
                                        ? _controller.correctAnswersInStage
                                        : _controller.infoCheckpoints.length,
                                    questionsTotal: _controller.qcmCheckpoints.isNotEmpty
                                        ? _controller.qcmCheckpoints.length
                                        : math.max(1, _controller.infoCheckpoints.length),
                                    deaths: _controller.revivesCount,
                                    collectibles: _controller.crystalsCollected,
                                    secondsElapsed: _controller.gameTime.toInt(),
                                    unlockedWeapon: _controller.newlyUnlockedWeapon ??
                                        _controller.world.unlockedWeaponName,
                                    onNextStage: () {
                                      StorageService().saveProgress(_controller.progress);
                                      if (_controller.revisionNumber != null) {
                                        Navigator.of(context).pushReplacement(
                                          buildCapsuleRoute(
                                            CapsuleWarriorsFinalScreen(
                                              progress: _controller.progress,
                                            ),
                                          ),
                                        );
                                      } else if (_controller.level >= 7) {
                                        Navigator.of(context).pushReplacement(
                                          buildCapsuleRoute(
                                            CapsuleWarriorsRevisionStageScreen(
                                              revisionNumber: 1,
                                              progress: _controller.progress,
                                            ),
                                          ),
                                        );
                                      } else {
                                        Navigator.of(context).pushReplacement(
                                          buildCapsuleRoute(
                                            CapsuleWarriorsBriefingScreen(
                                              stageId: _controller.level + 1,
                                              progress: _controller.progress,
                                            ),
                                          ),
                                        );
                                      }
                                    },
                                    onViewDiploma: _controller.level >= 7
                                        ? () {
                                            StorageService()
                                                .saveProgress(_controller.progress);
                                            Navigator.of(context).pushReplacement(
                                              buildCapsuleRoute(
                                                CapsuleWarriorsFinalScreen(
                                                  progress: _controller.progress,
                                                ),
                                              ),
                                            );
                                          }
                                        : null,
                                    onReplay: () {
                                      Navigator.of(context).pushReplacement(
                                        buildCapsuleRoute(
                                          GastroArcadeScreen(
                                            stageId: _controller.level,
                                            revisionNumber: _controller.revisionNumber,
                                            isBonusRevisionChallenge:
                                                _controller.isBonusRevisionChallenge,
                                            progress: _controller.progress,
                                          ),
                                        ),
                                      );
                                    },
                                    onStageMap: _saveAndExit,
                                  ),
                                ),

                              // 5. Clean Pause Screen
                              if (_controller.state == GameState.paused)
                                Positioned.fill(
                                  child: CapsuleWarriorsPauseScreen(
                                    score: _controller.score,
                                    stageId: _controller.level,
                                    progress: _controller.progress,
                                    onResume: () {
                                      _controller.resume();
                                      _focusNode.requestFocus();
                                    },
                                    onRestart: () {
                                      _controller.audio.stopBgm();
                                      Navigator.of(context).pushReplacement(
                                        buildCapsuleRoute(
                                          GastroArcadeScreen(
                                            stageId: _controller.level,
                                            revisionNumber: _controller.revisionNumber,
                                            isBonusRevisionChallenge:
                                                _controller.isBonusRevisionChallenge,
                                            progress: _controller.progress,
                                          ),
                                        ),
                                      );
                                    },
                                    onQuit: _saveAndExit,
                                  ),
                                ),
                            ],
                          );
                        },
                      ),
                    ),
                  ),
                  // 3. Smooth Short Animated Stage Intro Transition Banner
                  Positioned.fill(
                    child: IgnorePointer(
                      child: AnimatedOpacity(
                        opacity: _showStageTransitionBanner ? 1.0 : 0.0,
                        duration: const Duration(milliseconds: 450),
                        curve: Curves.easeOutCubic,
                        child: Container(
                          color: CapsuleColors.deepOcean.withValues(alpha: 0.42),
                          alignment: Alignment.center,
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 16),
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [Color(0xFF0E4974), Color(0xFF146582)],
                              ),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: _controller.world.primaryColor,
                                width: 2.0,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color: _controller.world.primaryColor.withValues(alpha: 0.35),
                                  blurRadius: 24,
                                ),
                              ],
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  _controller.isRevisionStage
                                      ? 'STAGE SPÉCIAL DE RÉVISION'
                                      : 'STAGE ${_controller.level} • ${_controller.world.name}',
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.orbitron(
                                    color: Colors.white,
                                    fontSize: math.min(18.0, media.size.width * 0.032).clamp(13.0, 18.0).toDouble(),
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 1.2,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  _controller.world.organZone,
                                  textAlign: TextAlign.center,
                                  style: GoogleFonts.plusJakartaSans(
                                    color: const Color(0xFF5EEAD4),
                                    fontSize: 13,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
