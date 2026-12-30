import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../audio/audio_service.dart';
import '../models/gastro_question.dart';
import '../theme/capsule_theme.dart';

/// Dialogue QCM & fenêtre éducative centrale « Comprendre la réponse ».
/// - Design lumineux médical (cartes givrées claires, encre marine haute lisibilité).
/// - Aucun texte coupé : polices confortables, hauteur adaptative, scroll interne discret uniquement si nécessaire.
/// - Après validation, compte à rebours OBLIGATOIRE de exactement 15 secondes APRÈS la fin de l'animation d'entrée.
/// - Le bouton « Poursuivre la mission » est strictement DÉSACTIVÉ pendant les 15 secondes complètes.
/// - Fermeture automatique fluide et reprise du jeu à 0s ; pause auto si le jeu ou l'onglet est inactif.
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
  bool _exiting = false;
  bool _countdownStarted = false;
  bool _isLifecycleResumed = true;
  bool _userPausedCountdown = false;
  int _explanationRemainingMs = _autoDismissTotalMs;
  int _secondsRemaining = _comfortSecondsTotal;

  Timer? _autoDismissTimer;
  Timer? _comfortTimer;
  final ScrollController _questionScrollController = ScrollController();
  final ScrollController _explanationScrollController = ScrollController();

  bool get _isLocked => _isValidated && _explanationRemainingMs > 0;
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
    _fadeAnim = CurvedAnimation(
      parent: _enterController,
      curve: Curves.easeOutCubic,
    );
    _enterController.forward();

    _explanationEnterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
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
        _autoCloseAndResume();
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
      _autoDismissTimer?.cancel();
      _selectedIndex = null;
      _isValidated = false;
      _exiting = false;
      _countdownStarted = false;
      _userPausedCountdown = false;
      _explanationRemainingMs = _autoDismissTotalMs;
      _explanationEnterController.reset();
      _celebrationController.reset();
      if (_questionScrollController.hasClients) {
        _questionScrollController.jumpTo(0);
      }
      if (_explanationScrollController.hasClients) {
        _explanationScrollController.jumpTo(0);
      }
      _enterController.forward(from: 0.0);
      _startComfortTimer();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _comfortTimer?.cancel();
    _autoDismissTimer?.cancel();
    _explanationEnterController.removeStatusListener(_onExplanationEnterStatus);
    _enterController.dispose();
    _explanationEnterController.dispose();
    _celebrationController.dispose();
    _questionScrollController.dispose();
    _explanationScrollController.dispose();
    super.dispose();
  }

  void _onValidate() {
    if (_selectedIndex == null || _isValidated) return;
    _comfortTimer?.cancel();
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
      _exiting = false;
      _countdownStarted = false;
      _userPausedCountdown = false;
      _explanationRemainingMs = _autoDismissTotalMs;
    });
    if (_explanationScrollController.hasClients) {
      _explanationScrollController.jumpTo(0);
    }
    _explanationEnterController.forward(from: 0.0);
  }

  void _selectOptionByKey(int index) {
    if (_isValidated || index < 0 || index >= widget.question.options.length) return;
    _audio.playOptionSelect();
    setState(() => _selectedIndex = index);
  }

  Future<void> _autoCloseAndResume() async {
    if (_selectedIndex == null || _exiting || _explanationRemainingMs > 0) return;
    _exiting = true;
    _autoDismissTimer?.cancel();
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
        media.size.width > media.size.height && media.size.width > 580;
    final bool isCompactH = media.size.height < 460;
    final bool isNarrow = media.size.width < 520;

    final Color frameBorder = _isValidated
        ? (isCorrect ? const Color(0xFF10B981) : const Color(0xFF0EA5E9))
        : (widget.isRevisionMode ? CapsuleColors.gold : const Color(0xFF38BDF8));

    return PopScope(
      canPop: !_isLocked,
      child: CallbackShortcuts(
        // En Phase B, Entrée et Espace sont strictement bloqués pendant les 15 secondes
        bindings: {
          const SingleActivator(LogicalKeyboardKey.digit1): () => _selectOptionByKey(0),
          const SingleActivator(LogicalKeyboardKey.digit2): () => _selectOptionByKey(1),
          const SingleActivator(LogicalKeyboardKey.digit3): () => _selectOptionByKey(2),
          const SingleActivator(LogicalKeyboardKey.digit4): () => _selectOptionByKey(3),
          const SingleActivator(LogicalKeyboardKey.digit5): () => _selectOptionByKey(4),
          const SingleActivator(LogicalKeyboardKey.enter): () {
            if (!_isValidated) {
              _onValidate();
            } else if (!_isLocked) {
              _autoCloseAndResume();
            }
          },
        },
        child: Focus(
          autofocus: true,
          child: FadeTransition(
            opacity: _fadeAnim,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 5.0, sigmaY: 5.0),
              child: Container(
                color: const Color(0xFF0A4D75).withValues(alpha: 0.44),
                child: SafeArea(
                  child: Center(
                    child: ScaleTransition(
                      scale: _scaleAnim,
                      child: Container(
                        width: isLandscape
                            ? math.min(media.size.width * 0.96, 1180)
                            : math.min(media.size.width * 0.96, 650),
                        constraints: BoxConstraints(
                          maxHeight: media.size.height * (isCompactH ? 0.96 : 0.92),
                        ),
                        margin: EdgeInsets.symmetric(
                          horizontal: isCompactH ? 8 : 16,
                          vertical: isCompactH ? 6 : 12,
                        ),
                        decoration: BoxDecoration(
                          color: CapsuleColors.frostSurface,
                          borderRadius: BorderRadius.circular(isCompactH ? 22 : 28),
                          border: Border.all(color: frameBorder, width: 2.4),
                          boxShadow: [
                            BoxShadow(
                              color: frameBorder.withValues(alpha: 0.25),
                              blurRadius: 30,
                              spreadRadius: 1,
                            ),
                            BoxShadow(
                              color: const Color(0xFF06304F).withValues(alpha: 0.28),
                              blurRadius: 28,
                              offset: const Offset(0, 12),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(isCompactH ? 20 : 25.5),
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
                                    isCompactH,
                                    isNarrow,
                                  )
                                : _buildQuestionSelectionView(
                                    q,
                                    isLandscape,
                                    isCompactH,
                                    isNarrow,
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
      ),
    );
  }

  // ===========================================================================
  // PHASE A : QUESTION CLAIRE, LUMINEUSE & PROGRESSIVE (SANS COUPURE)
  // ===========================================================================
  Widget _buildQuestionSelectionView(
    GastroQuestion q,
    bool isLandscape,
    bool isCompactH,
    bool isNarrow,
  ) {
    final topHeaderBar = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompactH || isNarrow ? 13 : 22,
        vertical: isCompactH ? 8 : 12,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0284C7), Color(0xFF0E7490)],
        ),
      ),
      child: _buildQuestionHeader(q, isCompactH),
    );

    final questionPanel = Container(
      padding: EdgeInsets.all(isCompactH ? 13 : 19),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF38BDF8).withValues(alpha: 0.65),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.08),
            blurRadius: 12,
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
                  color: const Color(0xFF0EA5E9),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                'QUESTION CLINIQUE',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF0284C7),
                  fontSize: isCompactH ? 10.6 : 11.6,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.85,
                ),
              ),
            ],
          ),
          SizedBox(height: isCompactH ? 8 : 12),
          _staggerOption(
            0,
            Text(
              q.questionText,
              style: GoogleFonts.plusJakartaSans(
                color: CapsuleColors.inkDark,
                fontSize: isCompactH ? 15.8 : (isNarrow ? 17.0 : 20.5),
                fontWeight: FontWeight.w800,
                height: 1.40,
              ),
            ),
          ),
          SizedBox(height: isCompactH ? 8 : 12),
          Row(
            children: [
              const Icon(
                Icons.touch_app_rounded,
                color: Color(0xFF0D9488),
                size: 16,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Sélectionnez une proposition puis validez.',
                  style: GoogleFonts.inter(
                    color: CapsuleColors.inkMuted,
                    fontSize: isCompactH ? 11.4 : 12.2,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    final optionsColumn = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: List.generate(
        q.options.length,
        (index) => _staggerOption(
          index + 1,
          _InteractiveOptionCard(
            letter: String.fromCharCode(65 + index),
            text: q.options[index],
            isSelected: _selectedIndex == index,
            isCompact: isCompactH,
            onTap: () {
              _audio.playOptionSelect();
              setState(() => _selectedIndex = index);
            },
          ),
        ),
      ),
    );

    final validateBar = Container(
      padding: EdgeInsets.fromLTRB(
        isCompactH || isNarrow ? 13 : 22,
        isCompactH ? 7 : 11,
        isCompactH || isNarrow ? 13 : 22,
        isCompactH ? 8 : 13,
      ),
      color: const Color(0xFFEBF6FE),
      child: _GastroActionButton(
        label: 'Valider ma réponse',
        icon: Icons.check_circle_rounded,
        height: isCompactH ? 42 : 50,
        onPressed: _selectedIndex != null ? _onValidate : null,
      ),
    );

    return Column(
      key: ValueKey('question_phase_${isLandscape ? 'land' : 'port'}'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        topHeaderBar,
        Flexible(
          child: Scrollbar(
            controller: _questionScrollController,
            thumbVisibility: isCompactH && q.options.length > 4,
            child: SingleChildScrollView(
              controller: _questionScrollController,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.all(isCompactH ? 13 : 20),
              child: isLandscape
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 42, child: questionPanel),
                        SizedBox(width: isCompactH ? 13 : 20),
                        Expanded(flex: 58, child: optionsColumn),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        questionPanel,
                        const SizedBox(height: 14),
                        optionsColumn,
                      ],
                    ),
            ),
          ),
        ),
        validateBar,
      ],
    );
  }

  // ===========================================================================
  // PHASE B : FENÊTRE ÉDUCATIVE CENTRALE « COMPRENDRE LA RÉPONSE » (15s LOCK)
  // ===========================================================================
  Widget _buildCentralExplanationWindow(
    GastroQuestion q,
    bool isCorrect,
    bool isLandscape,
    bool isCompactH,
    bool isNarrow,
  ) {
    final Color resultColor =
        isCorrect ? const Color(0xFF10B981) : const Color(0xFFF43F5E);
    final String resultLabel =
        isCorrect ? 'Bonne réponse' : 'Réponse incorrecte';
    final String bonusLabel = isCorrect
        ? '+100 XP • +30% Puissance d\'arme'
        : '+35 XP • Progression conservée';
    final double expRatio =
        (_explanationRemainingMs / _autoDismissTotalMs).clamp(0.0, 1.0);
    final int expSecondsLeft =
        (_explanationRemainingMs / 1000).ceil().clamp(0, 15);
    final bool locked = _isLocked;
    final bool urgent =
        _countdownStarted && expSecondsLeft <= 4 && !_isCountdownPaused;

    // En-tête lumineux avec badge résultat + anneau 15s
    final headerBanner = Stack(
      children: [
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: isCompactH || isNarrow ? 13 : 22,
            vertical: isCompactH ? 8 : 13,
          ),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: isCorrect
                  ? const [Color(0xFF059669), Color(0xFF0D9488)]
                  : const [Color(0xFF0284C7), Color(0xFF0E7490)],
            ),
          ),
          child: Row(
            children: [
              Container(
                padding: EdgeInsets.all(isCompactH ? 7 : 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.20),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
                child: Icon(
                  isCorrect ? Icons.celebration_rounded : Icons.menu_book_rounded,
                  color: Colors.white,
                  size: isCompactH ? 18 : 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Wrap(
                      spacing: 7,
                      runSpacing: 3,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9,
                            vertical: 2.5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isCorrect
                                    ? Icons.check_circle_rounded
                                    : Icons.info_rounded,
                                color: resultColor,
                                size: 14,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                resultLabel,
                                style: GoogleFonts.plusJakartaSans(
                                  color: resultColor,
                                  fontSize: isCompactH ? 10.2 : 11.2,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Text(
                          'Q${q.originalNumber} • ${q.anatomicalTheme}',
                          style: GoogleFonts.inter(
                            color: Colors.white.withValues(alpha: 0.94),
                            fontSize: isCompactH ? 10.6 : 11.8,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 3),
                    Text(
                      'Comprendre la réponse',
                      style: GoogleFonts.plusJakartaSans(
                        color: Colors.white,
                        fontSize: isCompactH ? 16.0 : (isNarrow ? 17.0 : 21.0),
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Tooltip(
                message: _isCountdownPaused
                    ? 'Reprendre le compte à rebours'
                    : 'Mettre la lecture en pause',
                child: InkWell(
                  key: const ValueKey('explanation_countdown_pill'),
                  borderRadius: BorderRadius.circular(30),
                  onTap: () {
                    _audio.playClick();
                    setState(() => _userPausedCountdown = !_userPausedCountdown);
                  },
                  child: _ExplanationCountdownRing(
                    progress: expRatio,
                    secondsLeft: _countdownStarted ? expSecondsLeft : 15,
                    isPaused: _isCountdownPaused,
                    isUrgent: urgent,
                    size: isCompactH ? 42 : 48,
                  ),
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

    final yourChoiceBox = (!isCorrect && chosenText.isNotEmpty)
        ? Container(
            padding: EdgeInsets.all(isCompactH ? 10 : 12),
            decoration: BoxDecoration(
              color: CapsuleColors.frostRoseBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: CapsuleColors.frostRoseBorder, width: 1.4),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.close_rounded,
                    color: CapsuleColors.frostRoseInk,
                    size: 17,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'VOTRE CHOIX',
                        style: GoogleFonts.plusJakartaSans(
                          color: CapsuleColors.frostRoseInk,
                          fontSize: 10.0,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.6,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        chosenText,
                        style: GoogleFonts.inter(
                          color: CapsuleColors.inkDark,
                          fontSize: isCompactH ? 12.2 : 13.4,
                          fontWeight: FontWeight.w600,
                          height: 1.32,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          )
        : null;

    final exactAnswerBox = Container(
      padding: EdgeInsets.all(isCompactH ? 11 : 14),
      decoration: BoxDecoration(
        color: CapsuleColors.frostMintBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFF10B981), width: 1.6),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.verified_rounded,
              color: Color(0xFF059669),
              size: 20,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'RÉPONSE EXACTE',
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF047857),
                    fontSize: 10.4,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.7,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  q.correctOptionText,
                  style: GoogleFonts.plusJakartaSans(
                    color: CapsuleColors.frostMintInk,
                    fontSize: isCompactH ? 13.0 : 14.6,
                    fontWeight: FontWeight.w800,
                    height: 1.34,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final rewardStrip = Container(
      padding: EdgeInsets.symmetric(
        horizontal: 12,
        vertical: isCompactH ? 8 : 10,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: resultColor.withValues(alpha: 0.45), width: 1.3),
      ),
      child: Row(
        children: [
          Icon(
            isCorrect ? Icons.bolt_rounded : Icons.healing_rounded,
            color: resultColor,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              bonusLabel,
              style: GoogleFonts.plusJakartaSans(
                color: CapsuleColors.inkDark,
                fontSize: isCompactH ? 11.8 : 13.0,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );

    final diagramCard = _ClinicalMiniDiagram(
      diagramType: q.diagramType,
      accent: isCorrect ? CapsuleColors.mintGreen : CapsuleColors.cyanGlow,
      isCompact: isCompactH,
      isCelebration: isCorrect,
    );

    final scientificExplanationCard = Container(
      padding: EdgeInsets.all(isCompactH ? 12 : 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CapsuleColors.frostBorder, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C3154).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(
                Icons.science_rounded,
                color: Color(0xFF0284C7),
                size: 18,
              ),
              const SizedBox(width: 7),
              Text(
                'EXPLICATION SCIENTIFIQUE',
                style: GoogleFonts.plusJakartaSans(
                  color: const Color(0xFF0284C7),
                  fontSize: isCompactH ? 10.6 : 11.4,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildHighlightedMedicalText(
            q.explanation,
            baseStyle: GoogleFonts.inter(
              color: CapsuleColors.inkDark,
              fontSize: isCompactH ? 13.2 : 14.8,
              fontWeight: FontWeight.w500,
              height: 1.46,
            ),
          ),
        ],
      ),
    );

    final keyPointsCard = q.fichePoints.isNotEmpty
        ? Container(
            padding: EdgeInsets.all(isCompactH ? 11 : 14),
            decoration: BoxDecoration(
              color: CapsuleColors.frostTealBg,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: CapsuleColors.frostTealBorder,
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.school_rounded,
                      color: Color(0xFF0F766E),
                      size: 17,
                    ),
                    const SizedBox(width: 7),
                    Expanded(
                      child: Text(
                        'À RETENIR : ${q.ficheTitle.toUpperCase()}',
                        style: GoogleFonts.plusJakartaSans(
                          color: const Color(0xFF0F766E),
                          fontSize: isCompactH ? 10.4 : 11.2,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 7),
                ...q.fichePoints.map(
                  (point) => Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(
                            Icons.check_circle_rounded,
                            color: Color(0xFF0D9488),
                            size: 15,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Expanded(
                          child: Text(
                            point,
                            style: GoogleFonts.inter(
                              color: CapsuleColors.inkDark,
                              fontSize: isCompactH ? 12.6 : 13.8,
                              fontWeight: FontWeight.w600,
                              height: 1.38,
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
            padding: EdgeInsets.all(isCompactH ? 11 : 14),
            decoration: BoxDecoration(
              color: CapsuleColors.frostAmberBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: CapsuleColors.frostAmberBorder,
                width: 1.4,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'POURQUOI LES AUTRES CHOIX NE CONVIENNENT PAS',
                  style: GoogleFonts.plusJakartaSans(
                    color: CapsuleColors.frostAmberInk,
                    fontSize: isCompactH ? 9.8 : 10.6,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.45,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  q.whyOthersWrong,
                  style: GoogleFonts.inter(
                    color: CapsuleColors.inkDark,
                    fontSize: isCompactH ? 12.4 : 13.5,
                    fontWeight: FontWeight.w500,
                    height: 1.40,
                  ),
                ),
              ],
            ),
          )
        : null;

    final footerStatus = _isCountdownPaused
        ? 'Lecture en pause — le compte à rebours reprendra automatiquement.'
        : (locked
            ? 'Lecture obligatoire : fermeture automatique dans ${expSecondsLeft}s.'
            : 'Reprise de la mission...');

    final buttonLabel = locked
        ? 'Poursuivre la mission (${_countdownStarted ? expSecondsLeft : 15}s)'
        : 'Poursuivre la mission';

    final footerBar = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Barre de progression fluide des 15 secondes obligatoires
        Container(
          height: 5.0,
          color: const Color(0xFFD8ECF8),
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 110),
            curve: Curves.linear,
            widthFactor: expRatio,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: urgent
                      ? const [Color(0xFFF59E0B), Color(0xFFFB7185)]
                      : const [Color(0xFF0EA5E9), Color(0xFF10B981)],
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            isCompactH || isNarrow ? 12 : 22,
            isCompactH ? 7 : 11,
            isCompactH || isNarrow ? 12 : 22,
            isCompactH ? 8 : 12,
          ),
          color: const Color(0xFFEBF6FE),
          child: Row(
            children: [
              if (!isNarrow) ...[
                Icon(
                  _isCountdownPaused
                      ? Icons.pause_circle_rounded
                      : (locked ? Icons.lock_clock_rounded : Icons.check_circle_rounded),
                  color: _isCountdownPaused
                      ? const Color(0xFFD97706)
                      : (locked ? const Color(0xFF0284C7) : const Color(0xFF059669)),
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    footerStatus,
                    style: GoogleFonts.inter(
                      color: CapsuleColors.inkMuted,
                      fontSize: isCompactH ? 11.4 : 12.6,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                flex: isNarrow ? 1 : 0,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: isNarrow ? 0 : 265),
                  child: SizedBox(
                    height: isCompactH ? 40 : 48,
                    child: ElevatedButton.icon(
                      key: const ValueKey('explanation_continue_button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: locked
                            ? const Color(0xFFCBD5E1)
                            : const Color(0xFF10B981),
                        disabledBackgroundColor: const Color(0xFFCBD5E1),
                        foregroundColor: Colors.white,
                        disabledForegroundColor: const Color(0xFF475569),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: locked ? 0 : 3,
                        padding: const EdgeInsets.symmetric(horizontal: 18),
                      ),
                      icon: Icon(
                        locked ? Icons.lock_rounded : Icons.play_arrow_rounded,
                        size: 19,
                      ),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          buttonLabel,
                          maxLines: 1,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isCompactH ? 12.6 : 14.2,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      // STRICTEMENT DÉSACTIVÉ pendant les 15 secondes complètes
                      onPressed: locked ? null : _autoCloseAndResume,
                    ),
                  ),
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
      mainAxisSize: MainAxisSize.min,
      children: [
        headerBanner,
        Flexible(
          child: Scrollbar(
            controller: _explanationScrollController,
            thumbVisibility: isCompactH,
            child: SingleChildScrollView(
              controller: _explanationScrollController,
              physics: const BouncingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                isCompactH ? 14 : 22,
                isCompactH ? 12 : 18,
                isCompactH ? 14 : 22,
                isCompactH ? 10 : 16,
              ),
              child: isLandscape
                  ? Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 38,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (yourChoiceBox != null) ...[
                                _staggerExplanationCard(0, yourChoiceBox),
                                const SizedBox(height: 10),
                              ],
                              _staggerExplanationCard(0, exactAnswerBox),
                              const SizedBox(height: 10),
                              _staggerExplanationCard(1, diagramCard),
                              const SizedBox(height: 10),
                              _staggerExplanationCard(2, rewardStrip),
                            ],
                          ),
                        ),
                        SizedBox(width: isCompactH ? 14 : 20),
                        Expanded(
                          flex: 62,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              _staggerExplanationCard(1, scientificExplanationCard),
                              if (keyPointsCard != null) ...[
                                const SizedBox(height: 11),
                                _staggerExplanationCard(2, keyPointsCard),
                              ],
                              if (whyOthersCard != null) ...[
                                const SizedBox(height: 11),
                                _staggerExplanationCard(3, whyOthersCard),
                              ],
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (yourChoiceBox != null) ...[
                          _staggerExplanationCard(0, yourChoiceBox),
                          const SizedBox(height: 9),
                        ],
                        _staggerExplanationCard(0, exactAnswerBox),
                        const SizedBox(height: 10),
                        _staggerExplanationCard(1, scientificExplanationCard),
                        if (keyPointsCard != null) ...[
                          const SizedBox(height: 10),
                          _staggerExplanationCard(2, keyPointsCard),
                        ],
                        if (whyOthersCard != null) ...[
                          const SizedBox(height: 10),
                          _staggerExplanationCard(3, whyOthersCard),
                        ],
                        const SizedBox(height: 10),
                        _staggerExplanationCard(4, rewardStrip),
                      ],
                    ),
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
            color: CapsuleColors.frostHighlightInk,
            fontWeight: FontWeight.w800,
            backgroundColor: CapsuleColors.frostHighlightBg,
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
    final start = (index * 0.10).clamp(0.0, 0.50);
    final end = (start + 0.44).clamp(0.0, 1.0);
    final curve = CurvedAnimation(
      parent: _enterController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: curve,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.03, 0.0),
          end: Offset.zero,
        ).animate(curve),
        child: child,
      ),
    );
  }

  Widget _buildQuestionHeader(GastroQuestion q, bool isCompact) {
    final badgeAccent =
        widget.isRevisionMode ? const Color(0xFFFEF08A) : Colors.white;
    final bool hasTimeLeft = _secondsRemaining > 0;
    final Color timerColor = _secondsRemaining > 25
        ? const Color(0xFFCCFBF1)
        : (hasTimeLeft ? const Color(0xFFFEF08A) : Colors.white);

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
                      color: Colors.white.withValues(alpha: 0.20),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.50),
                      ),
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
                            fontSize: isCompact ? 10.4 : 11.4,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.favorite_rounded, color: Color(0xFFFDA4AF), size: 12),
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
                        const Icon(Icons.bolt_rounded, color: Color(0xFFFEF08A), size: 12),
                        Text(
                          'x${widget.damageMultiplier.toStringAsFixed(1)}',
                          style: GoogleFonts.orbitron(
                            color: const Color(0xFFFEF08A),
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
                      color: const Color(0xFFFEF08A),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      'Q${q.originalNumber}',
                      style: GoogleFonts.orbitron(
                        color: CapsuleColors.inkDark,
                        fontSize: isCompact ? 9.8 : 10.6,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  Text(
                    q.anatomicalTheme,
                    style: GoogleFonts.inter(
                      color: const Color(0xFFE0F2FE),
                      fontSize: isCompact ? 11.2 : 12.4,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCompact ? 9 : 11,
                vertical: isCompact ? 4 : 5,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: timerColor.withValues(alpha: 0.80)),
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
        const SizedBox(height: 7),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: hasTimeLeft
                ? (_secondsRemaining / _comfortSecondsTotal).clamp(0.0, 1.0)
                : 1.0,
            minHeight: 3.4,
            backgroundColor: Colors.white.withValues(alpha: 0.22),
            valueColor: AlwaysStoppedAnimation<Color>(timerColor),
          ),
        ),
      ],
    );
  }
}

class _ExplanationCountdownRing extends StatelessWidget {
  final double progress;
  final int secondsLeft;
  final bool isPaused;
  final bool isUrgent;
  final double size;

  const _ExplanationCountdownRing({
    required this.progress,
    required this.secondsLeft,
    required this.isPaused,
    required this.isUrgent,
    required this.size,
  });

  @override
  Widget build(BuildContext context) {
    final Color ringColor = isPaused
        ? const Color(0xFFFEF08A)
        : (isUrgent ? const Color(0xFFFDE047) : Colors.white);

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: Size(size, size),
            painter: _ExpRingPainter(
              progress: progress,
              color: ringColor,
              trackColor: Colors.white.withValues(alpha: 0.25),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '${secondsLeft}s',
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: size < 45 ? 10.2 : 11.4,
                  fontWeight: FontWeight.w900,
                  height: 1.0,
                ),
              ),
              Icon(
                isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                color: ringColor,
                size: 11,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ExpRingPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  const _ExpRingPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 3.5;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = trackColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.5,
    );
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.8
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _ExpRingPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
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
    final double scale = _pressed && enabled ? 0.985 : (_hovered && enabled ? 1.012 : 1.0);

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
              padding: const EdgeInsets.symmetric(horizontal: 20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(15),
                gradient: enabled
                    ? const LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [Color(0xFF0EA5E9), Color(0xFF10B981)],
                      )
                    : const LinearGradient(
                        colors: [Color(0xFFCBD5E1), Color(0xFFCBD5E1)],
                      ),
                boxShadow: enabled
                    ? [
                        BoxShadow(
                          color: const Color(0xFF0EA5E9).withValues(alpha: _hovered ? 0.36 : 0.22),
                          blurRadius: _hovered ? 16 : 10,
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
                        color: enabled ? Colors.white : const Color(0xFF64748B),
                      ),
                      const SizedBox(width: 9),
                      Text(
                        widget.label,
                        maxLines: 1,
                        style: GoogleFonts.plusJakartaSans(
                          color: enabled ? Colors.white : const Color(0xFF475569),
                          fontSize: widget.height < 45 ? 13.8 : 15.2,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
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
        : (widget.isSelected ? 1.012 : (_hovered ? 1.007 : 1.0));

    final Color bgColor = widget.isSelected
        ? const Color(0xFF0284C7)
        : (_hovered ? const Color(0xFFE0F2FE) : Colors.white);

    final Color borderColor = widget.isSelected
        ? const Color(0xFF0369A1)
        : (_hovered ? const Color(0xFF38BDF8) : const Color(0xFFCAE3F5));

    final Color textColor = widget.isSelected ? Colors.white : CapsuleColors.inkDark;

    return Padding(
      padding: EdgeInsets.only(bottom: widget.isCompact ? 8 : 11),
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
              borderRadius: BorderRadius.circular(15),
              onTapDown: (_) => setState(() => _pressed = true),
              onTapUp: (_) => setState(() => _pressed = false),
              onTapCancel: () => setState(() => _pressed = false),
              onTap: widget.onTap,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                padding: EdgeInsets.symmetric(
                  horizontal: widget.isCompact ? 12 : 16,
                  vertical: widget.isCompact ? 10 : 13.5,
                ),
                decoration: BoxDecoration(
                  color: bgColor,
                  borderRadius: BorderRadius.circular(15),
                  border: Border.all(
                    color: borderColor,
                    width: widget.isSelected ? 2.0 : 1.4,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: widget.isSelected
                          ? const Color(0xFF0284C7).withValues(alpha: 0.24)
                          : const Color(0xFF0C3154).withValues(alpha: 0.05),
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
                      width: widget.isCompact ? 26 : 31,
                      height: widget.isCompact ? 26 : 31,
                      margin: const EdgeInsets.only(right: 11),
                      decoration: BoxDecoration(
                        color: widget.isSelected
                            ? const Color(0xFFFEF08A)
                            : const Color(0xFFE6F4FF),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: widget.isSelected
                              ? Colors.white
                              : const Color(0xFF7DD3FC),
                          width: 1.4,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          widget.letter,
                          style: GoogleFonts.plusJakartaSans(
                            color: CapsuleColors.inkDark,
                            fontSize: widget.isCompact ? 11.4 : 13.0,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        widget.text,
                        style: GoogleFonts.inter(
                          color: textColor,
                          fontSize: widget.isCompact ? 13.0 : 15.0,
                          fontWeight: widget.isSelected
                              ? FontWeight.w700
                              : FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Icon(
                      widget.isSelected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      color: widget.isSelected
                          ? const Color(0xFFFEF08A)
                          : const Color(0xFF94A3B8),
                      size: widget.isCompact ? 20 : 23,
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

  const _ClinicalMiniDiagram({
    required this.diagramType,
    required this.accent,
    required this.isCompact,
    required this.isCelebration,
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
      height: widget.isCompact ? 96 : 128,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E6D8C), Color(0xFF148EA1)],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF5EEAD4),
          width: 1.4,
        ),
      ),
      child: Stack(
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14.5),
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
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFFE0F7FA),
                      fontSize: 9.8,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.55,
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
      ..color = Colors.white.withValues(alpha: 0.12)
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
          ..color = const Color(0xFF6EE7B7).withValues(alpha: (1.0 - pulse) * 0.30)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }

    final linePaint = Paint()
      ..color = const Color(0xFFCCFBF1)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.6
      ..strokeCap = StrokeCap.round;
    final fillPaint = Paint()..style = PaintingStyle.fill;

    switch (diagramType) {
      case 'fistula_stenosis':
        canvas.drawLine(Offset(w * 0.10, cy - 14), Offset(w * 0.42, cy - 14), linePaint);
        canvas.drawLine(Offset(w * 0.10, cy + 14), Offset(w * 0.42, cy + 14), linePaint);
        fillPaint.color = accent.withValues(alpha: 0.65 + 0.30 * pulse);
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
        canvas.drawPath(villi, linePaint..color = const Color(0xFF99F6E4));
        fillPaint.color = const Color(0xFFFEF08A);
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
        fillPaint.color = const Color(0xFF7DD3FC);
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
        fillPaint.color = const Color(0xFFFDE047).withValues(alpha: 0.80 + 0.20 * pulse);
        canvas.drawCircle(Offset(w * (0.15 + 0.33 * t), cy), 4.6, fillPaint);
        break;

      case 'systemic_mici':
        final center = Offset(w * 0.5, cy);
        canvas.drawCircle(center, 15, linePaint..color = const Color(0xFF99F6E4));
        for (int i = 0; i < 3; i++) {
          final a = -math.pi * 0.85 + i * math.pi * 0.85;
          final node = center + Offset(math.cos(a) * 34, math.sin(a) * 24);
          canvas.drawLine(
            center,
            node,
            Paint()
              ..color = accent.withValues(alpha: 0.72 + 0.25 * pulse)
              ..strokeWidth = 2.0,
          );
          fillPaint.color = i == 0 ? const Color(0xFFFEF08A) : const Color(0xFF7DD3FC);
          canvas.drawCircle(node, 5.2 + pulse * 1.5, fillPaint);
        }
        break;

      case 'biotherapy_tnf':
        final abPaint = Paint()
          ..color = const Color(0xFF7DD3FC)
          ..strokeWidth = 2.6
          ..strokeCap = StrokeCap.round;
        for (int i = 0; i < 3; i++) {
          final ax = w * (0.22 + i * 0.28);
          final ay = cy + 8 - pulse * 6;
          canvas.drawLine(Offset(ax, ay + 9), Offset(ax, ay), abPaint);
          canvas.drawLine(Offset(ax, ay), Offset(ax - 8, ay - 8), abPaint);
          canvas.drawLine(Offset(ax, ay), Offset(ax + 8, ay - 8), abPaint);
          fillPaint.color = const Color(0xFFFEF08A);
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
        canvas.drawCircle(pCenter, 22, linePaint..color = const Color(0xFF99F6E4));
        for (int i = 0; i < 4; i++) {
          final ang = t * math.pi * 2 + i * math.pi / 2;
          canvas.drawCircle(
            pCenter + Offset(math.cos(ang) * 11, math.sin(ang) * 11),
            4.2,
            fillPaint..color = i.isEven ? const Color(0xFF6EE7B7) : const Color(0xFFFEF08A),
          );
        }
        break;

      case 'pregnancy_care':
        final c = Offset(w * 0.5, cy);
        canvas.drawCircle(
          c,
          22 + pulse * 4,
          linePaint..color = const Color(0xFF6EE7B7).withValues(alpha: 0.9),
        );
        fillPaint.color = const Color(0xFF7DD3FC).withValues(alpha: 0.35);
        canvas.drawCircle(c, 18, fillPaint);
        fillPaint.color = const Color(0xFFFEF08A);
        canvas.drawCircle(c + const Offset(0, -2), 7.5 + pulse * 1.5, fillPaint);
        break;

      case 'breastfeeding_mici':
        final dropCenter = Offset(w * 0.42, cy + 4);
        final dropPath = Path()
          ..moveTo(dropCenter.dx, dropCenter.dy - 17)
          ..quadraticBezierTo(dropCenter.dx + 14, dropCenter.dy, dropCenter.dx, dropCenter.dy + 13)
          ..quadraticBezierTo(dropCenter.dx - 14, dropCenter.dy, dropCenter.dx, dropCenter.dy - 17);
        fillPaint.color = Colors.white.withValues(alpha: 0.95);
        canvas.drawPath(dropPath, fillPaint);
        canvas.drawPath(dropPath, linePaint..color = const Color(0xFF7DD3FC));
        final shX = w * 0.64;
        canvas.drawCircle(
          Offset(shX, cy),
          14 + pulse * 3,
          Paint()
            ..color = const Color(0xFF6EE7B7).withValues(alpha: 0.95)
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
        canvas.drawPath(p1, linePaint..color = const Color(0xFF7DD3FC));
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
