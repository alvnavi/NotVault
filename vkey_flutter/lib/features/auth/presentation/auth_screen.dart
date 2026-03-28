import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vkey_flutter/shared/theme/app_theme.dart';
import 'package:vkey_flutter/shared/widgets/neon_button.dart';
import 'package:vkey_flutter/shared/widgets/glass_card.dart';
import 'package:vkey_flutter/shared/widgets/animated_hero_text.dart';
import 'package:vkey_flutter/features/key_derivation/presentation/providers/vkey_provider.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isCheckingSession = true;
  bool _hasSavedSession = false;

  @override
  void initState() {
    super.initState();
    _checkSession();
  }

  Future<void> _checkSession() async {
    final provider = context.read<VKeyProvider>();
    final hasSession = await provider.hasSavedSession();
    if (mounted) {
      setState(() {
        _hasSavedSession = hasSession;
        _isCheckingSession = false;
      });
    }
  }

  Future<void> _resumeSession() async {
    final provider = context.read<VKeyProvider>();
    final success = await provider.loadSession();
    if (success && mounted) {
      Navigator.pushReplacementNamed(context, '/welcome');
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: Stack(
        children: [
          _buildBackground(colorScheme),
          SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight:
                      MediaQuery.of(context).size.height -
                      MediaQuery.of(context).padding.top -
                      MediaQuery.of(context).padding.bottom,
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const SizedBox(height: 48),
                    _buildLogo(colorScheme),
                    const SizedBox(height: 24),
                    FittedBox(
                      child: Text(
                        'NotVault',
                        style: GoogleFonts.plusJakartaSans(
                          fontSize: 36,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 8,
                          color: colorScheme.onSurface,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    const AnimatedHeroText(
                      text: 'your passwords anywhere instantly',
                      fontSize: 16,
                      fontWeight: FontWeight.w500,
                    ),
                    const SizedBox(height: 48),
                    GlassCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          NeonButton(
                            width: double.infinity,
                            onPressed: () =>
                                Navigator.pushNamed(context, '/file_selection'),
                            label: const Text('NEW SECURE SESSION'),
                            icon: Icons.add_moderator,
                          ),
                          if (_isCheckingSession) ...[
                            const SizedBox(height: 16),
                            SizedBox(
                              height: 2,
                              child: LinearProgressIndicator(
                                backgroundColor:
                                    colorScheme.surfaceContainerHigh,
                                color: colorScheme.primary.withValues(
                                  alpha: 0.3,
                                ),
                              ),
                            ),
                          ] else if (_hasSavedSession) ...[
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                Expanded(
                                  child: Divider(
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                  ),
                                  child: Text(
                                    'OR',
                                    style: GoogleFonts.spaceGrotesk(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                      color: colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.5),
                                    ),
                                  ),
                                ),
                                Expanded(
                                  child: Divider(
                                    color: colorScheme.outlineVariant
                                        .withValues(alpha: 0.3),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            NeonButton(
                              width: double.infinity,
                              isPrimary: false,
                              onPressed: _resumeSession,
                              label: const Text('RESUME SESSION'),
                              icon: Icons.fingerprint,
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 48),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackground(ColorScheme colorScheme) {
    return Container(
      decoration: BoxDecoration(
        color: AppTheme.background,
        gradient: RadialGradient(
          center: Alignment.topRight,
          radius: 1.5,
          colors: [
            colorScheme.primary.withValues(alpha: 0.1),
            AppTheme.background,
          ],
        ),
      ),
    );
  }

  Widget _buildLogo(ColorScheme colorScheme) {
    return Container(
      width: 120,
      height: 120,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: colorScheme.primary.withValues(alpha: 0.2),
            blurRadius: 40,
            spreadRadius: 10,
          ),
        ],
      ),
      child: Center(
        child: Icon(Icons.shield_rounded, size: 72, color: colorScheme.primary),
      ),
    );
  }
}
