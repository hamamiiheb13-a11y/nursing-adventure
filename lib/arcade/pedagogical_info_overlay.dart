import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../audio/audio_service.dart';
import '../models/gastro_quest_content.dart';
import '../theme/capsule_theme.dart';

/// Panneau éducatif central plein confort dédié aux Informations Pédagogiques.
/// - Design lumineux médical (cartes givrées claires, encre marine haute lisibilité).
/// - Aucun texte coupé : polices confortables, hauteur adaptative, scroll interne discret uniquement si nécessaire.
/// - Compte à rebours OBLIGATOIRE de exactement 15 secondes APRÈS la fin de l'animation d'entrée.
/// - Le bouton « Continuer l'exploration » est strictement DÉSACTIVÉ pendant les 15 secondes.
/// - Fermeture automatique fluide et reprise du jeu à 0s.
/// - Met automatiquement le compte à rebours en pause si le jeu est en pause ou si l'onglet devient inactif.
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
  final ScrollController _scrollController = ScrollController();
  final AudioService _audio = AudioService();

  Timer? _autoDismissTimer;
  bool _exiting = false;
  bool _countdownStarted = false;
  bool _isLifecycleResumed = true;
  bool _userPausedCountdown = false;
  int _remainingMs = _autoDismissTotalMs;

  bool get _isLocked => _remainingMs > 0;

  bool get _isCountdownPaused =>
      !_isLifecycleResumed || widget.isPaused || _userPausedCountdown;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 580),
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
        _autoCloseAndResume();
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
      _countdownStarted = false;
      _userPausedCountdown = false;
      _exiting = false;
      _remainingMs = _autoDismissTotalMs;
      if (_scrollController.hasClients) {
        _scrollController.jumpTo(0);
      }
      _enterController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoDismissTimer?.cancel();
    _enterController.removeStatusListener(_onEnterStatusChanged);
    _enterController.dispose();
    _diagramController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _autoCloseAndResume() async {
    if (_exiting || _remainingMs > 0) return;
    _exiting = true;
    _autoDismissTimer?.cancel();
    _audio.playExplanationOpen();
    await _enterController.reverse();
    if (mounted) {
      widget.onContinue();
    }
  }

  Widget _staggerCard(int index, Widget child) {
    final start = (0.12 + index * 0.10).clamp(0.0, 0.58);
    final end = (start + 0.36).clamp(0.0, 1.0);
    final anim = CurvedAnimation(
      parent: _enterController,
      curve: Interval(start, end, curve: Curves.easeOutCubic),
    );
    return FadeTransition(
      opacity: anim,
      child: SlideTransition(
        position: Tween<Offset>(
          begin: const Offset(0.0, 0.05),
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
        media.size.width > media.size.height && media.size.width > 600;
    final bool isCompactH = media.size.height < 460;
    final bool isNarrow = media.size.width < 520;

    return PopScope(
      // Empêche toute fermeture anticipée via bouton retour tant que les 15s ne sont pas écoulées
      canPop: !_isLocked,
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
                          : math.min(media.size.width * 0.96, 660),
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
                        border: Border.all(
                          color: const Color(0xFF2DD4BF),
                          width: 2.4,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF0EA5E9).withValues(alpha: 0.24),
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
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(isCompactH, isNarrow),
                            Flexible(
                              child: Scrollbar(
                                controller: _scrollController,
                                thumbVisibility: isCompactH,
                                child: SingleChildScrollView(
                                  controller: _scrollController,
                                  physics: const BouncingScrollPhysics(),
                                  padding: EdgeInsets.fromLTRB(
                                    isCompactH ? 14 : 22,
                                    isCompactH ? 12 : 18,
                                    isCompactH ? 14 : 22,
                                    isCompactH ? 10 : 16,
                                  ),
                                  child: isLandscape
                                      ? _buildLandscapeContent(isCompactH)
                                      : _buildPortraitContent(isNarrow),
                                ),
                              ),
                            ),
                            _buildFooter(isCompactH, isNarrow),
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

  Widget _buildHeader(bool isCompactH, bool isNarrow) {
    final double ratio = (_remainingMs / _autoDismissTotalMs).clamp(0.0, 1.0);
    final int secondsLeft = (_remainingMs / 1000).ceil().clamp(0, 15);
    final bool urgent = _countdownStarted && secondsLeft <= 4 && !_isCountdownPaused;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompactH || isNarrow ? 13 : 22,
        vertical: isCompactH ? 8 : 13,
      ),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E7490), Color(0xFF0D9488)],
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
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
              Icons.menu_book_rounded,
              color: const Color(0xFFFEF08A),
              size: isCompactH ? 18 : 23,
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
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'SAVOIR MÉDICAL • À APPRENDRE',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFFCCFBF1),
                        fontSize: isCompactH ? 10.0 : 11.2,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.7,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF08A),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        widget.info.badgeLabel,
                        style: GoogleFonts.orbitron(
                          color: const Color(0xFF0C3154),
                          fontSize: isCompactH ? 9.0 : 9.8,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  widget.info.title,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: isCompactH ? 15.5 : (isNarrow ? 16.5 : 21.0),
                    fontWeight: FontWeight.w900,
                    height: 1.18,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Anneau animé de compte à rebours (clic = pause/reprise de la lecture uniquement)
          Tooltip(
            message: _isCountdownPaused
                ? 'Reprendre le compte à rebours'
                : 'Mettre la lecture en pause',
            child: InkWell(
              key: const ValueKey('info_countdown_pill'),
              borderRadius: BorderRadius.circular(30),
              onTap: () {
                _audio.playClick();
                setState(() => _userPausedCountdown = !_userPausedCountdown);
              },
              child: _CountdownRingBadge(
                progress: ratio,
                secondsLeft: _countdownStarted ? secondsLeft : 15,
                isPaused: _isCountdownPaused,
                isUrgent: urgent,
                size: isCompactH ? 42 : 48,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeContent(bool isCompactH) {
    final points = widget.info.structuredPoints;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Colonne gauche : Illustration animée + Résumé introductif
        Expanded(
          flex: 34,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _staggerCard(0, _buildSchemaPanel(isCompactH: isCompactH)),
              SizedBox(height: isCompactH ? 10 : 14),
              _staggerCard(1, _buildLeadSummaryCard(isCompactH)),
            ],
          ),
        ),
        SizedBox(width: isCompactH ? 14 : 20),
        // Colonne droite : Points clés numérotés + À retenir
        Expanded(
          flex: 66,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ...List.generate(points.length, (idx) {
                return Padding(
                  padding: EdgeInsets.only(bottom: isCompactH ? 8 : 11),
                  child: _staggerCard(
                    idx + 2,
                    _buildPointCard(points[idx], index: idx, isCompactH: isCompactH),
                  ),
                );
              }),
              const SizedBox(height: 2),
              _staggerCard(points.length + 2, _buildTakeawayCard(isCompactH)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPortraitContent(bool isNarrow) {
    final points = widget.info.structuredPoints;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        _staggerCard(0, _buildSchemaPanel(isCompactH: true, horizontalBanner: true)),
        const SizedBox(height: 11),
        _staggerCard(1, _buildLeadSummaryCard(isNarrow)),
        const SizedBox(height: 11),
        ...List.generate(points.length, (idx) {
          return Padding(
            padding: const EdgeInsets.only(bottom: 9),
            child: _staggerCard(
              idx + 2,
              _buildPointCard(points[idx], index: idx, isCompactH: isNarrow),
            ),
          );
        }),
        const SizedBox(height: 2),
        _staggerCard(points.length + 2, _buildTakeawayCard(isNarrow)),
      ],
    );
  }

  Widget _buildSchemaPanel({
    required bool isCompactH,
    bool horizontalBanner = false,
  }) {
    return Container(
      padding: EdgeInsets.all(isCompactH ? 11 : 15),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF0E6D8C), Color(0xFF148EA1)],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFF5EEAD4),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0E7490).withValues(alpha: 0.16),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: horizontalBanner
          ? Row(
              children: [
                SizedBox(
                  width: 96,
                  height: 70,
                  child: AnimatedBuilder(
                    animation: _diagramController,
                    builder: (context, _) => CustomPaint(
                      painter: _AnimatedInfoDiagramPainter(
                        diagramType: widget.info.diagramType,
                        t: _diagramController.value,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    widget.info.categoryLabel,
                    style: GoogleFonts.plusJakartaSans(
                      color: Colors.white,
                      fontSize: 12.2,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      height: 1.25,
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
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFFCCFBF1),
                    fontSize: isCompactH ? 10.6 : 11.4,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.65,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: isCompactH ? 108 : 156,
                  child: AnimatedBuilder(
                    animation: _diagramController,
                    builder: (context, _) => CustomPaint(
                      painter: _AnimatedInfoDiagramPainter(
                        diagramType: widget.info.diagramType,
                        t: _diagramController.value,
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildLeadSummaryCard(bool isCompact) {
    return Container(
      padding: EdgeInsets.all(isCompact ? 11 : 14),
      decoration: BoxDecoration(
        color: CapsuleColors.frostCard,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: CapsuleColors.frostBorder, width: 1.3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 2),
            child: Icon(
              Icons.info_rounded,
              color: Color(0xFF0284C7),
              size: 18,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              widget.info.leadSummary,
              style: GoogleFonts.inter(
                color: CapsuleColors.inkDark,
                fontSize: isCompact ? 12.6 : 14.0,
                fontWeight: FontWeight.w600,
                height: 1.40,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPointCard(
    List<GastroInfoSegment> segments, {
    required int index,
    required bool isCompactH,
  }) {
    const badgeColors = [
      Color(0xFF0D9488),
      Color(0xFF0284C7),
      Color(0xFFD97706),
    ];
    const tintBgs = [
      Color(0xFFF0FDFA),
      Color(0xFFF0F9FF),
      Color(0xFFFFFBEB),
    ];
    final accent = badgeColors[index % badgeColors.length];
    final tintBg = tintBgs[index % tintBgs.length];

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompactH ? 12 : 16,
        vertical: isCompactH ? 10 : 13,
      ),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: accent.withValues(alpha: 0.36),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0C3154).withValues(alpha: 0.05),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: isCompactH ? 24 : 28,
            height: isCompactH ? 24 : 28,
            margin: const EdgeInsets.only(top: 1),
            decoration: BoxDecoration(
              color: tintBg,
              borderRadius: BorderRadius.circular(9),
              border: Border.all(color: accent.withValues(alpha: 0.7), width: 1.3),
            ),
            child: Center(
              child: Text(
                '${index + 1}',
                style: GoogleFonts.orbitron(
                  color: accent,
                  fontSize: isCompactH ? 10.6 : 12.0,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: RichText(
              text: TextSpan(
                style: GoogleFonts.inter(
                  color: CapsuleColors.inkDark,
                  fontSize: isCompactH ? 13.0 : 14.8,
                  height: 1.42,
                  fontWeight: FontWeight.w500,
                ),
                children: segments
                    .map(
                      (seg) => TextSpan(
                        text: seg.text,
                        style: seg.highlight
                            ? GoogleFonts.plusJakartaSans(
                                color: CapsuleColors.frostHighlightInk,
                                fontWeight: FontWeight.w800,
                                backgroundColor: CapsuleColors.frostHighlightBg,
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
  }

  Widget _buildTakeawayCard(bool isCompactH) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompactH ? 12 : 16,
        vertical: isCompactH ? 10 : 13,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFECFDF5), Color(0xFFE6FBF7)],
        ),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color(0xFF10B981),
          width: 1.6,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: Color(0xFF047857),
              size: 19,
            ),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'À RETENIR',
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFF047857),
                    fontSize: 10.6,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.info.keyTakeaway,
                  style: GoogleFonts.plusJakartaSans(
                    color: CapsuleColors.frostMintInk,
                    fontSize: isCompactH ? 12.8 : 14.2,
                    fontWeight: FontWeight.w800,
                    height: 1.36,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(bool isCompactH, bool isNarrow) {
    final double ratio = (_remainingMs / _autoDismissTotalMs).clamp(0.0, 1.0);
    final int secondsLeft = (_remainingMs / 1000).ceil().clamp(0, 15);
    final bool locked = _isLocked;
    final bool urgent = _countdownStarted && secondsLeft <= 4 && !_isCountdownPaused;
    final String statusText = _isCountdownPaused
        ? 'Lecture en pause — le compte à rebours reprendra automatiquement.'
        : (locked
            ? 'Lecture obligatoire : fermeture automatique dans ${secondsLeft}s.'
            : 'Reprise de l\'exploration...');

    final buttonLabel = locked
        ? 'Continuer l\'exploration (${_countdownStarted ? secondsLeft : 15}s)'
        : 'Continuer l\'exploration (+60 XP)';

    return Column(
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
            widthFactor: ratio,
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
                    statusText,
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
                  constraints: BoxConstraints(minWidth: isNarrow ? 0 : 275),
                  child: SizedBox(
                    height: isCompactH ? 40 : 48,
                    child: ElevatedButton.icon(
                      key: const ValueKey('info_continue_button'),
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
                        locked ? Icons.lock_rounded : Icons.explore_rounded,
                        size: 18,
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
  }
}

class _CountdownRingBadge extends StatelessWidget {
  final double progress;
  final int secondsLeft;
  final bool isPaused;
  final bool isUrgent;
  final double size;

  const _CountdownRingBadge({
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
            painter: _RingCountdownPainter(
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

class _RingCountdownPainter extends CustomPainter {
  final double progress;
  final Color color;
  final Color trackColor;

  const _RingCountdownPainter({
    required this.progress,
    required this.color,
    required this.trackColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (size.width / 2) - 3.5;
    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5;
    canvas.drawCircle(center, radius, trackPaint);

    final fgPaint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.8
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      math.pi * 2 * progress.clamp(0.0, 1.0),
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _RingCountdownPainter oldDelegate) =>
      oldDelegate.progress != progress || oldDelegate.color != color;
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
        final villiPaint = Paint()
          ..color = const Color(0xFF99F6E4)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 3.4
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
            7.0,
            Paint()..color = const Color(0xFF7DD3FC),
          );
        }
        break;

      case 'skin_protection':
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
              ..color = const Color(0xFFFEF08A)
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
          Paint()..color = const Color(0xFF6EE7B7).withValues(alpha: 0.35),
        );
        canvas.drawPath(
          shield,
          Paint()
            ..color = const Color(0xFF6EE7B7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        break;

      case 'crp_biomarker':
        final barColor = Paint()..color = const Color(0xFFFDA4AF);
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
            ..color = const Color(0xFFFEF08A)
            ..strokeWidth = 2.4,
        );
        break;

      case 'iron_fatigue':
        for (int i = 0; i < 3; i++) {
          final rx = w * (0.28 + i * 0.22);
          final ry = cy + math.sin(phase + i * 1.4) * 14.0;
          canvas.drawCircle(
            Offset(rx, ry),
            15.0,
            Paint()..color = const Color(0xFFFB7185).withValues(alpha: 0.85),
          );
          canvas.drawCircle(
            Offset(rx, ry),
            5.8,
            Paint()..color = const Color(0xFFFEF08A),
          );
        }
        break;

      case 'colonoscopy_watch':
        canvas.drawPath(
          Path()
            ..moveTo(w * 0.12, h * 0.72)
            ..quadraticBezierTo(cx, h * 0.20, w * 0.88, h * 0.68),
          Paint()
            ..color = const Color(0xFFFECDD3).withValues(alpha: 0.80)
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
            ..color = const Color(0xFF67E8F9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0,
        );
        break;

      case 'remission_vs_cure':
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
            ..color = const Color(0xFF6EE7B7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.4,
        );
        canvas.drawCircle(
          Offset(cx, cy),
          math.min(w, h) * 0.34 + math.sin(phase) * 2.5,
          Paint()
            ..color = const Color(0xFF99F6E4).withValues(alpha: 0.55)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        break;

      case 'nutrition_balance':
        final r = math.min(w, h) * 0.30;
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()..color = const Color(0xFF67E8F9).withValues(alpha: 0.25),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..color = const Color(0xFF6EE7B7)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.8,
        );
        final foodColors = [
          const Color(0xFF6EE7B7),
          const Color(0xFFFDE047),
          const Color(0xFF7DD3FC),
          const Color(0xFFFDA4AF),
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
        final r = math.min(w, h) * 0.30;
        canvas.drawCircle(
          Offset(cx, cy),
          r + math.sin(phase) * 4.0,
          Paint()..color = const Color(0xFFFECDD3).withValues(alpha: 0.35),
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r + math.sin(phase) * 4.0,
          Paint()
            ..color = const Color(0xFFFDA4AF)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.6,
        );
        canvas.drawCircle(
          Offset(cx, cy),
          r * 0.45,
          Paint()..color = const Color(0xFF99F6E4),
        );
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _AnimatedInfoDiagramPainter oldDelegate) =>
      oldDelegate.t != t || oldDelegate.diagramType != diagramType;
}
