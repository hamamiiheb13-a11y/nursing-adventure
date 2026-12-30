import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../audio/audio_service.dart';
import '../models/gastro_question.dart';
import '../theme/capsule_theme.dart';

class CheckpointQuestionDialog extends StatefulWidget {
  final GastroQuestion question;
  final int checkpointIndex;
  final bool isRevisionMode;
  final int? totalQuestionsInStage;
  final int playerHearts;
  final int playerMaxHearts;
  final double damageMultiplier;
  final bool isPaused;
  final Function(int selectedOptionIndex, bool isCorrect) onAnswerValidated;

  const CheckpointQuestionDialog({
    super.key,
    required this.question,
    required this.checkpointIndex,
    this.isRevisionMode = false,
    this.totalQuestionsInStage,
    this.playerHearts = 3,
    this.playerMaxHearts = 3,
    this.damageMultiplier = 1.0,
    this.isPaused = false,
    required this.onAnswerValidated,
  });

  @override
  State<CheckpointQuestionDialog> createState() =>
      _CheckpointQuestionDialogState();
}

class _CheckpointQuestionDialogState extends State<CheckpointQuestionDialog>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const int _comfortSecondsTotal = 90;
  static const int _autoDismissTotalMs = 15000;

  int? _selectedIndex;
  bool _isValidated = false;
  bool _canContinue = false;
  bool _exiting = false;
  bool _countdownStarted = false;
  bool _isLifecycleResumed = true;
  bool _userPausedCountdown = false;
  int _explanationRemainingMs = _autoDismissTotalMs;
  Timer? _dismissGuardTimer;
  Timer? _autoDismissTimer;
  int _secondsRemaining = _comfortSecondsTotal;
  Timer? _comfortTimer;

  bool get _isCountdownPaused =>
      !_isLifecycleResumed || widget.isPaused || _userPausedCountdown;

  late final AnimationController _enterController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  late final AnimationController _explanationEnterController;
  late final AnimationController _celebrationController;

  final AudioService _audio = AudioService();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 440),
      reverseDuration: const Duration(milliseconds: 260),
    );
    _scaleAnim = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOutBack),
    );
    _fadeAnim = CurvedAnimation(parent: _enterController, curve: Curves.easeOutCubic);
    _enterController.forward();

    _explanationEnterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 660),
    );
    _explanationEnterController.addStatusListener(_onExplanationEnterStatus);

    _celebrationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2200),
    );

    _startComfortTimer();
  }

  void _onExplanationEnterStatus(AnimationStatus status) {
    if (status == AnimationStatus.completed &&
        _isValidated &&
        !_countdownStarted &&
        !_exiting) {
      _startExplanationCountdown();
    }
  }

  void _startExplanationCountdown() {
    if (_countdownStarted || _exiting || !mounted || !_isValidated) return;
    _countdownStarted = true;
    _explanationRemainingMs = _autoDismissTotalMs;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || !_isValidated || _exiting) {
        timer.cancel();
        return;
      }
      if (_isCountdownPaused) return;
      final next = (_explanationRemainingMs - 100).clamp(0, _autoDismissTotalMs);
      if (next == 0) {
        timer.cancel();
        setState(() => _explanationRemainingMs = 0);
        _onContinue(autoDismiss: true);
      } else {
        setState(() => _explanationRemainingMs = next);
      }
    });
    setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_isLifecycleResumed != resumed && mounted) {
      setState(() => _isLifecycleResumed = resumed);
    }
  }

  void _startComfortTimer() {
    _comfortTimer?.cancel();
    _secondsRemaining = _comfortSecondsTotal;
    _comfortTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted || _isValidated) {
        timer.cancel();
        return;
      }
      if (_secondsRemaining > 0) {
        setState(() => _secondsRemaining--);
      } else {
        timer.cancel();
      }
    });
  }

  @override
  void didUpdateWidget(covariant CheckpointQuestionDialog oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.question.id != widget.question.id ||
        oldWidget.checkpointIndex != widget.checkpointIndex) {
      _dismissGuardTimer?.cancel();
      _autoDismissTimer?.cancel();
      _selectedIndex = null;
      _isValidated = false;
      _canContinue = false;
      _exiting = false;
      _countdownStarted = false;
      _userPausedCountdown = false;
      _explanationRemainingMs = _autoDismissTotalMs;
      _explanationEnterController.reset();
      _celebrationController.reset();
      _enterController.forward(from: 0.0);
      _startComfortTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _comfortTimer?.cancel();
    _dismissGuardTimer?.cancel();
    _autoDismissTimer?.cancel();
    _explanationEnterController.removeStatusListener(_onExplanationEnterStatus);
    _enterController.dispose();
    _explanationEnterController.dispose();
    _celebrationController.dispose();
    super.dispose();
  }

  void _onValidate() {
    if (_selectedIndex == null || _isValidated) return;
    _comfortTimer?.cancel();
    _dismissGuardTimer?.cancel();
    _autoDismissTimer?.cancel();
    final bool isCorrect = _selectedIndex == widget.question.correctOptionIndex;
    if (isCorrect) {
      _audio.playCorrect();
      _celebrationController.repeat();
    } else {
      _audio.playWrong();
    }
    _audio.playExplanationOpen();

    setState(() {
      _isValidated = true;
      _canContinue = false;
      _exiting = false;
      _countdownStarted = false;
      _userPausedCountdown = false;
      _explanationRemainingMs = _autoDismissTotalMs;
    });
    _explanationEnterController.forward(from: 0.0);
    _dismissGuardTimer = Timer(const Duration(milliseconds: 280), () {
      if (mounted) {
        _canContinue = true;
      }
    });
  }

  void _selectOptionByKey(int index) {
    if (_isValidated || index < 0 || index >= widget.question.options.length) return;
    _audio.playOptionSelect();
    setState(() => _selectedIndex = index);
  }

  Future<void> _onContinue({bool autoDismiss = false}) async {
    if (_selectedIndex == null || _exiting || (!autoDismiss && !_canContinue)) return;
    _exiting = true;
    _autoDismissTimer?.cancel();
    if (!autoDismiss) {
      _audio.playClick();
    }
    await _enterController.reverse();
    if (mounted) {
      final bool isCorrect = _selectedIndex == widget.question.correctOptionIndex;
      widget.onAnswerValidated(_selectedIndex!, isCorrect);
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = widget.question;
    final bool isCorrect =
        _isValidated && _selectedIndex == q.correctOptionIndex;
    final media = MediaQuery.of(context);
    final bool isLandscape =
        media.size.width > media.size.height && media.size.width > 560;
    final bool isCompact = media.size.height < 440;
    final bool isVeryCompactH = media.size.height < 365;

    final Color frameBorder = _isValidated
        ? (isCorrect ? CapsuleColors.mintGreen : CapsuleColors.coral)
        : (widget.isRevisionMode ? CapsuleColors.gold : CapsuleColors.cyanGlow);

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.digit1): () => _selectOptionByKey(0),
        const SingleActivator(LogicalKeyboardKey.digit2): () => _selectOptionByKey(1),
        const SingleActivator(LogicalKeyboardKey.digit3): () => _selectOptionByKey(2),
        const SingleActivator(LogicalKeyboardKey.digit4): () => _selectOptionByKey(3),
        const SingleActivator(LogicalKeyboardKey.digit5): () => _selectOptionByKey(4),
        const SingleActivator(LogicalKeyboardKey.enter): () {
          if (_isValidated) {
            _onContinue();
          } else {
            _onValidate();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 4.0, sigmaY: 4.0),
            child: Container(
              color: CapsuleColors.deepOcean.withValues(alpha: 0.62),
              child: SafeArea(
                child: Center(
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    child: Container(
                      width: _isValidated
                          ? (isLandscape
                              ? math.min(
                                  media.size.width * (isVeryCompactH ? 0.98 : 0.96),
                                  1240,
                                )
                              : math.min(media.size.width * 0.96, 620))
                          : (isLandscape
                              ? math.min(
                                  media.size.width * (isVeryCompactH ? 0.98 : 0.96),
                                  1080,
                                )
                              : math.min(media.size.width * 0.96, 600)),
                      height: (_isValidated && isLandscape)
                          ? math.min(
                              media.size.height * (isVeryCompactH ? 0.985 : 0.95),
                              740,
                            )
                          : null,
                      constraints: BoxConstraints(
                        maxHeight: _isValidated
                            ? media.size.height * (isVeryCompactH ? 0.99 : 0.96)
                            : (isLandscape
                                ? math.min(media.size.height * 0.94, 620)
                                : media.size.height * 0.93),
                      ),
                      margin: EdgeInsets.symmetric(
                        horizontal: isCompact ? 8 : 16,
                        vertical: isVeryCompactH ? 1 : (isCompact ? 4 : 10),
                      ),
                      decoration: BoxDecoration(
                        // Palette océanique lumineuse et reposante intégrée au jeu
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: widget.isRevisionMode
                              ? const [
                                  Color(0xFF15578D),
                                  Color(0xFF1E6FA8),
                                  Color(0xFF134B7A),
                                ]
                              : const [
                                  CapsuleColors.eduSurfaceTop,
                                  CapsuleColors.eduSurfaceMid,
                                  CapsuleColors.eduSurfaceBot,
                                ],
                        ),
                        borderRadius: BorderRadius.circular(isCompact ? 20 : 26),
                        border: Border.all(color: frameBorder, width: 2.2),
                        boxShadow: [
                          BoxShadow(
                            color: frameBorder.withValues(alpha: 0.34),
                            blurRadius: 28,
                            spreadRadius: 1,
                          ),
                          BoxShadow(
                            color: const Color(0xFF062542).withValues(alpha: 0.45),
                            blurRadius: 24,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(21),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 280),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeIn,
                    transitionBuilder: (child, anim) => FadeTransition(
                      opacity: anim,
                      child: ScaleTransition(
                        scale: Tween<double>(begin: 0.97, end: 1.0).animate(anim),
                        child: child,
                      ),
                    ),
                    child: _isValidated
                        ? _buildCentralExplanationWindow(
                            q,
                            isCorrect,
                            isLandscape,
                            isCompact,
                          )
                        : _buildQuestionSelectionView(
                            q,
                            isLandscape,
                            isCompact,
                          ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
    ),
    ),
    );
  }

  // ===========================================================================
  // PHASE A : QUESTION INTÉGRÉE AU JEU (OCÉAN LUMINEUX + TEMPS CONFORTABLE)
  // ===========================================================================
  Widget _buildQuestionSelectionView(
    GastroQuestion q,
    bool isLandscape,
    bool isCompact,
  ) {
    final topHeaderBar = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 14 : 20,
        vertical: isCompact ? 7 : 11,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0B365C), CapsuleColors.oceanSurface],
        ),
        border: Border(
          bottom: BorderSide(
            color: CapsuleColors.cyanGlow.withValues(alpha: 0.35),
          ),
        ),
      ),
      child: _buildQuestionHeader(q, isCompact),
    );

    final questionPanel = Container(
      padding: EdgeInsets.all(isCompact ? 13 : 18),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF175E96),
            Color(0xFF134B7A),
          ],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: CapsuleColors.cyanGlow.withValues(alpha: 0.48),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: CapsuleColors.cyanGlow.withValues(alpha: 0.12),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 4.5,
                height: 18,
                decoration: BoxDecoration(
                  color: CapsuleColors.cyanGlow,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'QUESTION CLINIQUE',
                style: GoogleFonts.plusJakartaSans(
                  color: CapsuleColors.cyanGlow,
                  fontSize: isCompact ? 10.5 : 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.85,
                ),
              ),
            ],
          ),
          SizedBox(height: isCompact ? 8 : 11),
          _staggerOption(
            0,
            Text(
              q.questionText,
              style: GoogleFonts.plusJakartaSans(
                color: CapsuleColors.textWhite,
                fontSize: isCompact ? 16.2 : 20.0,
                fontWeight: FontWeight.w800,
                height: 1.38,
              ),
            ),
          ),
        ],
      ),
    );

    final validateBtn = _GastroActionButton(
      label: 'Valider ma réponse',
      icon: Icons.check_circle_rounded,
      height: isCompact ? 38 : 52,
      onPressed: _selectedIndex != null ? _onValidate : null,
    );

    if (isLandscape) {
      return Column(
        key: const ValueKey('question_phase_landscape'),
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          topHeaderBar,
          Expanded(
            child: Padding(
              padding: EdgeInsets.all(isCompact ? 8 : 18),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Gauche (44%) : Grande carte question lisible
                    Expanded(
                      flex: 44,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(
                            child: _OwnedScrollPane(
                              key: ValueKey('q_${q.id}_${widget.checkpointIndex}'),
                              showScrollbar: false,
                              child: questionPanel,
                            ),
                          ),
                          SizedBox(height: isCompact ? 5 : 8),
                          Row(
                            children: [
                              const Icon(
                                Icons.touch_app_rounded,
                                color: CapsuleColors.cyanGlow,
                                size: 16,
                              ),
                              const SizedBox(width: 6),
                              Expanded(
                                child: Text(
                                  'Choisissez une proposition puis validez.',
                                  style: GoogleFonts.inter(
                                    color: CapsuleColors.textSubtle,
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                  SizedBox(width: isCompact ? 10 : 18),

                  // Droite (56%) : Belles cartes de réponses + Valider en bas
                  Expanded(
                    flex: 56,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Expanded(
                          child: _OwnedScrollPane(
                            key: ValueKey('opt_${q.id}_${widget.checkpointIndex}'),
                            showScrollbar: q.options.length > 4,
                            padding: const EdgeInsets.only(right: 4),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: List.generate(
                                q.options.length,
                                (index) => _staggerOption(
                                  index,
                                  _InteractiveOptionCard(
                                    letter: String.fromCharCode(65 + index),
                                    text: q.options[index],
                                    isSelected: _selectedIndex == index,
                                    isCompact: isCompact,
                                    onTap: () {
                                      _audio.playOptionSelect();
                                      setState(() => _selectedIndex = index);
                                    },
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                        SizedBox(height: isCompact ? 5 : 12),
                        validateBtn,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    // Portrait Layout (téléphone vertical)
    return Column(
      key: const ValueKey('question_phase_portrait'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        topHeaderBar,
        Flexible(
          child: _OwnedScrollPane(
            key: ValueKey('q_port_${q.id}_${widget.checkpointIndex}'),
            showScrollbar: false,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                questionPanel,
                const SizedBox(height: 14),
                ...List.generate(
                  q.options.length,
                  (index) => _staggerOption(
                    index,
                    _InteractiveOptionCard(
                      letter: String.fromCharCode(65 + index),
                      text: q.options[index],
                      isSelected: _selectedIndex == index,
                      isCompact: false,
                      onTap: () {
                        _audio.playOptionSelect();
                        setState(() => _selectedIndex = index);
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
          child: validateBtn,
        ),
      ],
    );
  }

  // ===========================================================================
  // PHASE B : GRANDE FENÊTRE CENTRALE « COMPRENDRE LA RÉPONSE »
  // ===========================================================================
  Widget _buildCentralExplanationWindow(
    GastroQuestion q,
    bool isCorrect,
    bool isLandscape,
    bool isCompact,
  ) {
    final Color resultColor =
        isCorrect ? CapsuleColors.mintGreen : CapsuleColors.coral;
    final String resultLabel =
        isCorrect ? 'Bonne réponse' : 'Réponse incorrecte';
    final String bonusLabel = isCorrect
        ? '+100 XP • +30% Puissance d\'arme'
        : '+35 XP • Progression conservée';
    final media = MediaQuery.of(context);
    final bool isVeryCompactH = media.size.height < 365;
    final bool isWide = media.size.width >= 760;

    // En-tête lumineux avec titre clair « Comprendre la réponse » + badge pause + célébration
    final headerBanner = Stack(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompact ? 12 : 22,
            vertical: isVeryCompactH ? 2 : (isCompact ? 8 : 13),
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isCorrect
                  ? const [Color(0xFF0F8578), Color(0xFF14B88A)]
                  : const [Color(0xFF145E96), CapsuleColors.oceanSurface],
            ),
            border: Border(
              bottom: BorderSide(
                color: resultColor.withValues(alpha: 0.50),
              ),
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(isVeryCompactH ? 5 : 8),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  isCorrect ? Icons.celebration_rounded : Icons.menu_book_rounded,
                  color: Colors.white,
                  size: isVeryCompactH ? 16 : 20,
                ),
              ),
              const SizedBox(width: 11),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Comprendre la réponse',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: isVeryCompactH ? 14.2 : (isCompact ? 15.5 : 19.0),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      'Q${q.originalNumber} • ${q.anatomicalTheme}',
                      overflow: TextOverflow.visible,
                      style: GoogleFonts.inter(
                        color: Colors.white.withValues(alpha: 0.92),
                        fontSize: isVeryCompactH ? 9.8 : (isCompact ? 10.6 : 12.0),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              if (isWide) ...[
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.pause_circle_rounded, color: Colors.white, size: 14),
                      const SizedBox(width: 5),
                      Text(
                        'JEU EN PAUSE',
                        style: GoogleFonts.plusJakartaSans(
                          color: Colors.white,
                          fontSize: 9.8,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
              ],
              Container(
                padding: EdgeInsets.symmetric(
                  horizontal: isVeryCompactH ? 9 : 12,
                  vertical: isVeryCompactH ? 4 : 6,
                ),
                decoration: BoxDecoration(
                  color: CapsuleColors.deepOcean,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: resultColor, width: 1.4),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      isCorrect
                          ? Icons.check_circle_rounded
                          : Icons.info_rounded,
                      color: resultColor,
                      size: isVeryCompactH ? 14 : 17,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      resultLabel,
                      style: GoogleFonts.plusJakartaSans(
                        color: resultColor,
                        fontSize: isVeryCompactH ? 10.4 : (isCompact ? 11.4 : 12.6),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (isCorrect)
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _celebrationController,
                builder: (context, _) => CustomPaint(
                  painter: _HeaderRewardSparklePainter(
                    t: _celebrationController.value,
                  ),
                ),
              ),
            ),
          ),
      ],
    );

    final String chosenText = (_selectedIndex != null &&
            _selectedIndex! >= 0 &&
            _selectedIndex! < q.options.length)
        ? q.options[_selectedIndex!]
        : '';

    final exactAnswerBox = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isVeryCompactH ? 8 : (isCompact ? 11 : 14),
        vertical: isVeryCompactH ? 3 : (isCompact ? 8 : 11),
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0D645B), Color(0xFF0F766E)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CapsuleColors.mintGreen, width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!isCorrect && chosenText.isNotEmpty) ...[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.close_rounded,
                  color: Color(0xFFFDA4AF),
                  size: 13,
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    'Votre choix : $chosenText',
                    style: GoogleFonts.inter(
                      color: const Color(0xFFFFE4E6),
                      fontSize: isVeryCompactH ? 8.6 : (isCompact ? 11.2 : 12.2),
                      fontWeight: FontWeight.w600,
                      height: isVeryCompactH ? 1.08 : 1.24,
                    ),
                  ),
                ),
              ],
            ),
            SizedBox(height: isVeryCompactH ? 1.5 : 6),
          ],
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Padding(
                padding: EdgeInsets.only(top: 1),
                child: Icon(
                  Icons.verified_rounded,
                  color: CapsuleColors.mintGreen,
                  size: 17,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'RÉPONSE EXACTE',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF6EE7B7),
                        fontSize: isVeryCompactH ? 9.2 : 10.2,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 1.5),
                    Text(
                      q.correctOptionText,
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFFECFDF5),
                        fontSize: isVeryCompactH ? 9.2 : (isCompact ? 12.2 : 14.0),
                        fontWeight: FontWeight.w800,
                        height: isVeryCompactH ? 1.08 : 1.26,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final rewardStrip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 10,
        vertical: isVeryCompactH ? 2 : 7,
      ),
      decoration: BoxDecoration(
        color: CapsuleColors.eduCardBg,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: resultColor.withValues(alpha: 0.55),
        ),
      ),
      child: Row(
        children: [
          Icon(
            isCorrect ? Icons.bolt_rounded : Icons.healing_rounded,
            color: resultColor,
            size: isVeryCompactH ? 14 : 17,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              bonusLabel,
              style: GoogleFonts.plusJakartaSans(
                color: CapsuleColors.textWhite,
                fontSize: isVeryCompactH ? 9.8 : (isCompact ? 10.6 : 11.8),
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );

    final diagramCard = _ClinicalMiniDiagram(
      diagramType: q.diagramType,
      accent: resultColor,
      isCompact: isCompact || isVeryCompactH,
      isCelebration: isCorrect,
      tallMode: isLandscape && !isVeryCompactH,
    );

    final scientificExplanationCard = Container(
      padding: EdgeInsets.all(isVeryCompactH ? 5.5 : (isCompact ? 10.5 : 15)),
      decoration: BoxDecoration(
        color: CapsuleColors.eduCardBg,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: CapsuleColors.cyanGlow.withValues(alpha: 0.45),
          width: 1.3,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Icon(
                Icons.science_rounded,
                color: CapsuleColors.cyanGlow,
                size: isVeryCompactH ? 14 : 17,
              ),
              const SizedBox(width: 6),
              Text(
                'EXPLICATION SCIENTIFIQUE',
                style: GoogleFonts.plusJakartaSans(
                  color: CapsuleColors.cyanGlow,
                  fontSize: isVeryCompactH ? 9.2 : 10.6,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          SizedBox(height: isVeryCompactH ? 2 : 7),
          _buildHighlightedMedicalText(
            q.explanation,
            baseStyle: GoogleFonts.inter(
              color: CapsuleColors.textWhite,
              fontSize: isVeryCompactH ? 9.0 : (isCompact ? 12.0 : 14.2),
              fontWeight: FontWeight.w500,
              height: isVeryCompactH ? 1.08 : 1.38,
            ),
          ),
        ],
      ),
    );

    final keyPointsCard = q.fichePoints.isNotEmpty
        ? Container(
            padding: EdgeInsets.all(isVeryCompactH ? 5 : (isCompact ? 10 : 13)),
            decoration: BoxDecoration(
              color: const Color(0xFF0E5E6F),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: CapsuleColors.turquoise.withValues(alpha: 0.55),
                width: 1.3,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.school_rounded,
                      color: CapsuleColors.turquoise,
                      size: isVeryCompactH ? 14 : 16,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'À RETENIR : ${q.ficheTitle.toUpperCase()}',
                        maxLines: 2,
                        overflow: TextOverflow.visible,
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF99F6E4),
                          fontSize: isVeryCompactH ? 9.0 : 10.4,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: isVeryCompactH ? 2 : 6),
                ...q.fichePoints.map(
                  (point) => Padding(
                    padding: EdgeInsets.only(bottom: isVeryCompactH ? 1.0 : 4.5),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.check_circle_outline_rounded,
                          color: CapsuleColors.mintGreen,
                          size: isVeryCompactH ? 11.0 : 14,
                        ),
                        const SizedBox(width: 5),
                        Expanded(
                          child: Text(
                            point,
                            style: GoogleFonts.inter(
                              color: CapsuleColors.textWhite,
                              fontSize: isVeryCompactH ? 8.9 : (isCompact ? 11.0 : 12.9),
                              fontWeight: FontWeight.w600,
                              height: isVeryCompactH ? 1.08 : 1.30,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          )
        : null;

    final whyOthersCard = q.whyOthersWrong.isNotEmpty
        ? Container(
            padding: EdgeInsets.symmetric(
              horizontal: isVeryCompactH ? 8 : 12,
              vertical: isVeryCompactH ? 3 : 10,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF5A4319),
              borderRadius: BorderRadius.circular(13),
              border: Border.all(
                color: CapsuleColors.gold.withValues(alpha: 0.65),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'POURQUOI LES AUTRES CHOIX NE CONVIENNENT PAS',
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFFFDE047),
                    fontSize: isVeryCompactH ? 7.8 : 9.9,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.35,
                  ),
                ),
                SizedBox(height: isVeryCompactH ? 1.5 : 4),
                Text(
                  q.whyOthersWrong,
                  style: GoogleFonts.inter(
                    color: const Color(0xFFFFFBEB),
                    fontSize: isVeryCompactH ? 8.6 : (isCompact ? 10.8 : 12.6),
                    fontWeight: FontWeight.w500,
                    height: isVeryCompactH ? 1.08 : 1.32,
                  ),
                ),
              ],
            ),
          )
        : null;

    final continueButton = _GastroActionButton(
      label: 'Poursuivre la mission',
      icon: Icons.play_arrow_rounded,
      height: isVeryCompactH ? 26 : (isCompact ? 40 : 50),
      onPressed: () => _onContinue(),
    );

    final double expRatio =
        (_explanationRemainingMs / _autoDismissTotalMs).clamp(0.0, 1.0);
    final int expSecondsLeft =
        (_explanationRemainingMs / 1000).ceil().clamp(0, 15);
    final bool expUrgent =
        _countdownStarted && expSecondsLeft <= 4 && !_isCountdownPaused;
    final Color expTimerColor = _isCountdownPaused
        ? const Color(0xFFFDE047)
        : (expUrgent ? const Color(0xFFFBBF24) : CapsuleColors.mintGreen);

    final countdownPill = InkWell(
      key: const ValueKey('explanation_countdown_pill'),
      borderRadius: BorderRadius.circular(11),
      onTap: () {
        _audio.playClick();
        setState(() => _userPausedCountdown = !_userPausedCountdown);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isVeryCompactH ? 6.5 : 9.5,
          vertical: isVeryCompactH ? 2.5 : 6,
        ),
        decoration: BoxDecoration(
          color: expTimerColor.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(color: expTimerColor.withValues(alpha: 0.72)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isCountdownPaused
                  ? Icons.pause_circle_outline_rounded
                  : Icons.timer_outlined,
              color: expTimerColor,
              size: isVeryCompactH ? 13 : 16,
            ),
            const SizedBox(width: 4),
            Text(
              _countdownStarted ? '${expSecondsLeft}s' : '15s',
              style: GoogleFonts.orbitron(
                color: expTimerColor,
                fontSize: isVeryCompactH ? 9.8 : 11.2,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );

    final footerBar = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          height: isVeryCompactH ? 2.5 : 3.5,
          color: const Color(0xFF0A3A5A),
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 110),
            curve: Curves.linear,
            widthFactor: expRatio,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: expUrgent
                      ? const [Color(0xFFFBBF24), Color(0xFFFB7185)]
                      : const [Color(0xFF34D399), Color(0xFF22D3EE)],
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            isCompact ? 10 : 20,
            isVeryCompactH ? 2 : 7,
            isCompact ? 10 : 20,
            isVeryCompactH ? 2 : (isCompact ? 8 : 13),
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF0E4970).withValues(alpha: 0.58),
          ),
          child: Row(
            children: [
              countdownPill,
              const SizedBox(width: 8),
              if (isVeryCompactH) ...[
                Expanded(flex: 42, child: rewardStrip),
                const SizedBox(width: 8),
              ] else if (isWide) ...[
                Expanded(
                  child: Text(
                    _isCountdownPaused
                        ? 'Minuteur en pause — reprenez ou continuez à votre rythme.'
                        : 'Reprise automatique dans ${expSecondsLeft}s • ou cliquez pour continuer.',
                    style: GoogleFonts.inter(
                      color: CapsuleColors.textSubtle,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                flex: isVeryCompactH ? 58 : (isWide ? 0 : 1),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: isWide && !isVeryCompactH ? 250 : 0),
                  child: continueButton,
                ),
              ),
            ],
          ),
        ),
      ],
    );

    return Column(
      key: const ValueKey('explanation_phase'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: isLandscape ? MainAxisSize.max : MainAxisSize.min,
      children: [
        headerBanner,
        if (isLandscape)
          Expanded(
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 10 : 18,
                vertical: isVeryCompactH ? 2 : (isCompact ? 8 : 14),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Colonne Gauche : Réponse exacte + Schéma (si espace suffisant) + Analyse des distracteurs + Récompense
                  Expanded(
                    flex: isVeryCompactH ? 38 : 40,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _staggerExplanationCard(0, exactAnswerBox),
                        if (!isVeryCompactH) ...[
                          SizedBox(height: isCompact ? 6 : 10),
                          Expanded(
                            child: _staggerExplanationCard(1, diagramCard),
                          ),
                        ],
                        if (whyOthersCard != null) ...[
                          SizedBox(height: isVeryCompactH ? 3 : (isCompact ? 6 : 10)),
                          _staggerExplanationCard(2, whyOthersCard),
                        ],
                        if (!isVeryCompactH) ...[
                          SizedBox(height: isCompact ? 6 : 9),
                          _staggerExplanationCard(3, rewardStrip),
                        ],
                      ],
                    ),
                  ),
                  SizedBox(width: isCompact ? 8 : 16),
                  // Colonne Droite : Explication scientifique complète + Points clés (100 % visibles sans scroll)
                  Expanded(
                    flex: isVeryCompactH ? 62 : 60,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _staggerExplanationCard(1, scientificExplanationCard),
                        if (keyPointsCard != null) ...[
                          SizedBox(height: isVeryCompactH ? 2.5 : (isCompact ? 7 : 12)),
                          _staggerExplanationCard(2, keyPointsCard),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          )
        else
          Flexible(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(13, 10, 13, 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _staggerExplanationCard(0, exactAnswerBox),
                  const SizedBox(height: 8),
                  _staggerExplanationCard(1, scientificExplanationCard),
                  if (keyPointsCard != null) ...[
                    const SizedBox(height: 8),
                    _staggerExplanationCard(2, keyPointsCard),
                  ],
                  if (whyOthersCard != null) ...[
                    const SizedBox(height: 8),
                    _staggerExplanationCard(3, whyOthersCard),
                  ],
                  const SizedBox(height: 7),
                  _staggerExplanationCard(4, rewardStrip),
                ],
              ),
            ),
          ),
        footerBar,
      ],
    );
  }

  Widget _staggerExplanationCard(int index, Widget child) {
    final start = (index * 0.11).clamp(0.0, 0.55);
    final end = (start + 0.40).clamp(0.0, 1.0);
    final curve = CurvedAnimation(
      parent: _explanationEnterController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.05),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  /// Met en valeur les termes médicaux clés sans modifier le texte scientifique original.
  Widget _buildHighlightedMedicalText(
    String text, {
    required TextStyle baseStyle,
  }) {
    final termPattern = RegExp(
      r"(biothérapies anti-TNF|anti-TNF|immunosuppresseurs?|rectocolite hémorragique|rectite isolée|coloscopie|entéro-IRM|calprotectine fécale|calprotectine|cicatrisation muqueuse|douleurs articulaires|arthralgies|arthrites périphériques|spondylarthrite|sacro-iliite|manifestations extra-digestives|papillomavirus humain|HPV|cancer du col de l’utérus|cancer du col de l'utérus|cancer colorectal|tumeurs solides|produits laitiers|lactose|calcium|vitamine D|ostéopénie|ostéoporose|espérance de vie normale|staturo-pondéral|azathioprine|méthotrexate|CRP|MICI)",
      caseSensitive: false,
    );
    final spans = <TextSpan>[];
    int cursor = 0;
    for (final match in termPattern.allMatches(text)) {
      if (match.start > cursor) {
        spans.add(TextSpan(text: text.substring(cursor, match.start)));
      }
      spans.add(
        TextSpan(
          text: match.group(0),
          style: baseStyle.copyWith(
            color: CapsuleColors.termHighlightText,
            fontWeight: FontWeight.w800,
            backgroundColor: CapsuleColors.termHighlightBg,
          ),
        ),
      );
      cursor = match.end;
    }
    if (cursor < text.length) {
      spans.add(TextSpan(text: text.substring(cursor)));
    }
    return RichText(
      text: TextSpan(style: baseStyle, children: spans),
    );
  }

  Widget _staggerOption(int index, Widget child) {
    final start = (index * 0.12).clamp(0.0, 0.55);
    final end = (start + 0.45).clamp(0.0, 1.0);
    final curve = CurvedAnimation(
      parent: _enterController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.04, 0.0),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  Widget _buildQuestionHeader(GastroQuestion q, bool isCompact) {
    final badgeAccent =
        widget.isRevisionMode ? CapsuleColors.gold : CapsuleColors.cyanGlow;
    final bool hasTimeLeft = _secondsRemaining > 0;
    final Color timerColor = _secondsRemaining > 25
        ? CapsuleColors.mintGreen
        : (hasTimeLeft ? CapsuleColors.gold : CapsuleColors.cyanGlow);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            Expanded(
              child: Wrap(
                spacing: 8,
                runSpacing: 5,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: isCompact ? 9 : 11,
                      vertical: isCompact ? 4 : 5,
                    ),
                    decoration: BoxDecoration(
                      color: badgeAccent.withValues(alpha: 0.22),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: badgeAccent.withValues(alpha: 0.80)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          widget.isRevisionMode
                              ? Icons.replay_rounded
                              : Icons.radar_rounded,
                          color: badgeAccent,
                          size: isCompact ? 13 : 15,
                        ),
                        const SizedBox(width: 5),
                        Text(
                          widget.isRevisionMode
                              ? 'RÉVISION #${widget.checkpointIndex}'
                              : (widget.totalQuestionsInStage != null
                                  ? 'CHECKPOINT ${widget.checkpointIndex}/${widget.totalQuestionsInStage}'
                                  : 'CHECKPOINT #${widget.checkpointIndex}'),
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: isCompact ? 10.5 : 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  // Integrated live mission telemetry pills (keeps HUD info visible!)
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: CapsuleColors.deepOcean.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: CapsuleColors.cardBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.favorite_rounded, color: CapsuleColors.coral, size: 12),
                        const SizedBox(width: 3),
                        Text(
                          '${widget.playerHearts}/${widget.playerMaxHearts}',
                          style: GoogleFonts.orbitron(
                            color: Colors.white,
                            fontSize: 9.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(width: 6),
                        const Icon(Icons.bolt_rounded, color: CapsuleColors.gold, size: 12),
                        Text(
                          'x${widget.damageMultiplier.toStringAsFixed(1)}',
                          style: GoogleFonts.orbitron(
                            color: CapsuleColors.gold,
                            fontSize: 9.8,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: CapsuleColors.cardOcean,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: CapsuleColors.cyanGlow.withValues(alpha: 0.45),
                      ),
                    ),
                    child: Text(
                      'Q${q.originalNumber}',
                      style: GoogleFonts.orbitron(
                        color: Colors.white,
                        fontSize: isCompact ? 10 : 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                  Text(
                    q.anatomicalTheme,
                    style: GoogleFonts.inter(
                      color: const Color(0xFF99F6E4),
                      fontSize: isCompact ? 11.0 : 12.2,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            // Indicateur de temps généreux (90s de confort, sans jamais pénaliser ni couper la lecture)
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 9 : 11,
                vertical: isCompact ? 4 : 5,
              ),
              decoration: BoxDecoration(
                color: timerColor.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: timerColor.withValues(alpha: 0.72)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    hasTimeLeft ? Icons.timer_rounded : Icons.all_inclusive_rounded,
                    color: timerColor,
                    size: isCompact ? 13 : 15,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    hasTimeLeft ? '${_secondsRemaining}s' : 'Temps libre',
                    style: GoogleFonts.orbitron(
                      color: timerColor,
                      fontSize: isCompact ? 10.2 : 11.2,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: hasTimeLeft
                ? (_secondsRemaining / _comfortSecondsTotal).clamp(0.0, 1.0)
                : 1.0,
            minHeight: 3.2,
            backgroundColor: CapsuleColors.deepOcean,
            valueColor: AlwaysStoppedAnimation<Color>(timerColor),
          ),
        ),
      ],
    );
  }
}

class _GastroActionButton extends StatefulWidget {
  final String label;
  final IconData icon;
  final double height;
  final VoidCallback? onPressed;

  const _GastroActionButton({
    required this.label,
    required this.icon,
    required this.height,
    required this.onPressed,
  });

  @override
  State<_GastroActionButton> createState() => _GastroActionButtonState();
}

class _GastroActionButtonState extends State<_GastroActionButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final bool enabled = widget.onPressed != null;
    final double scale = _pressed && enabled ? 0.98 : (_hovered && enabled ? 1.012 : 1.0);

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedScale(
        scale: scale,
        duration: const Duration(milliseconds: 110),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(15),
            onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
            onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
            onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
            onTap: widget.onPressed,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              height: widget.height,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: enabled
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF22D3EE), Color(0xFF14B8A6)],
                      )
                    : const LinearGradient(
                        colors: [Color(0xFF1A4F7A), Color(0xFF144269)],
                      ),
                border: Border.all(
                  color: enabled
                      ? const Color(0xFFA5F3FC)
                      : CapsuleColors.cyanGlow.withValues(alpha: 0.25),
                  width: enabled ? 1.8 : 1.2,
                ),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: CapsuleColors.cyanGlow.withValues(alpha: _hovered ? 0.45 : 0.28),
                          blurRadius: _hovered ? 18 : 12,
                          offset: const Offset(0, 3),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        widget.icon,
                        size: 20,
                        color: enabled ? CapsuleColors.deepOcean : CapsuleColors.textMuted,
                      ),
                      const SizedBox(width: 9),
                      Text(
                        widget.label,
                        maxLines: 1,
                        style: GoogleFonts.plusJakartaSans(
                          color: enabled ? CapsuleColors.deepOcean : CapsuleColors.textMuted,
                          fontSize: widget.height < 45 ? 13.5 : 15.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InteractiveOptionCard extends StatefulWidget {
  final String letter;
  final String text;
  final bool isSelected;
  final bool isCompact;
  final VoidCallback onTap;

  const _InteractiveOptionCard({
    required this.letter,
    required this.text,
    required this.isSelected,
    required this.isCompact,
    required this.onTap,
  });

  @override
  State<_InteractiveOptionCard> createState() => _InteractiveOptionCardState();
}

class _InteractiveOptionCardState extends State<_InteractiveOptionCard> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scale = _pressed
        ? 0.985
        : (widget.isSelected ? 1.012 : (_hovered ? 1.008 : 1.0));

    final List<Color> bgGradient = widget.isSelected
        ? const [Color(0xFF0EA5E9), Color(0xFF0284C7)]
        : (_hovered
            ? const [Color(0xFF1D67A3), Color(0xFF16578C)]
            : const [Color(0xFF155387), Color(0xFF124673)]);

    final Color borderColor = widget.isSelected
        ? const Color(0xFF5EEAD4)
        : (_hovered
            ? CapsuleColors.cyanGlow
            : CapsuleColors.cyanGlow.withValues(alpha: 0.35));

    return Padding(
      padding: EdgeInsets.only(bottom: widget.isCompact ? 3.0 : 10),
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        onEnter: (_) => setState(() => _hovered = true),
        onExit: (_) => setState(() => _hovered = false),
        child: AnimatedScale(
          scale: scale,
          duration: const Duration(milliseconds: 130),
          curve: Curves.easeOut,
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(14),
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.isCompact ? 11 : 15,
                  vertical: widget.isCompact ? 4.2 : 13.0,
                ),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: bgGradient,
                  ),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: borderColor,
                    width: widget.isSelected ? 2.1 : 1.25,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.isSelected
                          ? CapsuleColors.cyanGlow.withValues(alpha: 0.30)
                          : const Color(0xFF072947).withValues(alpha: 0.25),
                      blurRadius: widget.isSelected ? 12 : 6,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: widget.isCompact ? 23 : 30,
                      height: widget.isCompact ? 23 : 30,
                      margin: const EdgeInsets.only(right: 10),
                      decoration: BoxDecoration(
                        color: widget.isSelected
                            ? CapsuleColors.gold
                            : CapsuleColors.deepOcean,
                        shape: BoxShape.circle,
                        border: Border.all(color: borderColor, width: 1.4),
                      ),
                      child: Center(
                        child: Text(
                          widget.letter,
                          style: GoogleFonts.plusJakartaSans(
                            color: widget.isSelected
                                ? CapsuleColors.deepOcean
                                : Colors.white,
                            fontSize: widget.isCompact ? 10.8 : 13.0,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.text,
                        style: GoogleFonts.inter(
                          color: Colors.white,
                          fontSize: widget.isCompact ? 12.6 : 15.2,
                          fontWeight: widget.isSelected
                              ? FontWeight.w700
                              : FontWeight.w500,
                          height: widget.isCompact ? 1.22 : 1.34,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Icon(
                      widget.isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_off_rounded,
                      color: widget.isSelected
                          ? const Color(0xFF5EEAD4)
                          : CapsuleColors.cyanGlow.withValues(alpha: 0.55),
                      size: widget.isCompact ? 19 : 22,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HeaderRewardSparklePainter extends CustomPainter {
  final double t;
  const _HeaderRewardSparklePainter({required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..style = PaintingStyle.fill;
    for (int i = 0; i < 8; i++) {
      final frac = (t + i * 0.13) % 1.0;
      final x = size.width * (0.1 + (i * 0.11));
      final y = size.height * (0.8 - frac * 0.65);
      final alpha = math.sin(frac * math.pi) * 0.45;
      p.color = Colors.white.withValues(alpha: alpha.clamp(0.0, 0.5));
      canvas.drawCircle(Offset(x, y), 2.2 + (i % 2) * 1.2, p);
    }
  }

  @override
  bool shouldRepaint(covariant _HeaderRewardSparklePainter oldDelegate) =>
      oldDelegate.t != t;
}

class _ClinicalMiniDiagram extends StatefulWidget {
  final String diagramType;
  final Color accent;
  final bool isCompact;
  final bool isCelebration;
  final bool tallMode;

  const _ClinicalMiniDiagram({
    required this.diagramType,
    required this.accent,
    required this.isCompact,
    required this.isCelebration,
    this.tallMode = false,
  });

  @override
  State<_ClinicalMiniDiagram> createState() => _ClinicalMiniDiagramState();
}

class _ClinicalMiniDiagramState extends State<_ClinicalMiniDiagram>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    )..repeat();
  }

  @override
  void dispose() {
    _pulseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final String label = switch (widget.diagramType) {
      'fistula_stenosis' => 'SCHÉMA • FISTULE VS STÉNOSE',
      'villi_absorption' => 'SCHÉMA • VILLOSITÉS INTESTINALES',
      'colon_water' => 'SCHÉMA • RÉABSORPTION COLIQUE (H₂O)',
      'ileum_valve' => 'SCHÉMA • ILÉON TERMINAL & VALVULE',
      'systemic_mici' => 'SCHÉMA • ATTEINTE SYSTÉMIQUE MICI',
      'biotherapy_tnf' => 'SCHÉMA • ACTION ANTI-TNF & OBSERVANCE',
      'biomarker_labs' => 'SCHÉMA • BIOLOGIE & DÉPISTAGE COLIQUE',
      'colonoscopy_watch' => 'SCHÉMA • COLOSCOPIE & CICATRISATION',
      'nutrition_balance' => 'SCHÉMA • NUTRITION & CALCIUM',
      'pregnancy_genetics' => 'SCHÉMA • SUSCEPTIBILITÉ GÉNÉTIQUE',
      'pregnancy_care' => 'SCHÉMA • GROSSESSE EN RÉMISSION',
      'breastfeeding_mici' => 'SCHÉMA • ALLAITEMENT SÉCURISÉ',
      'emergency_nursing' => 'SCHÉMA • SURVEILLANCE INFIRMIÈRE',
      _ => 'SCHÉMA • REPÈRE ANATOMIQUE',
    };

    return Container(
      height: widget.tallMode ? null : (widget.isCompact ? 82 : 102),
      constraints: widget.tallMode ? const BoxConstraints(minHeight: 108) : null,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [CapsuleColors.deepOcean, CapsuleColors.oceanSurface],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: CapsuleColors.cyanGlow.withValues(alpha: 0.65),
          width: 1.4,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(15),
              child: AnimatedBuilder(
                animation: _pulseCtrl,
                builder: (context, _) => CustomPaint(
                  painter: _ClinicalDiagramPainter(
                    diagramType: widget.diagramType,
                    t: _pulseCtrl.value,
                    accent: widget.accent,
                    isCelebration: widget.isCelebration,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            top: 8,
            left: 11,
            right: 11,
            child: Row(
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accent,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    label,
                    overflow: TextOverflow.visible,
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFFE0F7FA),
                      fontSize: 9.8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ClinicalDiagramPainter extends CustomPainter {
  final String diagramType;
  final double t;
  final Color accent;
  final bool isCelebration;

  const _ClinicalDiagramPainter({
    required this.diagramType,
    required this.t,
    required this.accent,
    required this.isCelebration,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.58;
    final pulse = 0.5 + 0.5 * math.sin(t * math.pi * 2);

    final gridPaint = Paint()
      ..color = CapsuleColors.cyanGlow.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (double x = 24; x < w; x += 28) {
      canvas.drawLine(Offset(x, 0), Offset(x, h), gridPaint);
    }
    for (double y = 24; y < h; y += 24) {
      canvas.drawLine(Offset(0, y), Offset(w, y), gridPaint);
    }

    if (isCelebration) {
      canvas.drawCircle(
        Offset(w * 0.5, cy),
        18.0 + pulse * 26.0,
        Paint()
          ..color = const Color(0xFF34D399).withValues(alpha: (1.0 - pulse) * 0.25)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    final linePaint = Paint()
      ..color = const Color(0xFF67E8F9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4
      ..strokeCap = StrokeCap.round;
    final fillPaint = Paint()..style = PaintingStyle.fill;

    switch (diagramType) {
      case 'fistula_stenosis':
        canvas.drawLine(Offset(w * 0.10, cy - 14), Offset(w * 0.42, cy - 14), linePaint);
        canvas.drawLine(Offset(w * 0.10, cy + 14), Offset(w * 0.42, cy + 14), linePaint);
        fillPaint.color = accent.withValues(alpha: 0.55 + 0.35 * pulse);
        canvas.drawRect(Rect.fromLTWH(w * 0.23, cy - 14, 10, 28), fillPaint);
        final pinch = 4.0 + pulse * 2.5;
        final topPath = Path()
          ..moveTo(w * 0.55, cy - 16)
          ..quadraticBezierTo(w * 0.72, cy - pinch, w * 0.90, cy - 16);
        final botPath = Path()
          ..moveTo(w * 0.55, cy + 16)
          ..quadraticBezierTo(w * 0.72, cy + pinch, w * 0.90, cy + 16);
        canvas.drawPath(topPath, linePaint);
        canvas.drawPath(botPath, linePaint);
        break;

      case 'villi_absorption':
        final villi = Path()..moveTo(w * 0.08, cy + 18);
        for (int i = 0; i < 6; i++) {
          final bx = w * (0.14 + i * 0.13);
          final tipY = cy - 12 - 4 * math.sin(t * math.pi * 2 + i);
          villi.quadraticBezierTo(bx, tipY, bx + w * 0.065, cy + 18);
        }
        canvas.drawPath(villi, linePaint..color = const Color(0xFF6EE7B7));
        fillPaint.color = const Color(0xFFFDE047);
        for (int i = 0; i < 4; i++) {
          final dx = w * (0.20 + i * 0.18);
          final dy = cy - 10 - ((t * 16 + i * 5) % 16);
          canvas.drawCircle(Offset(dx, dy), 3.0, fillPaint);
        }
        break;

      case 'colon_water':
        final colon = Path()
          ..moveTo(w * 0.16, cy + 18)
          ..lineTo(w * 0.16, cy - 10)
          ..quadraticBezierTo(w * 0.5, cy - 20, w * 0.84, cy - 10)
          ..lineTo(w * 0.84, cy + 18);
        canvas.drawPath(colon, linePaint..strokeWidth = 3.6);
        fillPaint.color = const Color(0xFF38BDF8);
        for (int i = 0; i < 4; i++) {
          final hx = w * (0.28 + i * 0.15);
          final hy = cy - 6 + pulse * 12;
          canvas.drawCircle(Offset(hx, hy), 3.4, fillPaint);
        }
        break;

      case 'ileum_valve':
        canvas.drawLine(Offset(w * 0.10, cy), Offset(w * 0.48, cy), linePaint..strokeWidth = 3.2);
        canvas.drawOval(
          Rect.fromCenter(center: Offset(w * 0.68, cy), width: w * 0.30, height: 32),
          linePaint,
        );
        fillPaint.color = const Color(0xFFFBBF24).withValues(alpha: 0.80 + 0.20 * pulse);
        canvas.drawCircle(Offset(w * (0.15 + 0.33 * t), cy), 4.6, fillPaint);
        break;

      case 'systemic_mici':
        final center = Offset(w * 0.5, cy);
        canvas.drawCircle(center, 15, linePaint..color = const Color(0xFF5EEAD4));
        for (int i = 0; i < 3; i++) {
          final a = -math.pi * 0.85 + i * math.pi * 0.85;
          final node = center + Offset(math.cos(a) * 34, math.sin(a) * 24);
          canvas.drawLine(
            center,
            node,
            Paint()
              ..color = accent.withValues(alpha: 0.65 + 0.30 * pulse)
              ..strokeWidth = 1.8,
          );
          fillPaint.color = i == 0 ? const Color(0xFFFBBF24) : const Color(0xFF67E8F9);
          canvas.drawCircle(node, 5.2 + pulse * 1.5, fillPaint);
        }
        break;

      case 'biotherapy_tnf':
        final abPaint = Paint()
          ..color = const Color(0xFF67E8F9)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        for (int i = 0; i < 3; i++) {
          final ax = w * (0.22 + i * 0.28);
          final ay = cy + 8 - pulse * 6;
          canvas.drawLine(Offset(ax, ay + 9), Offset(ax, ay), abPaint);
          canvas.drawLine(Offset(ax, ay), Offset(ax - 8, ay - 8), abPaint);
          canvas.drawLine(Offset(ax, ay), Offset(ax + 8, ay - 8), abPaint);
          fillPaint.color = const Color(0xFFFBBF24);
          canvas.drawCircle(Offset(ax, ay - 11), 3.8, fillPaint);
        }
        break;

      case 'biomarker_labs':
      case 'emergency_nursing':
      case 'colonoscopy_watch':
        final wave = Path()..moveTo(w * 0.08, cy);
        for (double x = w * 0.08; x <= w * 0.92; x += 4) {
          final norm = (x - w * 0.08) / (w * 0.84);
          final spike = (norm - t).abs() < 0.06
              ? -16 * math.sin(((norm - t) / 0.06) * math.pi)
              : 0.0;
          wave.lineTo(x, cy + spike);
        }
        canvas.drawPath(wave, linePaint..color = const Color(0xFF6EE7B7));
        break;

      case 'nutrition_balance':
        final pCenter = Offset(w * 0.5, cy);
        canvas.drawCircle(pCenter, 22, linePaint..color = const Color(0xFF5EEAD4));
        for (int i = 0; i < 4; i++) {
          final ang = t * math.pi * 2 + i * math.pi / 2;
          canvas.drawCircle(
            pCenter + Offset(math.cos(ang) * 11, math.sin(ang) * 11),
            4.2,
            fillPaint..color = i.isEven ? const Color(0xFF34D399) : const Color(0xFFFBBF24),
          );
        }
        break;

      case 'pregnancy_care':
        final c = Offset(w * 0.5, cy);
        canvas.drawCircle(
          c,
          22 + pulse * 4,
          linePaint..color = const Color(0xFF6EE7B7).withValues(alpha: 0.85),
        );
        fillPaint.color = const Color(0xFF38BDF8).withValues(alpha: 0.30);
        canvas.drawCircle(c, 18, fillPaint);
        fillPaint.color = const Color(0xFFFDE047);
        canvas.drawCircle(c + const Offset(0, -2), 7.5 + pulse * 1.5, fillPaint);
        break;

      case 'breastfeeding_mici':
        final dropCenter = Offset(w * 0.42, cy + 4);
        final dropPath = Path()
          ..moveTo(dropCenter.dx, dropCenter.dy - 17)
          ..quadraticBezierTo(dropCenter.dx + 14, dropCenter.dy, dropCenter.dx, dropCenter.dy + 13)
          ..quadraticBezierTo(dropCenter.dx - 14, dropCenter.dy, dropCenter.dx, dropCenter.dy - 17);
        fillPaint.color = Colors.white.withValues(alpha: 0.92);
        canvas.drawPath(dropPath, fillPaint);
        canvas.drawPath(dropPath, linePaint..color = const Color(0xFF67E8F9));
        final shX = w * 0.64;
        canvas.drawCircle(
          Offset(shX, cy),
          14 + pulse * 3,
          Paint()
            ..color = const Color(0xFF6EE7B7).withValues(alpha: 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
        canvas.drawCircle(Offset(shX, cy), 4.8, Paint()..color = const Color(0xFF6EE7B7));
        break;

      case 'pregnancy_genetics':
      default:
        final p1 = Path();
        final p2 = Path();
        for (double x = w * 0.12; x <= w * 0.88; x += 6) {
          final phase = (x / w) * math.pi * 4 + t * math.pi * 2;
          final y1 = cy + math.sin(phase) * 10;
          final y2 = cy - math.sin(phase) * 10;
          if (x == w * 0.12) {
            p1.moveTo(x, y1);
            p2.moveTo(x, y2);
          } else {
            p1.lineTo(x, y1);
            p2.lineTo(x, y2);
          }
        }
        canvas.drawPath(p1, linePaint..color = const Color(0xFF67E8F9));
        canvas.drawPath(p2, linePaint..color = const Color(0xFF6EE7B7));
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _ClinicalDiagramPainter oldDelegate) =>
      oldDelegate.t != t ||
      oldDelegate.diagramType != diagramType ||
      oldDelegate.isCelebration != isCelebration;
}

/// Chaque panneau défilant possède son propre ScrollController créé et libéré
/// localement afin d'éviter tout conflit ScrollPosition lors des transitions.
class _OwnedScrollPane extends StatefulWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool showScrollbar;

  const _OwnedScrollPane({
    super.key,
    required this.child,
    this.padding = EdgeInsets.zero,
    this.showScrollbar = true,
  });

  @override
  State<_OwnedScrollPane> createState() => _OwnedScrollPaneState();
}

class _OwnedScrollPaneState extends State<_OwnedScrollPane> {
  final ScrollController _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scrollView = SingleChildScrollView(
      controller: _controller,
      physics: const BouncingScrollPhysics(),
      padding: widget.padding,
      child: widget.child,
    );
    if (!widget.showScrollbar) return scrollView;
    return Scrollbar(
      controller: _controller,
      thumbVisibility: true,
      child: scrollView,
    );
  }
}
