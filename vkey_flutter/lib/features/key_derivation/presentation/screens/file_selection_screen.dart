import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:file_picker/file_picker.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vkey_flutter/shared/widgets/glass_card.dart';
import 'package:vkey_flutter/shared/widgets/neon_button.dart';
import 'package:vkey_flutter/features/key_derivation/presentation/providers/vkey_provider.dart';

class FileSelectionScreen extends StatelessWidget {
  const FileSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('ENTROPY ANCHOR'), centerTitle: true),
      body: Consumer<VKeyProvider>(
        builder: (context, provider, child) {
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildInfoCard(context),
                const SizedBox(height: 32),
                _buildFilePicker(context, provider),
                if (provider.state.filePath != null) ...[
                  const SizedBox(height: 24),
                  _buildSelectedFile(context, provider),
                  const Spacer(),
                  _buildContinueButton(context),
                ] else
                  const Spacer(),
                const SizedBox(height: 20),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildInfoCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.folder_open, color: colorScheme.primary, size: 24),
              const SizedBox(width: 12),
              Text(
                'SECURITY ANCHOR',
                style: GoogleFonts.spaceGrotesk(
                  fontWeight: FontWeight.bold,
                  letterSpacing: 2.0,
                  color: colorScheme.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Select a local file to serve as your entropy anchor. Its unique hash will be fused with your master secret at the quantum level to derive your keys.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFilePicker(BuildContext context, VKeyProvider provider) {
    return NeonButton(
      width: double.infinity,
      onPressed: () async {
        final result = await FilePicker.platform.pickFiles();
        if (result != null && result.files.single.path != null) {
          await provider.selectFile(result.files.single.path!);
        }
      },
      icon: Icons.file_upload_outlined,
      label: const Text('PICK ANCHOR FILE'),
    );
  }

  Widget _buildSelectedFile(BuildContext context, VKeyProvider provider) {
    final colorScheme = Theme.of(context).colorScheme;
    final fileName = provider.state.filePath?.split('/').last ?? '';
    final hashHex =
        provider.state.fileHash
            ?.map((b) => b.toRadixString(16).padLeft(2, '0'))
            .join() ??
        '';

    return GlassCard(
      padding: const EdgeInsets.all(20),
      hasInnerGlow: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.check_circle_outline,
                color: colorScheme.tertiary,
                size: 20,
              ),
              const SizedBox(width: 12),
              Text(
                'FILE VERIFIED',
                style: GoogleFonts.spaceGrotesk(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.tertiary,
                  letterSpacing: 1.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            fileName,
            style: GoogleFonts.manrope(
              fontWeight: FontWeight.bold,
              fontSize: 16,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'BLAKE3: ${hashHex.substring(0, 32)}...',
            style: GoogleFonts.spaceGrotesk(
              fontSize: 10,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildContinueButton(BuildContext context) {
    return NeonButton(
      width: double.infinity,
      onPressed: () {
        Navigator.pushNamed(context, '/master_secret');
      },
      label: const Text('INITIALIZE DERIVATION'),
      icon: Icons.arrow_forward,
    );
  }
}
