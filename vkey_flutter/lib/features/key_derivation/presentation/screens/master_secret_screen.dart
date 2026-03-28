import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vkey_flutter/shared/widgets/glass_card.dart';
import 'package:vkey_flutter/shared/widgets/neon_button.dart';
import 'package:vkey_flutter/shared/widgets/stitch_input.dart';
import 'package:vkey_flutter/features/key_derivation/presentation/providers/vkey_provider.dart';

class MasterSecretScreen extends StatefulWidget {
  const MasterSecretScreen({super.key});

  @override
  State<MasterSecretScreen> createState() => _MasterSecretScreenState();
}

class _MasterSecretScreenState extends State<MasterSecretScreen> {
  final _passwordController = TextEditingController();
  final List<String> _pin = [];
  bool _isPasswordMode = false;
  bool _obscureText = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _isPasswordMode = !context.read<VKeyProvider>().usePin;
  }

  @override
  void dispose() {
    _passwordController.dispose();
    super.dispose();
  }

  void _handleKeyPress(String key) {
    setState(() {
      _error = null;
      if (key == 'backspace') {
        if (_pin.isNotEmpty) _pin.removeLast();
      } else if (_pin.length < 8) {
        _pin.add(key);
      }
    });
  }

  void _submit() async {
    final provider = context.read<VKeyProvider>();
    final secret = _isPasswordMode ? _passwordController.text : _pin.join();

    if (secret.isEmpty) {
      setState(() {
        _error = _isPasswordMode ? 'Password required' : 'PIN required';
      });
      return;
    }

    final success = provider.setMasterSecret(secret);
    if (success) {
      FocusScope.of(context).unfocus();
      _passwordController.clear();
      _pin.clear();
      final enableHistory = await _showHistoryDialog(context);
      if (mounted) {
        provider.setHistoryEnabled(enableHistory);
        Navigator.pushReplacementNamed(context, '/welcome');
      }
    } else {
      setState(() {
        _error = 'Failed to initialize session';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(_isPasswordMode ? 'MASTER PASSWORD' : 'SECURITY PIN'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: Column(
          children: [
            const SizedBox(height: 20),
            _buildInfoDisplay(colorScheme),
            const Spacer(),
            if (_isPasswordMode)
              _buildPasswordInput()
            else
              _buildPinDisplay(colorScheme),
            if (_error != null) ...[
              const SizedBox(height: 12),
              Text(
                _error!,
                style: GoogleFonts.spaceGrotesk(
                  color: colorScheme.error,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
            const Spacer(),
            if (!_isPasswordMode) _buildNumericKeypad(colorScheme),
            _buildActions(colorScheme),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoDisplay(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Text(
            _isPasswordMode
                ? 'Enter your master secret password.'
                : 'Enter your mental secret PIN.',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Combined with file hash for derivation.',
            style: Theme.of(context).textTheme.labelSmall,
          ),
        ],
      ),
    );
  }

  Widget _buildPinDisplay(ColorScheme colorScheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: List.generate(4, (index) {
        final isFilled = index < _pin.length;
        final primary = colorScheme.primary;
        return Container(
          margin: const EdgeInsets.symmetric(horizontal: 10),
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: isFilled ? primary : colorScheme.surfaceContainerHighest,
            border: Border.all(
              color: isFilled
                  ? primary
                  : colorScheme.outlineVariant.withValues(alpha: 0.3),
            ),
            boxShadow: isFilled
                ? [
                    BoxShadow(
                      color: primary.withValues(alpha: 0.6),
                      blurRadius: 10,
                      spreadRadius: 1,
                    ),
                  ]
                : null,
          ),
        );
      }),
    );
  }

  Widget _buildPasswordInput() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: StitchInput(
          controller: _passwordController,
          label: 'Master Secret',
          obscureText: _obscureText,
          prefixIcon: const Icon(Icons.key),
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _submit(),
          suffixIcon: IconButton(
            icon: Icon(_obscureText ? Icons.visibility : Icons.visibility_off),
            onPressed: () => setState(() => _obscureText = !_obscureText),
          ),
        ),
      ),
    );
  }

  Widget _buildNumericKeypad(ColorScheme colorScheme) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 20),
      child: Column(
        children: [
          for (var row in [
            [1, 2, 3],
            [4, 5, 6],
            [7, 8, 9],
          ])
            Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: row
                    .map((n) => _buildKey(n.toString(), colorScheme))
                    .toList(),
              ),
            ),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildKey('face', colorScheme, isIcon: true),
              _buildKey('0', colorScheme),
              _buildKey(
                'backspace',
                colorScheme,
                isIcon: true,
                color: colorScheme.error,
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildKey(
    String value,
    ColorScheme colorScheme, {
    bool isIcon = false,
    Color? color,
  }) {
    return InkWell(
      onTap: () {
        if (value == 'face') {
          // Biometric placeholder or action
        } else {
          _handleKeyPress(value);
        }
      },
      borderRadius: BorderRadius.circular(99),
      child: Container(
        width: 64,
        height: 64,
        alignment: Alignment.center,
        child: isIcon
            ? Icon(
                value == 'backspace' ? Icons.backspace_outlined : Icons.face,
                color: color ?? colorScheme.onSurfaceVariant,
              )
            : Text(
                value,
                style: GoogleFonts.plusJakartaSans(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: colorScheme.onSurface,
                ),
              ),
      ),
    );
  }

  Widget _buildActions(ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          NeonButton(
            width: double.infinity,
            onPressed: _submit,
            label: Text(_isPasswordMode ? 'UNLOCK VAULT' : 'CONFIRM PIN'),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: () {
              setState(() {
                _isPasswordMode = !_isPasswordMode;
                _error = null;
              });
              context.read<VKeyProvider>().setUsePin(!_isPasswordMode);
            },
            child: Text(
              _isPasswordMode ? 'USE PIN ACCESS' : 'USE PASSWORD ACCESS',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 10,
                color: colorScheme.secondary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<bool> _showHistoryDialog(BuildContext context) async {
    final colorScheme = Theme.of(context).colorScheme;
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (context) => AlertDialog(
            backgroundColor: Colors.transparent,
            contentPadding: EdgeInsets.zero,
            content: GlassCard(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.history, color: colorScheme.primary, size: 32),
                  const SizedBox(height: 16),
                  Text(
                    'SESSION HISTORY',
                    style: GoogleFonts.spaceGrotesk(
                      fontWeight: FontWeight.bold,
                      letterSpacing: 2.0,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    'Enable key derivation history for this session?',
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
                          label: const Text('NO'),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: NeonButton(
                          onPressed: () => Navigator.pop(context, true),
                          label: const Text('YES'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ) ??
        false;
  }
}
