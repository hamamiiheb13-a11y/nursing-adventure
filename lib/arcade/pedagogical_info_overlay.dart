import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../audio/audio_service.dart';
import '../models/gastro_quest_content.dart';
import '../theme/capsule_theme.dart';

/// Écran éducatif plein cadre dédié aux Informations Pédagogiques intégrées au jeu.
/// - Affiche 100 % du contenu sans défilement forcé ni texte coupé.
/// - Lance un compte à rebours discret de exactement 15 secondes APRÈS la fin de l'animation d'entrée.
/// - Met le compte à rebours en pause si le jeu est en pause ou si l'onglet devient inactif.
/// - Permet au joueur de continuer manuellement plus tôt (aucun raccourci Espace).
class PedagogicalInfoOverlay extends StatefulWidget {
  final GastroInfoCard info;
  final int encounterIndex;
  final VoidCallback onContinue;
  final bool isPaused;

  const PedagogicalInfoOverlay({
    super.key,
    required this.info,
    required this.encounterIndex,
    required this.onContinue,
    this.isPaused = false,
  });

  @override
  State<PedagogicalInfoOverlay> createState() => _PedagogicalInfoOverlayState();
}

class _PedagogicalInfoOverlayState extends State<PedagogicalInfoOverlay>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  static const int _autoDismissTotalMs = 15000;

  late final AnimationController _enterController;
  late final AnimationController _diagramController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  final AudioService _audio = AudioService();
  Timer? _dismissGuardTimer;
  Timer? _autoDismissTimer;
  bool _canDismiss = false;
  bool _exiting = false;
  bool _countdownStarted = false;
  bool _isLifecycleResumed = true;
  bool _userPausedCountdown = false;
  int _remainingMs = _autoDismissTotalMs;

  bool get _isCountdownPaused =>
      !_isLifecycleResumed || widget.isPaused || _userPausedCountdown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 620),
      reverseDuration: const Duration(milliseconds: 280),
    );
    _scaleAnim = Tween<double>(begin: 0.94, end: 1.0).animate(
      CurvedAnimation(
        parent: _enterController,
        curve: const Interval(0.0, 0.72, curve: Curves.easeOutBack),
      ),
    );
    _fadeAnim = CurvedAnimation(
      parent: _enterController,
      curve: const Interval(0.0, 0.55, curve: Curves.easeOutCubic),
    );
    _enterController.addStatusListener(_onEnterStatusChanged);
    _enterController.forward();

    _diagramController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3600),
    )..repeat();

    // Empêche toute fermeture accidentelle causée par une touche ou un tap résiduel
    _dismissGuardTimer = Timer(const Duration(milliseconds: 320), () {
      if (mounted) {
        _canDismiss = true;
      }
    });
  }

  void _onEnterStatusChanged(AnimationStatus status) {
    if (status == AnimationStatus.completed && !_countdownStarted && !_exiting) {
      _startAutoDismissCountdown();
    }
  }

  void _startAutoDismissCountdown() {
    if (_countdownStarted || _exiting || !mounted) return;
    _countdownStarted = true;
    _remainingMs = _autoDismissTotalMs;
    _autoDismissTimer?.cancel();
    _autoDismissTimer = Timer.periodic(const Duration(milliseconds: 100), (timer) {
      if (!mounted || _exiting) {
        timer.cancel();
        return;
      }
      if (_isCountdownPaused) return;
      final next = (_remainingMs - 100).clamp(0, _autoDismissTotalMs);
      if (next == 0) {
        timer.cancel();
        setState(() => _remainingMs = 0);
        _handleContinue(autoDismiss: true);
      } else {
        setState(() => _remainingMs = next);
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

  @override
  void didUpdateWidget(covariant PedagogicalInfoOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.info.id != widget.info.id) {
      _autoDismissTimer?.cancel();
      _dismissGuardTimer?.cancel();
      _countdownStarted = false;
      _userPausedCountdown = false;
      _canDismiss = false;
      _exiting = false;
      _remainingMs = _autoDismissTotalMs;
      _enterController.forward(from: 0.0);
      _dismissGuardTimer = Timer(const Duration(milliseconds: 320), () {
        if (mounted) {
          _canDismiss = true;
        }
      });
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoDismissTimer?.cancel();
    _dismissGuardTimer?.cancel();
    _enterController.removeStatusListener(_onEnterStatusChanged);
    _enterController.dispose();
    _diagramController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue({bool autoDismiss = false}) async {
    if (_exiting || (!autoDismiss && !_canDismiss)) return;
    _exiting = true;
    _autoDismissTimer?.cancel();
    if (!autoDismiss) {
      _audio.playClick();
    }
    await _enterController.reverse();
    if (mounted) {
      widget.onContinue();
    }
  }

  Widget _staggerCard(int index, Widget child) {
    final start = (0.14 + index * 0.11).clamp(0.0, 0.62);
    final end = (start + 0.36).clamp(0.0, 1.0);
    final anim = CurvedAnimation(
      parent: _enterController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.06),
          end: Offset.zero,
        ).animate(anim),
        child: child,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bool isLandscape =
        media.size.width > media.size.height && media.size.width > 540;
    final bool isCompactH = media.size.height < 430;
    final bool isVeryCompactH = media.size.height < 365;
    final bool isWide = media.size.width >= 900;

    return CallbackShortcuts(
      // Espace volontairement non lié afin d'éviter la fermeture quand le joueur tirait
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _handleContinue,
      },
      child: Focus(
        autofocus: true,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 3.5, sigmaY: 3.5),
            child: Container(
              color: const Color(0xFF0E456B).withValues(alpha: 0.56),
              child: SafeArea(
                child: Center(
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    child: Container(
                      width: isLandscape
                          ? math.min(
                              media.size.width * (isVeryCompactH ? 0.98 : 0.96),
                              1240,
                            )
                          : math.min(media.size.width * 0.96, 620),
                      height: isLandscape
                          ? math.min(
                              media.size.height * (isVeryCompactH ? 0.97 : 0.94),
                              730,
                            )
                          : null,
                      constraints: BoxConstraints(
                        maxHeight: media.size.height * (isVeryCompactH ? 0.98 : 0.96),
                      ),
                      margin: EdgeInsets.symmetric(
                        horizontal: isCompactH ? 8 : 16,
                        vertical: isCompactH ? 5 : 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            CapsuleColors.eduInfoTop,
                            CapsuleColors.eduInfoMid,
                            CapsuleColors.eduInfoBot,
                          ],
                        ),
                        borderRadius: BorderRadius.circular(isCompactH ? 20 : 26),
                        border: Border.all(
                          color: const Color(0xFF5EEAD4),
                          width: 2.0,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF2DD4BF).withValues(alpha: 0.22),
                            blurRadius: 24,
                            spreadRadius: 1,
                          ),
                          BoxShadow(
                            color: const Color(0xFF09364F).withValues(alpha: 0.36),
                            blurRadius: 26,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(isCompactH ? 18 : 24),
                        child: Column(
                          mainAxisSize: isLandscape ? MainAxisSize.max : MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(isCompactH, isVeryCompactH),
                            if (isLandscape)
                              Expanded(
                                child: _buildLandscapeBody(
                                  isCompactH: isCompactH,
                                  isVeryCompactH: isVeryCompactH,
                                  isWide: isWide,
                                ),
                              )
                            else
                              Flexible(
                                child: _buildPortraitBody(
                                  isCompactH: isCompactH,
                                ),
                              ),
                            _buildFooter(isCompactH, isVeryCompactH),
                          ],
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

  Widget _buildHeader(bool isCompactH, bool isVeryCompactH) {
    final bool isTightPortrait = MediaQuery.of(context).size.width < 460;
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompactH || isTightPortrait ? 12 : 22,
        vertical: isVeryCompactH || isTightPortrait ? 6 : (isCompactH ? 9 : 13),
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0C5A64), Color(0xFF137680)],
        ),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF5EEAD4).withValues(alpha: 0.45),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(isVeryCompactH ? 6 : 9),
            decoration: BoxDecoration(
              color: const Color(0xFFFBBF24).withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFFFDE047).withValues(alpha: 0.75),
              ),
            ),
            child: Icon(
              Icons.menu_book_rounded,
              color: const Color(0xFFFEF08A),
              size: isVeryCompactH ? 16 : 21,
            ),
          ),
          const SizedBox(width: 11),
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
                    Text(
                      'SAVOIR MÉDICAL • À APPRENDRE',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF99F6E4),
                        fontSize: isVeryCompactH ? 9.5 : 10.8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.8,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBBF24).withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: const Color(0xFFFDE047).withValues(alpha: 0.7),
                        ),
                      ),
                      child: Text(
                        widget.info.badgeLabel,
                        style: GoogleFonts.orbitron(
                          color: const Color(0xFFFEF08A),
                          fontSize: isVeryCompactH ? 8.8 : 9.6,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (!isVeryCompactH && !isTightPortrait)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          widget.info.categoryLabel,
                          style: GoogleFonts.plusJakartaSans(
                            color: Colors.white,
                            fontSize: 9.2,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.info.title,
                  overflow: TextOverflow.visible,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: isVeryCompactH || isTightPortrait ? 13.8 : (isCompactH ? 16.0 : 20.0),
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
          if (MediaQuery.of(context).size.width >= 520) ...[
            const SizedBox(width: 8),
            Container(
              padding: EdgeInsets.symmetric(
                horizontal: isCompactH ? 8 : 11,
                vertical: isVeryCompactH ? 4 : 6,
              ),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.16),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: const Color(0xFF99F6E4).withValues(alpha: 0.6),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.pause_circle_rounded,
                    color: Color(0xFF99F6E4),
                    size: 14,
                  ),
                  const SizedBox(width: 5),
                  Text(
                    isCompactH ? 'PAUSE' : 'JEU EN PAUSE',
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: isVeryCompactH ? 9.0 : 10.2,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildLandscapeBody({
    required bool isCompactH,
    required bool isVeryCompactH,
    required bool isWide,
  }) {
    final padH = isCompactH ? 12.0 : 20.0;
    final padV = isVeryCompactH ? 7.0 : (isCompactH ? 10.0 : 16.0);
    final points = widget.info.structuredPoints;
    final useTwoColPoints = isWide && points.length >= 3;

    return Padding(
      padding: EdgeInsets.fromLTRB(padH, padV, padH, isVeryCompactH ? 4 : 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Colonne Gauche : Schéma médical animé + introduction contextuelle
          Expanded(
            flex: isVeryCompactH ? 25 : (isWide ? 31 : 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _staggerCard(0, _buildSchemaPanel(isCompactH, isVeryCompactH)),
                ),
                if (!isVeryCompactH) ...[
                  SizedBox(height: isCompactH ? 7 : 12),
                  _staggerCard(
                    1,
                    _buildLeadSummaryCard(isCompactH, isVeryCompactH),
                  ),
                ],
              ],
            ),
          ),
          SizedBox(width: isCompactH ? 10 : 18),

          // Colonne Droite : Toutes les cartes d'information + À retenir (100 % visibles sans scroll)
          Expanded(
            flex: isVeryCompactH ? 75 : (isWide ? 69 : 70),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (isVeryCompactH) ...[
                  _staggerCard(1, _buildLeadSummaryCard(isCompactH, isVeryCompactH)),
                  const SizedBox(height: 5),
                ],
                Expanded(
                  child: useTwoColPoints
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(
                                    child: _staggerCard(
                                      2,
                                      _buildPointCard(
                                        points[0],
                                        index: 0,
                                        isCompactH: isCompactH,
                                        isVeryCompactH: isVeryCompactH,
                                        fillHeight: true,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: _staggerCard(
                                      3,
                                      _buildPointCard(
                                        points[1],
                                        index: 1,
                                        isCompactH: isCompactH,
                                        isVeryCompactH: isVeryCompactH,
                                        fillHeight: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            ...List.generate(points.length - 2, (offset) {
                              final idx = offset + 2;
                              return Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _staggerCard(
                                  idx + 2,
                                  _buildPointCard(
                                    points[idx],
                                    index: idx,
                                    isCompactH: isCompactH,
                                    isVeryCompactH: isVeryCompactH,
                                  ),
                                ),
                              );
                            }),
                          ],
                        )
                      : Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: List.generate(points.length, (idx) {
                            return Flexible(
                              fit: FlexFit.loose,
                              child: Padding(
                                padding: EdgeInsets.only(
                                  bottom: idx < points.length - 1
                                      ? (isVeryCompactH ? 4.5 : (isCompactH ? 6.5 : 10.0))
                                      : 0,
                                ),
                                child: _staggerCard(
                                  idx + 2,
                                  _buildPointCard(
                                    points[idx],
                                    index: idx,
                                    isCompactH: isCompactH,
                                    isVeryCompactH: isVeryCompactH,
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                ),
                SizedBox(height: isVeryCompactH ? 5 : (isCompactH ? 7 : 12)),
                _staggerCard(
                  points.length + 2,
                  _buildTakeawayCard(isCompactH, isVeryCompactH),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitBody({required bool isCompactH}) {
    final points = widget.info.structuredPoints;
    final bool isTightPortrait = MediaQuery.of(context).size.width < 460;
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isTightPortrait ? 11 : 14,
        isTightPortrait ? 7 : 12,
        isTightPortrait ? 11 : 14,
        isTightPortrait ? 5 : 8,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (isTightPortrait)
            _staggerCard(
              0,
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                decoration: BoxDecoration(
                  color: CapsuleColors.eduInfoCard,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: const Color(0xFF5EEAD4).withValues(alpha: 0.45),
                  ),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: 60,
                      height: 54,
                      child: AnimatedBuilder(
                        animation: _diagramController,
                        builder: (context, _) {
                          return CustomPaint(
                            painter: _AnimatedInfoDiagramPainter(
                              diagramType: widget.info.diagramType,
                              t: _diagramController.value,
                            ),
                          );
                        },
                      ),
                    ),
                    const SizedBox(width: 9),
                    Expanded(
                      child: Text(
                        widget.info.leadSummary,
                        style: GoogleFonts.inter(
                          color: const Color(0xFFECFEFF),
                          fontSize: 10.6,
                          fontWeight: FontWeight.w600,
                          height: 1.20,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          else ...[
            _staggerCard(
              0,
              SizedBox(
                height: 82,
                child: _buildSchemaPanel(true, false, horizontalBanner: true),
              ),
            ),
            const SizedBox(height: 9),
            _staggerCard(1, _buildLeadSummaryCard(false, false)),
          ],
          SizedBox(height: isTightPortrait ? 5 : 9),
          ...List.generate(points.length, (idx) {
            return Padding(
              padding: EdgeInsets.only(bottom: isTightPortrait ? 4.5 : 7),
              child: _staggerCard(
                idx + 2,
                _buildPointCard(
                  points[idx],
                  index: idx,
                  isCompactH: isTightPortrait,
                  isVeryCompactH: isTightPortrait,
                ),
              ),
            );
          }),
          const SizedBox(height: 2),
          _staggerCard(
            points.length + 2,
            _buildTakeawayCard(isTightPortrait, isTightPortrait),
          ),
        ],
      ),
    );
  }

  Widget _buildSchemaPanel(
    bool isCompactH,
    bool isVeryCompactH, {
    bool horizontalBanner = false,
  }) {
    return Container(
      padding: EdgeInsets.all(isVeryCompactH ? 7 : 12),
      decoration: BoxDecoration(
        color: CapsuleColors.eduInfoCard,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF5EEAD4).withValues(alpha: 0.48),
          width: 1.4,
        ),
      ),
      child: horizontalBanner
          ? Row(
              children: [
                SizedBox(
                  width: 96,
                  child: AnimatedBuilder(
                    animation: _diagramController,
                    builder: (context, _) {
                      return CustomPaint(
                        size: const Size(96, 62),
                        painter: _AnimatedInfoDiagramPainter(
                          diagramType: widget.info.diagramType,
                          t: _diagramController.value,
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    widget.info.categoryLabel,
                    style: GoogleFonts.plusJakartaSans(
                      color: const Color(0xFF99F6E4),
                      fontSize: 11.2,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ],
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  widget.info.categoryLabel,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.visible,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF99F6E4),
                    fontSize: isVeryCompactH ? 8.8 : 10.6,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.65,
                  ),
                ),
                SizedBox(height: isVeryCompactH ? 4 : 8),
                Expanded(
                  child: AnimatedBuilder(
                    animation: _diagramController,
                    builder: (context, _) {
                      return CustomPaint(
                        painter: _AnimatedInfoDiagramPainter(
                          diagramType: widget.info.diagramType,
                          t: _diagramController.value,
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildLeadSummaryCard(bool isCompactH, bool isVeryCompactH) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isVeryCompactH ? 9 : 13,
        vertical: isVeryCompactH ? 5 : (isCompactH ? 7 : 12),
      ),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF99F6E4).withValues(alpha: 0.35),
        ),
      ),
      child: Text(
        widget.info.leadSummary,
        style: GoogleFonts.inter(
          color: const Color(0xFFECFEFF),
          fontSize: isVeryCompactH ? 10.8 : (isCompactH ? 11.8 : 13.8),
          fontWeight: FontWeight.w600,
          height: isVeryCompactH ? 1.24 : 1.38,
        ),
      ),
    );
  }

  Widget _buildPointCard(
    List<GastroInfoSegment> segments, {
    required int index,
    required bool isCompactH,
    required bool isVeryCompactH,
    bool fillHeight = false,
  }) {
    final badgeColors = [
      const Color(0xFF34D399),
      const Color(0xFF38BDF8),
      const Color(0xFFFBBF24),
    ];
    final accent = badgeColors[index % badgeColors.length];

    final cardContent = Container(
      padding: EdgeInsets.symmetric(
        horizontal: isVeryCompactH ? 9 : (isCompactH ? 11 : 15),
        vertical: isVeryCompactH ? 5.5 : (isCompactH ? 7.5 : 13),
      ),
      decoration: BoxDecoration(
        color: CapsuleColors.eduInfoCard,
        borderRadius: BorderRadius.circular(isVeryCompactH ? 11 : 15),
        border: Border.all(
          color: accent.withValues(alpha: 0.45),
          width: 1.3,
        ),
      ),
      child: Row(
        crossAxisAlignment: fillHeight ? CrossAxisAlignment.center : CrossAxisAlignment.start,
        children: [
          Container(
            width: isVeryCompactH ? 20 : (isCompactH ? 22 : 26),
            height: isVeryCompactH ? 20 : (isCompactH ? 22 : 26),
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.22),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: accent.withValues(alpha: 0.7)),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: GoogleFonts.orbitron(
                  color: accent,
                  fontSize: isVeryCompactH ? 9.5 : 11.2,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          SizedBox(width: isVeryCompactH ? 8 : 11),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(
                  color: CapsuleColors.textWhite,
                  fontSize: isVeryCompactH ? 11.0 : (isCompactH ? 12.2 : 14.5),
                  height: isVeryCompactH ? 1.24 : 1.38,
                  fontWeight: FontWeight.w500,
                ),
                children: segments
                    .map(
                      (seg) => TextSpan(
                        text: seg.text,
                        style: seg.highlight
                            ? GoogleFonts.plusJakartaSans(
                                color: CapsuleColors.termHighlightText,
                                fontWeight: FontWeight.w900,
                                backgroundColor: CapsuleColors.termHighlightBg,
                              )
                            : null,
                      ),
                    )
                    .toList(),
              ),
            ),
          ),
        ],
      ),
    );
    return cardContent;
  }

  Widget _buildTakeawayCard(bool isCompactH, bool isVeryCompactH) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isVeryCompactH ? 10 : 14,
        vertical: isVeryCompactH ? 5.5 : (isCompactH ? 7.5 : 12),
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0E685B), Color(0xFF127A66)],
        ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF6EE7B7),
          width: 1.6,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: const Color(0xFFFDE047).withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(
              Icons.lightbulb_rounded,
              color: const Color(0xFFFEF08A),
              size: isVeryCompactH ? 15 : 19,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.info.keyTakeaway,
              style: GoogleFonts.plusJakartaSans(
                color: const Color(0xFFECFDF5),
                fontSize: isVeryCompactH ? 10.8 : (isCompactH ? 12.0 : 13.8),
                fontWeight: FontWeight.w800,
                height: isVeryCompactH ? 1.24 : 1.34,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool isCompactH, bool isVeryCompactH) {
    final bool isTightPortrait = MediaQuery.of(context).size.width < 460;
    final bool isWideFooter = MediaQuery.of(context).size.width >= 680 && !isCompactH;
    final double ratio = (_remainingMs / _autoDismissTotalMs).clamp(0.0, 1.0);
    final int secondsLeft = (_remainingMs / 1000).ceil().clamp(0, 15);
    final bool urgent = _countdownStarted && secondsLeft <= 4 && !_isCountdownPaused;
    final Color timerColor = _isCountdownPaused
        ? const Color(0xFFFDE047)
        : (urgent ? const Color(0xFFFBBF24) : const Color(0xFF5EEAD4));

    final countdownPill = InkWell(
      key: const ValueKey('info_countdown_pill'),
      borderRadius: BorderRadius.circular(12),
      onTap: () {
        _audio.playClick();
        setState(() => _userPausedCountdown = !_userPausedCountdown);
      },
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: isVeryCompactH ? 7 : 10,
          vertical: isVeryCompactH ? 4 : 6,
        ),
        decoration: BoxDecoration(
          color: timerColor.withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: timerColor.withValues(alpha: 0.7)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              _isCountdownPaused
                  ? Icons.pause_circle_outline_rounded
                  : Icons.timer_outlined,
              color: timerColor,
              size: isVeryCompactH ? 14 : 16,
            ),
            const SizedBox(width: 4),
            Text(
              _isCountdownPaused
                  ? '${secondsLeft}s'
                  : (_countdownStarted ? '${secondsLeft}s' : '15s'),
              style: GoogleFonts.orbitron(
                color: timerColor,
                fontSize: isVeryCompactH ? 10.2 : 11.4,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // Barre de compte à rebours discrète (15 secondes après l'animation d'entrée)
        Container(
          height: 3.5,
          color: const Color(0xFF0A3E47),
          alignment: Alignment.centerLeft,
          child: AnimatedFractionallySizedBox(
            duration: const Duration(milliseconds: 110),
            curve: Curves.linear,
            widthFactor: ratio,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: urgent
                      ? const [Color(0xFFFBBF24), Color(0xFFFB7185)]
                      : const [Color(0xFF34D399), Color(0xFF22D3EE)],
                ),
              ),
            ),
          ),
        ),
        Container(
          padding: EdgeInsets.fromLTRB(
            isCompactH || isTightPortrait ? 11 : 20,
            isVeryCompactH || isTightPortrait ? 4 : 8,
            isCompactH || isTightPortrait ? 11 : 20,
            isVeryCompactH || isTightPortrait ? 5 : (isCompactH ? 8 : 13),
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF0B4E58).withValues(alpha: 0.58),
          ),
          child: Row(
            children: [
              countdownPill,
              const SizedBox(width: 9),
              if (isWideFooter) ...[
                Expanded(
                  child: Text(
                    _isCountdownPaused
                        ? 'Minuteur en pause — reprenez ou continuez quand vous êtes prêt.'
                        : 'Reprise automatique dans ${secondsLeft}s • ou continuez maintenant.',
                    style: GoogleFonts.inter(
                      color: const Color(0xFFCCFBF1),
                      fontSize: 11.6,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
              ],
              Expanded(
                flex: isWideFooter ? 0 : 1,
                child: ConstrainedBox(
                  constraints: BoxConstraints(minWidth: isWideFooter ? 255 : 0),
                  child: SizedBox(
                    height: isVeryCompactH || isTightPortrait ? 34 : (isCompactH ? 40 : 48),
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF34D399),
                        foregroundColor: CapsuleColors.inkDark,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        elevation: 3,
                        padding: EdgeInsets.symmetric(horizontal: isWideFooter ? 22 : 14),
                      ),
                      icon: Icon(Icons.explore_rounded, size: isVeryCompactH ? 17 : 20),
                      label: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Continuer l\'exploration (+60 XP)',
                          maxLines: 1,
                          style: GoogleFonts.plusJakartaSans(
                            fontSize: isVeryCompactH ? 12.2 : (isCompactH ? 13.4 : 15.0),
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      onPressed: () => _handleContinue(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AnimatedInfoDiagramPainter extends CustomPainter {
  final String diagramType;
  final double t;

  _AnimatedInfoDiagramPainter({
    required this.diagramType,
    required this.t,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * 0.5;
    final cy = h * 0.5;
    final phase = t * math.pi * 2;

    switch (diagramType) {
      case 'gut_anatomy_flow':
        // Villi brush border wave (left) + colon water droplets (right)
        final villiPaint = Paint()
          ..color = const Color(0xFF5EEAD4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.2
          ..strokeCap = StrokeCap.round;
        final path = Path();
        for (double x = 10; x <= w * 0.56; x += 6) {
          final vy = cy + math.sin(x * 0.25 + phase) * 16.0;
          if (x == 10) {
            path.moveTo(x, vy);
          } else {
            path.lineTo(x, vy);
          }
        }
        canvas.drawPath(path, villiPaint);
        for (int i = 0; i < 3; i++) {
          final dropY = ((h * 0.28 + i * 24 + t * 50) % (h * 0.65)) + h * 0.18;
          canvas.drawCircle(
            Offset(w * 0.78 + math.sin(phase + i) * 5, dropY),
            6.5,
            Paint()..color = const Color(0xFF38BDF8),
          );
        }
        break;

      case 'skin_protection':
        // Sun rays + protective dermatology shield
        final sunPos = Offset(w * 0.26, h * 0.30);
        canvas.drawCircle(
          sunPos,
          14 + math.sin(phase) * 2.0,
          Paint()..color = const Color(0xFFFBBF24),
        );
        for (int i = 0; i < 8; i++) {
          final a = i * math.pi / 4 + phase * 0.2;
          canvas.drawLine(
            sunPos + Offset(math.cos(a) * 18, math.sin(a) * 18),
            sunPos + Offset(math.cos(a) * 25, math.sin(a) * 25),
            Paint()
              ..color = const Color(0xFFFDE047)
              ..strokeWidth = 2.0,
          );
        }
        final shield = Path()
          ..moveTo(w * 0.66, h * 0.24)
          ..lineTo(w * 0.84, h * 0.35)
          ..lineTo(w * 0.80, h * 0.68)
          ..lineTo(w * 0.66, h * 0.82)
          ..lineTo(w * 0.52, h * 0.68)
          ..lineTo(w * 0.48, h * 0.35)
          ..close();
        canvas.drawPath(
          shield,
          Paint()..color = const Color(0xFF34D399).withValues(alpha: 0.30),
        );
        canvas.drawPath(
          shield,
          Paint()
            ..color = const Color(0xFF34D399)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        break;

      case 'crp_biomarker':
        // Repeated elevated CRP bar trend triggering green alert scan
        final barColor = Paint()..color = const Color(0xFFFB7185);
        for (int i = 0; i < 4; i++) {
          final bh = h * (0.34 + i * 0.11 + math.sin(phase + i) * 0.04);
          final bx = w * (0.18 + i * 0.18);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTWH(bx, h * 0.82 - bh, 14, bh),
              const Radius.circular(4),
            ),
            barColor,
          );
        }
        canvas.drawLine(
          Offset(w * 0.12, h * 0.46),
          Offset(w * 0.90, h * 0.46),
          Paint()
            ..color = const Color(0xFFFDE047)
            ..strokeWidth = 2.2,
        );
        break;

      case 'iron_fatigue':
        // Red blood cells capturing glowing iron molecules
        for (int i = 0; i < 3; i++) {
          final rx = w * (0.28 + i * 0.22);
          final ry = cy + math.sin(phase + i * 1.4) * 14.0;
          canvas.drawCircle(
            Offset(rx, ry),
            15.0,
            Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.78),
          );
          canvas.drawCircle(
            Offset(rx, ry),
            5.5,
            Paint()..color = const Color(0xFFFDE047),
          );
        }
        break;

      case 'colonoscopy_watch':
        // Scanning colonoscope lens sweeping gently over lumen curve
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.12, h * 0.72)
            ..quadraticBezierTo(cx, h * 0.20, w * 0.88, h * 0.68),
          Paint()
            ..color = const Color(0xFFFDA4AF).withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 10.0
            ..strokeCap = StrokeCap.round,
        );
        final sx = w * (0.22 + 0.56 * (0.5 + 0.5 * math.sin(phase)));
        final sy = h * 0.48;
        canvas.drawCircle(
          Offset(sx, sy),
          14.0,
          Paint()
            ..color = const Color(0xFF22D3EE)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        break;

      case 'remission_vs_cure':
        // Smooth calm sinusoidal green wave guarded by active dome
        final wave = Path();
        for (double x = 14; x <= w - 14; x += 6) {
          final y = cy + math.sin(x * 0.08 + phase) * 8.0;
          if (x == 14) {
            wave.moveTo(x, y);
          } else {
            wave.lineTo(x, y);
          }
        }
        canvas.drawPath(
          wave,
          Paint()
            ..color = const Color(0xFF34D399)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.2,
        );
        canvas.drawCircle(
          Offset(cx, cy),
          math.min(w, h) * 0.34 + math.sin(phase) * 2.5,
          Paint()
            ..color = const Color(0xFF5EEAD4).withValues(alpha: 0.45)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        break;

      case 'nutrition_balance':
        // Diverse glowing plate ring
        final r = math.min(w, h) * 0.30;
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..color = const Color(0xFF22D3EE).withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..color = const Color(0xFF34D399)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        final foodColors = [
          const Color(0xFF34D399),
          const Color(0xFFFBBF24),
          const Color(0xFF38BDF8),
          const Color(0xFFFB7185),
        ];
        for (int i = 0; i < 4; i++) {
          final a = phase * 0.5 + i * math.pi / 2;
          canvas.drawCircle(
            Offset(cx + math.cos(a) * (r * 0.52), cy + math.sin(a) * (r * 0.52)),
            7.0,
            Paint()..color = foodColors[i],
          );
        }
        break;

      case 'maternity_pathway':
      case 'newborn_breastfeeding':
      default:
        // Protective maternal-fetal cocoon rings with harmonic pulse
        final r = math.min(w, h) * 0.30;
        canvas.drawCircle(
          Offset(cx, cy),
          r + math.sin(phase) * 4.0,
          Paint()
            ..color = const Color(0xFFFDA4AF).withValues(alpha: 0.35),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r + math.sin(phase) * 4.0,
          Paint()
            ..color = const Color(0xFFFB7185)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r * 0.45,
          Paint()..color = const Color(0xFF5EEAD4),
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedInfoDiagramPainter oldDelegate) => true;
}
