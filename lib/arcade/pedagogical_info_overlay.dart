import 'dart:math' as math;
import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../audio/audio_service.dart';
import '../models/gastro_quest_content.dart';
import '../theme/capsule_theme.dart';

/// Fenêtre centrale dédiée aux Informations Pédagogiques intégrées en plein jeu.
/// Visuellement distincte des QCM : ambiance ambre/émeraude, transparence partielle
/// préservant la perception de la capsule dans l'estomac, schémas animés et mots-clés surlignés.
class PedagogicalInfoOverlay extends StatefulWidget {
  final GastroInfoCard info;
  final int encounterIndex;
  final VoidCallback onContinue;

  const PedagogicalInfoOverlay({
    super.key,
    required this.info,
    required this.encounterIndex,
    required this.onContinue,
  });

  @override
  State<PedagogicalInfoOverlay> createState() => _PedagogicalInfoOverlayState();
}

class _PedagogicalInfoOverlayState extends State<PedagogicalInfoOverlay>
    with TickerProviderStateMixin {
  late final AnimationController _enterController;
  late final AnimationController _diagramController;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;
  final AudioService _audio = AudioService();
  bool _exiting = false;

  @override
  void initState() {
    super.initState();
    _enterController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 380),
    );
    _scaleAnim = Tween<double>(begin: 0.90, end: 1.0).animate(
      CurvedAnimation(parent: _enterController, curve: Curves.easeOutBack),
    );
    _fadeAnim = CurvedAnimation(
      parent: _enterController,
      curve: Curves.easeOutCubic,
    );
    _enterController.forward();

    _diagramController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
    )..repeat();
  }

  @override
  void dispose() {
    _enterController.dispose();
    _diagramController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    if (_exiting) return;
    _exiting = true;
    _audio.playClick();
    await _enterController.reverse();
    if (mounted) {
      widget.onContinue();
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final bool isLandscape =
        media.size.width > media.size.height && media.size.width > 560;
    final bool isCompact = media.size.height < 450;

    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.enter): _handleContinue,
        const SingleActivator(LogicalKeyboardKey.space): _handleContinue,
      },
      child: Focus(
        autofocus: true,
        child: FadeTransition(
          opacity: _fadeAnim,
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 2.6, sigmaY: 2.6),
            child: Container(
              // Fond translucide léger pour conserver la présence visuelle du milieu gastrique et de la capsule
              color: const Color(0xFF0A2E4D).withValues(alpha: 0.36),
              child: SafeArea(
                child: Center(
                  child: ScaleTransition(
                    scale: _scaleAnim,
                    child: Container(
                      width: isLandscape
                          ? math.min(media.size.width * 0.84, 720)
                          : math.min(media.size.width * 0.92, 520),
                      constraints: BoxConstraints(
                        maxHeight: isLandscape
                            ? math.min(media.size.height * 0.84, 460)
                            : math.min(media.size.height * 0.86, 610),
                      ),
                      margin: EdgeInsets.symmetric(
                        horizontal: isCompact ? 10 : 18,
                        vertical: isCompact ? 6 : 12,
                      ),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color(0xFF0F4C5C),
                            Color(0xFF145E6E),
                            Color(0xFF0D3D52),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: const Color(0xFF34D399),
                          width: 2.2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF34D399).withValues(alpha: 0.28),
                            blurRadius: 24,
                            spreadRadius: 1,
                          ),
                          BoxShadow(
                            color: const Color(0xFF07253B).withValues(alpha: 0.45),
                            blurRadius: 22,
                            offset: const Offset(0, 10),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(21),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _buildHeader(isCompact),
                            Flexible(
                              child: isLandscape
                                  ? _buildLandscapeBody(isCompact)
                                  : _buildPortraitBody(isCompact),
                            ),
                            _buildFooter(isCompact),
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

  Widget _buildHeader(bool isCompact) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isCompact ? 14 : 18,
        vertical: isCompact ? 8 : 11,
      ),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0A3A47), Color(0xFF105563)],
        ),
        border: Border(
          bottom: BorderSide(
            color: const Color(0xFF5EEAD4).withValues(alpha: 0.4),
          ),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(7),
            decoration: BoxDecoration(
              color: const Color(0xFFFBBF24).withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(11),
              border: Border.all(
                color: const Color(0xFFFBBF24).withValues(alpha: 0.7),
              ),
            ),
            child: const Icon(
              Icons.menu_book_rounded,
              color: Color(0xFFFDE047),
              size: 18,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'SAVOIR MÉDICAL • À APPRENDRE',
                      style: GoogleFonts.plusJakartaSans(
                        color: const Color(0xFF5EEAD4),
                        fontSize: isCompact ? 9.8 : 10.8,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.75,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 1.5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFBBF24).withValues(alpha: 0.2),
                        borderRadius: BorderRadius.circular(7),
                        border: Border.all(
                          color: const Color(0xFFFBBF24).withValues(alpha: 0.65),
                        ),
                      ),
                      child: Text(
                        widget.info.badgeLabel,
                        style: GoogleFonts.orbitron(
                          color: const Color(0xFFFDE047),
                          fontSize: 9.2,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  widget.info.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: isCompact ? 14.5 : 16.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLandscapeBody(bool isCompact) {
    return Padding(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 12 : 16,
        isCompact ? 10 : 12,
        isCompact ? 12 : 16,
        isCompact ? 6 : 8,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Colonne Gauche (34%) : Schéma médical animé dédié
          Expanded(
            flex: 34,
            child: _buildSchemaPanel(isCompact),
          ),
          SizedBox(width: isCompact ? 10 : 14),
          // Colonne Droite (66%) : Texte structuré avec mots-clés lumineux
          Expanded(
            flex: 66,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.only(right: 4),
              child: _buildStructuredKnowledgeColumn(isCompact),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPortraitBody(bool isCompact) {
    return SingleChildScrollView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            height: 118,
            child: _buildSchemaPanel(isCompact),
          ),
          const SizedBox(height: 10),
          _buildStructuredKnowledgeColumn(isCompact),
        ],
      ),
    );
  }

  Widget _buildSchemaPanel(bool isCompact) {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0xFF0A3242),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFF2DD4BF).withValues(alpha: 0.45),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            widget.info.categoryLabel,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: GoogleFonts.plusJakartaSans(
              color: const Color(0xFF99F6E4),
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 6),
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

  Widget _buildStructuredKnowledgeColumn(bool isCompact) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          widget.info.leadSummary,
          style: GoogleFonts.inter(
            color: const Color(0xFFE0F2FE),
            fontSize: isCompact ? 12.2 : 13.4,
            fontWeight: FontWeight.w600,
            height: 1.38,
          ),
        ),
        SizedBox(height: isCompact ? 7 : 10),
        ...widget.info.structuredPoints.map(
          (segments) => Container(
            margin: EdgeInsets.only(bottom: isCompact ? 6 : 8),
            padding: EdgeInsets.symmetric(
              horizontal: isCompact ? 10 : 12,
              vertical: isCompact ? 7 : 9,
            ),
            decoration: BoxDecoration(
              color: const Color(0xFF0C3A4C),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF5EEAD4).withValues(alpha: 0.25),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Padding(
                  padding: EdgeInsets.only(top: 2),
                  child: Icon(
                    Icons.auto_awesome_rounded,
                    color: Color(0xFF34D399),
                    size: 14,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.inter(
                        color: CapsuleColors.textWhite,
                        fontSize: isCompact ? 12.0 : 13.2,
                        height: 1.36,
                        fontWeight: FontWeight.w500,
                      ),
                      children: segments
                          .map(
                            (seg) => TextSpan(
                              text: seg.text,
                              style: seg.highlight
                                  ? GoogleFonts.plusJakartaSans(
                                      color: const Color(0xFFFDE047),
                                      fontWeight: FontWeight.w900,
                                      backgroundColor:
                                          const Color(0xFFFBBF24).withValues(alpha: 0.14),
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
          ),
        ),
        Container(
          padding: EdgeInsets.symmetric(
            horizontal: 11,
            vertical: isCompact ? 6 : 8,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFF10594E),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: const Color(0xFF34D399).withValues(alpha: 0.65),
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(
                Icons.lightbulb_rounded,
                color: Color(0xFFFDE047),
                size: 16,
              ),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  widget.info.keyTakeaway,
                  style: GoogleFonts.plusJakartaSans(
                    color: const Color(0xFFECFDF5),
                    fontSize: isCompact ? 11.4 : 12.4,
                    fontWeight: FontWeight.w800,
                    height: 1.32,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFooter(bool isCompact) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        isCompact ? 12 : 16,
        isCompact ? 6 : 8,
        isCompact ? 12 : 16,
        isCompact ? 10 : 14,
      ),
      child: SizedBox(
        height: isCompact ? 40 : 48,
        child: ElevatedButton.icon(
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF34D399),
            foregroundColor: CapsuleColors.inkDark,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            elevation: 3,
          ),
          icon: const Icon(Icons.explore_rounded, size: 20),
          label: Text(
            'Continuer l\'exploration (+60 XP)',
            style: GoogleFonts.plusJakartaSans(
              fontSize: isCompact ? 13 : 14.5,
              fontWeight: FontWeight.w900,
            ),
          ),
          onPressed: _handleContinue,
        ),
      ),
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
