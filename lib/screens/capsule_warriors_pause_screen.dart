import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../audio/audio_service.dart';
import '../models/game_progress.dart';
import '../services/storage_service.dart';
import '../theme/capsule_theme.dart';
import 'capsule_warriors_settings_screen.dart';

class CapsuleWarriorsPauseScreen extends StatefulWidget {
  final int score;
  final int stageId;
  final GameProgress? progress;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback? onSettings;
  final VoidCallback onQuit;

  const CapsuleWarriorsPauseScreen({
    super.key,
    required this.score,
    required this.stageId,
    this.progress,
    required this.onResume,
    required this.onRestart,
    this.onSettings,
    required this.onQuit,
  });

  @override
  State<CapsuleWarriorsPauseScreen> createState() => _CapsuleWarriorsPauseScreenState();
}

class _CapsuleWarriorsPauseScreenState extends State<CapsuleWarriorsPauseScreen>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulseController;
  late final Animation<double> _pulseAnimation;
  final AudioService _audio = AudioService();
  final StorageService _storage = StorageService();
  late GameProgress _progress;

  @override
  void initState() {
    super.initState();
    _progress = widget.progress ?? _storage.currentProgress;
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  void _toggleMusic() {
    final next = !_progress.musicEnabled;
    setState(() => _progress.musicEnabled = next);
    _audio.setBgmEnabled(next);
    _storage.saveProgress(_progress);
    _audio.playClick();
  }

  void _toggleSfx() {
    final next = !_progress.sfxEnabled;
    setState(() => _progress.sfxEnabled = next);
    _audio.setSfxEnabled(next);
    _storage.saveProgress(_progress);
    if (next) _audio.playClick();
  }

  void _setMasterVolume(double val) {
    setState(() {
      _progress.masterVolume = val;
      if (val > 0.01 && _progress.isMuted) {
        _progress.isMuted = false;
        _audio.setMuted(false);
      }
    });
    _audio.setMasterVolume(val);
    _storage.saveProgress(_progress);
  }

  void _openSettings() {
    _audio.playClick();
    if (widget.onSettings != null) {
      widget.onSettings!();
    } else {
      Navigator.of(context).push(
        buildCapsuleRoute(
          CapsuleWarriorsSettingsScreen(
            onProgressReset: () {},
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = MediaQuery.of(context).size;
    final isCompact = size.height < 480;
    return Container(
      color: CapsuleColors.deepOcean.withValues(alpha: 0.86),
      child: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: 16, vertical: isCompact ? 10 : 20),
          child: Container(
            width: size.width < 460 ? size.width * 0.92 : 440,
            padding: EdgeInsets.symmetric(horizontal: isCompact ? 20 : 26, vertical: isCompact ? 16 : 24),
            decoration: BoxDecoration(
              color: CapsuleColors.oceanSurface.withValues(alpha: 0.96),
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: CapsuleColors.cyanGlow, width: 2),
              boxShadow: [
                BoxShadow(
                  color: CapsuleColors.cyanGlow.withValues(alpha: 0.25),
                  blurRadius: 26,
                ),
                const BoxShadow(color: Colors.black38, blurRadius: 18, offset: Offset(0, 8)),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Pulsing "EN PAUSE" Header
                ScaleTransition(
                  scale: _pulseAnimation,
                  child: Column(
                    children: [
                      Icon(
                        Icons.pause_circle_filled_rounded,
                        color: CapsuleColors.cyanGlow,
                        size: isCompact ? 38 : 48,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'EN PAUSE',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: isCompact ? 22 : 26,
                          fontWeight: FontWeight.w900,
                          letterSpacing: 3.0,
                          color: Colors.white,
                          shadows: [
                            Shadow(
                              color: CapsuleColors.cyanGlow.withValues(alpha: 0.7),
                              blurRadius: 14,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isCompact ? 10 : 14),

                // Current Score & Progress Info Box
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  decoration: BoxDecoration(
                    color: CapsuleColors.deepOcean.withValues(alpha: 0.78),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: CapsuleColors.cardBorder),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          Text(
                            'STAGE ACTUEL',
                            style: GoogleFonts.plusJakartaSans(
                              color: CapsuleColors.textSubtle,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Stage ${widget.stageId} / 7',
                            style: GoogleFonts.plusJakartaSans(
                              color: CapsuleColors.turquoise,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                      Container(width: 1, height: 28, color: CapsuleColors.cardBorder),
                      Column(
                        children: [
                          Text(
                            'SCORE COURANT',
                            style: GoogleFonts.plusJakartaSans(
                              color: CapsuleColors.textSubtle,
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.score} PTS',
                            style: GoogleFonts.plusJakartaSans(
                              color: CapsuleColors.gold,
                              fontSize: 14,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isCompact ? 10 : 12),

                // Inline Quick Audio Controls (Music ON/OFF, SFX ON/OFF, Volume)
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 12, vertical: isCompact ? 6 : 9),
                  decoration: BoxDecoration(
                    color: CapsuleColors.deepOcean.withValues(alpha: 0.65),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: CapsuleColors.cardBorder),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _buildAudioChip(
                              key: const Key('pause_music_toggle'),
                              icon: _progress.musicEnabled
                                  ? Icons.music_note_rounded
                                  : Icons.music_off_rounded,
                              label: _progress.musicEnabled ? 'Musique ON' : 'Musique OFF',
                              active: _progress.musicEnabled,
                              onTap: _toggleMusic,
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: _buildAudioChip(
                              key: const Key('pause_sfx_toggle'),
                              icon: _progress.sfxEnabled
                                  ? Icons.volume_up_rounded
                                  : Icons.volume_off_rounded,
                              label: _progress.sfxEnabled ? 'Effets ON' : 'Effets OFF',
                              active: _progress.sfxEnabled,
                              onTap: _toggleSfx,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(Icons.tune_rounded, color: CapsuleColors.cyanGlow, size: 15),
                          const SizedBox(width: 6),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 3.5,
                                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                              ),
                              child: Slider(
                                value: _progress.masterVolume.clamp(0.0, 1.0),
                                activeColor: CapsuleColors.turquoise,
                                inactiveColor: Colors.white24,
                                onChanged: _setMasterVolume,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 34,
                            child: Text(
                              '${(_progress.masterVolume * 100).round()}%',
                              textAlign: TextAlign.right,
                              style: GoogleFonts.orbitron(
                                color: CapsuleColors.textSubtle,
                                fontSize: 9.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                SizedBox(height: isCompact ? 10 : 14),

                // 4 Arcade Buttons: REPRENDRE, RECOMMENCER, PARAMÈTRES, QUITTER
                _buildPauseButton(
                  label: 'REPRENDRE',
                  icon: Icons.play_arrow_rounded,
                  isPrimary: true,
                  onTap: () {
                    _audio.playClick();
                    widget.onResume();
                  },
                ),
                const SizedBox(height: 10),

                _buildPauseButton(
                  label: 'RECOMMENCER',
                  icon: Icons.replay_rounded,
                  accentColor: CapsuleColors.dangerOrange,
                  onTap: () {
                    _audio.playClick();
                    widget.onRestart();
                  },
                ),
                const SizedBox(height: 10),

                _buildPauseButton(
                  label: 'PARAMÈTRES',
                  icon: Icons.settings_rounded,
                  accentColor: CapsuleColors.softViolet,
                  onTap: _openSettings,
                ),
                const SizedBox(height: 10),

                _buildPauseButton(
                  label: 'QUITTER',
                  icon: Icons.exit_to_app_rounded,
                  accentColor: CapsuleColors.dangerRed,
                  onTap: () {
                    _audio.playClick();
                    widget.onQuit();
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAudioChip({
    Key? key,
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    final accent = active ? CapsuleColors.mintGreen : CapsuleColors.coral;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        key: key,
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.65)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: accent, size: 15),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.plusJakartaSans(
                    color: Colors.white,
                    fontSize: 10.6,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPauseButton({
    required String label,
    required IconData icon,
    bool isPrimary = false,
    Color? accentColor,
    required VoidCallback onTap,
  }) {
    final effectiveColor = isPrimary ? CapsuleColors.cyanGlow : (accentColor ?? CapsuleColors.electricBlue);

    return Container(
      width: double.infinity,
      height: 46,
      decoration: BoxDecoration(
        color: isPrimary
            ? CapsuleColors.electricBlue
            : CapsuleColors.cardOcean.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isPrimary ? CapsuleColors.cyanGlow : effectiveColor.withValues(alpha: 0.65),
          width: isPrimary ? 2.0 : 1.3,
        ),
        boxShadow: isPrimary
            ? [
                BoxShadow(
                  color: CapsuleColors.cyanGlow.withValues(alpha: 0.35),
                  blurRadius: 14,
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: isPrimary ? Colors.white : effectiveColor, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: GoogleFonts.orbitron(
                  color: Colors.white,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
