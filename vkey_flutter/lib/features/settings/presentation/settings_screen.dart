import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../shared/theme/app_theme.dart';
import '../../../shared/widgets/glass_card.dart';
import '../../../shared/widgets/neon_button.dart';
import '../../key_derivation/presentation/providers/vkey_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('SETTINGS'), centerTitle: true),
      body: Consumer<VKeyProvider>(
        builder: (context, provider, child) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            children: [
              _buildThemePicker(context, provider),
              const SizedBox(height: 24),
              _buildSectionHeader(context, 'CRYPTO CONFIG'),
              _buildKeyLengthSetting(context, provider),
              const SizedBox(height: 24),
              _buildSectionHeader(context, 'PREFERENCES'),
              _buildClipboardSetting(context, provider),
              const SizedBox(height: 12),
              _buildPasswordStandardSetting(context, provider),
              const SizedBox(height: 12),
              _buildHistorySetting(context, provider),
              const SizedBox(height: 12),
              _buildSanitizeSetting(context, provider),
              const SizedBox(height: 24),
              Text(
                'NotVault - SECURE SETTINGS',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2,
                  color: colorScheme.primary,
                ),
              ),
              const SizedBox(height: 24),
              _buildWipeDataButton(context, colorScheme),
              const SizedBox(height: 20),
            ],
          );
        },
      ),
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 12),
      child: Text(
        title,
        style: GoogleFonts.spaceGrotesk(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          letterSpacing: 2.0,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _buildThemePicker(BuildContext context, VKeyProvider provider) {
    final palettes = [
      AppTheme.neonGreen,
      AppTheme.pastelPurple,
      AppTheme.cyberOrange,
      AppTheme.electricBlue,
      AppTheme.softRose,
    ];

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.palette_outlined,
                color: Theme.of(context).colorScheme.primary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'Color Palette',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: Theme.of(context).colorScheme.onSurface,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: palettes.map((color) {
              final isSelected = provider.accentColor.value == color.value;
              return GestureDetector(
                onTap: () => provider.setAccentColor(color),
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: isSelected
                        ? Border.all(color: Colors.white, width: 3)
                        : null,
                    boxShadow: isSelected
                        ? [
                            BoxShadow(
                              color: color.withValues(alpha: 0.5),
                              blurRadius: 10,
                            ),
                          ]
                        : null,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),
          Text(
            'Select a preset or customize your vault\'s glow.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
        ],
      ),
    );
  }

  Widget _buildKeyLengthSetting(BuildContext context, VKeyProvider provider) {
    final colorScheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.straighten, color: colorScheme.primary, size: 20),
              const SizedBox(width: 12),
              Text(
                'Key Length',
                style: GoogleFonts.plusJakartaSans(
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '${provider.keyLength} bits',
                style: GoogleFonts.spaceGrotesk(
                  color: colorScheme.primary,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Slider(
            value: provider.keyLength.toDouble(),
            min: 16,
            max: 64,
            divisions: 12,
            activeColor: colorScheme.primary,
            onChanged: (value) => provider.setKeyLength(value.toInt()),
          ),
        ],
      ),
    );
  }

  Widget _buildClipboardSetting(BuildContext context, VKeyProvider provider) {
    return _buildSettingTile(
      context,
      icon: Icons.content_paste,
      title: 'Clipboard Auto-Clear',
      value: provider.clipboardAutoClear,
      onChanged: (val) => provider.setClipboardAutoClear(val),
    );
  }

  Widget _buildPasswordStandardSetting(
    BuildContext context,
    VKeyProvider provider,
  ) {
    return _buildSettingTile(
      context,
      icon: Icons.text_fields,
      title: 'Standard Password',
      value: provider.standardPassword,
      onChanged: (val) => provider.setStandardPassword(val),
    );
  }

  Widget _buildHistorySetting(BuildContext context, VKeyProvider provider) {
    return _buildSettingTile(
      context,
      icon: Icons.history,
      title: 'Enable Session History',
      value: provider.historyEnabled,
      onChanged: (val) => provider.setHistoryEnabled(val),
    );
  }

  Widget _buildSanitizeSetting(BuildContext context, VKeyProvider provider) {
    return _buildSettingTile(
      context,
      icon: Icons.cleaning_services_outlined,
      title: 'Sanitize Context (Trim/Lower)',
      value: provider.sanitizeContext,
      onChanged: (val) => provider.setSanitizeContext(val),
    );
  }

  Widget _buildSettingTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final colorScheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Row(
        children: [
          Icon(icon, color: colorScheme.secondary, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              title,
              style: GoogleFonts.manrope(
                fontWeight: FontWeight.w500,
                color: colorScheme.onSurface,
              ),
            ),
          ),
          Switch(
            value: value,
            activeColor: colorScheme.primary,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildWipeDataButton(BuildContext context, ColorScheme colorScheme) {
    return NeonButton(
      isPrimary: false,
      onPressed: () => _showWipeConfirmation(context),
      label: Text(
        'WIPE ALL DATA',
        style: GoogleFonts.spaceGrotesk(color: colorScheme.error),
      ),
      icon: Icons.delete_forever,
    );
  }

  Future<void> _showWipeConfirmation(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.transparent,
        contentPadding: EdgeInsets.zero,
        content: GlassCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.warning_amber_rounded,
                color: colorScheme.error,
                size: 48,
              ),
              const SizedBox(height: 16),
              Text(
                'WIPE ALL DATA',
                style: GoogleFonts.spaceGrotesk(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                  color: colorScheme.error,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'This will permanently delete session history, saved preferences, and all generated keys. This action cannot be undone.',
                textAlign: TextAlign.center,
                style: GoogleFonts.manrope(
                  fontSize: 13,
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: NeonButton(
                      isPrimary: false,
                      onPressed: () => Navigator.pop(context, false),
                      label: const Text('CANCEL'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: NeonButton(
                      onPressed: () => Navigator.pop(context, true),
                      label: const Text('WIPE'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed == true && context.mounted) {
      await context.read<VKeyProvider>().wipeAllData();
      if (context.mounted) {
        Navigator.pushNamedAndRemoveUntil(context, '/', (route) => false);
      }
    }
  }
}
