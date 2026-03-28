import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vkey_flutter/shared/theme/app_theme.dart';
import 'package:vkey_flutter/features/key_derivation/presentation/providers/vkey_provider.dart';
import 'package:vkey_flutter/shared/widgets/glass_card.dart';
import 'package:vkey_flutter/shared/widgets/neon_button.dart';
import 'package:vkey_flutter/shared/widgets/stitch_input.dart';
import 'package:vkey_flutter/features/key_derivation/presentation/widgets/icon_selection_dialog.dart';
import 'package:vkey_flutter/shared/utils/icon_registry.dart';

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  String _selectedCategory = 'ALL';
  final _contextController = TextEditingController();
  final _newCategoryController = TextEditingController();
  DerivedKey? _lastDerived;
  String _suggestedIconKey = 'mi-key';
  bool _showResult = false;

  IconData _getIcon(String? iconKey) {
    return IconRegistry.getIcon(iconKey);
  }

  @override
  void initState() {
    super.initState();
    _contextController.addListener(_onContextChanged);
  }

  void _onContextChanged() {
    final text = _contextController.text.toLowerCase();
    String suggestedKey = 'mi-key'; // Default to key

    if (text.contains('google'))
      suggestedKey = 'fa-google';
    else if (text.contains('facebook') || text.contains(' fb '))
      suggestedKey = 'fa-facebook';
    else if (text.contains('apple'))
      suggestedKey = 'fa-apple';
    else if (text.contains('github'))
      suggestedKey = 'fa-github';
    else if (text.contains('discord'))
      suggestedKey = 'fa-discord';
    else if (text.contains('instagram') || text.contains('ig'))
      suggestedKey = 'fa-instagram';
    else if (text.contains('telegram') || text.contains(' tg '))
      suggestedKey = 'fa-telegram';
    else if (text.contains('twitter') || text.contains(' x '))
      suggestedKey = 'fa-x-twitter';
    else if (text.contains('amazon'))
      suggestedKey = 'fa-amazon';
    else if (text.contains('spotify'))
      suggestedKey = 'fa-spotify';
    else if (text.contains('slack'))
      suggestedKey = 'fa-slack';
    else if (text.contains('reddit'))
      suggestedKey = 'fa-reddit';
    else if (text.contains('steam'))
      suggestedKey = 'fa-steam';
    else if (text.contains('twitch'))
      suggestedKey = 'fa-twitch';
    else if (text.contains('microsoft') ||
        text.contains('outlook') ||
        text.contains('azure'))
      suggestedKey = 'fa-microsoft';
    else if (text.contains('linkedin'))
      suggestedKey = 'fa-linkedin';
    else if (text.contains('bank') ||
        text.contains('card') ||
        text.contains('pay') ||
        text.contains('wallet'))
      suggestedKey = 'mi-bank';
    else if (text.contains('mail') || text.contains('email'))
      suggestedKey = 'mi-mail';
    else if (text.contains('github') ||
        text.contains('term') ||
        text.contains('code'))
      suggestedKey = 'mi-terminal';
    else if (text.contains('vpn') || text.contains('ssh'))
      suggestedKey = 'mi-vpn-key';
    else if (text.contains('.') || text.contains('http'))
      suggestedKey = 'mi-language';

    if (suggestedKey != _suggestedIconKey) {
      setState(() {
        _suggestedIconKey = suggestedKey;
      });
    }
  }

  @override
  void dispose() {
    _contextController.removeListener(_onContextChanged);
    _contextController.dispose();
    _newCategoryController.dispose();
    super.dispose();
  }

  Future<void> _deriveKey(VKeyProvider provider) async {
    if (_contextController.text.isEmpty) return;
    final derived = await provider.deriveKey(
      _contextController.text,
      category: _selectedCategory,
      iconKey: _suggestedIconKey,
    );
    _contextController.clear();
    if (mounted) {
      setState(() {
        _lastDerived = derived;
        _showResult = true;
      });
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('KEY DERIVED SUCCESSFULLY')));
    }
  }

  void _showAddCategoryDialog(VKeyProvider provider) {
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.symmetric(horizontal: 40),
        child: GlassCard(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              StitchInput(
                controller: _newCategoryController,
                label: 'NEW CATEGORY',
                hint: 'e.g., SOCIAL, WORK',
                textInputAction: TextInputAction.done,
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    provider.addCategory(value);
                    _newCategoryController.clear();
                    Navigator.pop(context);
                    FocusScope.of(context).unfocus();
                  }
                },
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(
                      'CANCEL',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      if (_newCategoryController.text.trim().isNotEmpty) {
                        provider.addCategory(_newCategoryController.text);
                        _newCategoryController.clear();
                        Navigator.pop(context);
                        FocusScope.of(context).unfocus();
                      }
                    },
                    child: Text(
                      'CREATE',
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showAssignCategoryDialog(VKeyProvider provider, DerivedKey item) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppTheme.surfaceContainerHigh,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'ASSIGN TO CATEGORY',
              style: GoogleFonts.spaceGrotesk(
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 16),
            ...provider.categories.map(
              (cat) => ListTile(
                title: Text(cat, textAlign: TextAlign.center),
                onTap: () {
                  provider.assignCategory(item, cat);
                  Navigator.pop(context);
                },
              ),
            ),
            if (item.category != 'ALL') ...[
              const Divider(),
              ListTile(
                title: const Text(
                  'REMOVE FROM CATEGORY',
                  style: TextStyle(color: Colors.red),
                ),
                onTap: () {
                  provider.assignCategory(item, 'ALL');
                  Navigator.pop(context);
                },
              ),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<VKeyProvider>();
    final colorScheme = Theme.of(context).colorScheme;

    if (!provider.state.isActive) {
      Future.microtask(() => Navigator.pushReplacementNamed(context, '/'));
    }

    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'NotVault',
                            style: GoogleFonts.plusJakartaSans(
                              fontSize: 28,
                              fontWeight: FontWeight.w800,
                              letterSpacing: -0.5,
                              color: colorScheme.onSurface,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'SECURE KEYSPACE',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                              color: colorScheme.primary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/settings'),
                      icon: Icon(
                        Icons.settings_outlined,
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: _buildDerivationInput(provider, colorScheme),
            ),
            if (_showResult && _lastDerived != null)
              SliverToBoxAdapter(
                child: _buildResultCard(_lastDerived!, colorScheme),
              ),
            SliverToBoxAdapter(child: _buildCategories(provider, colorScheme)),
            _buildHistorySection(provider, colorScheme),
          ],
        ),
      ),
    );
  }

  Widget _buildDerivationInput(VKeyProvider provider, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: GlassCard(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            StitchInput(
              controller: _contextController,
              label: 'DERIVATION CONTEXT',
              hint: 'e.g., github.com, work-email',
              prefixIcon: const Icon(Icons.language, size: 20),
              textInputAction: TextInputAction.send,
              onSubmitted: (_) => _deriveKey(provider),
            ),
            const SizedBox(height: 24),
            NeonButton(
              width: double.infinity,
              onPressed: () => _deriveKey(provider),
              label: const Text('GENERATE KEY'),
              icon: Icons.auto_awesome,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultCard(DerivedKey result, ColorScheme colorScheme) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        hasInnerGlow: true,
        child: Column(
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: colorScheme.primary.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _getIcon(result.iconKey),
                    color: colorScheme.primary,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'NEW KEY DERIVED',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 2,
                          color: colorScheme.primary,
                        ),
                      ),
                      Text(
                        result.context,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _showResult = false),
                  icon: const Icon(Icons.close, size: 20),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHigh,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: colorScheme.outlineVariant.withValues(alpha: 0.2),
                ),
              ),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'STANDARDIZED PASSWORD',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(
                            ClipboardData(text: result.password),
                          );
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('PASSWORD COPIED')),
                          );
                        },
                        child: Icon(
                          Icons.copy_rounded,
                          size: 14,
                          color: colorScheme.primary,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    result.password,
                    style: GoogleFonts.jetBrainsMono(
                      fontSize: 12,
                      color: colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            if (result.password.isNotEmpty)
              NeonButton(
                width: double.infinity,
                onPressed: () {
                  Clipboard.setData(ClipboardData(text: result.password));
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('PASSWORD COPIED')),
                  );
                },
                label: const Text('COPY PSWD'),
                icon: Icons.vpn_key_outlined,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories(VKeyProvider provider, ColorScheme colorScheme) {
    return Container(
      height: 80,
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        scrollDirection: Axis.horizontal,
        itemCount: provider.categories.length + 1,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          if (index == provider.categories.length) {
            return IconButton.filledTonal(
              onPressed: () => _showAddCategoryDialog(provider),
              icon: const Icon(Icons.add),
              style: IconButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            );
          }

          final cat = provider.categories[index];
          final isSelected = _selectedCategory == cat;
          return GestureDetector(
            onTap: () => setState(() => _selectedCategory = cat),
            onLongPress: () {
              if (cat != 'ALL') {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text('DELETE CATEGORY?'),
                    content: Text('Remove "$cat" and return items to ALL?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('CANCEL'),
                      ),
                      TextButton(
                        onPressed: () {
                          provider.removeCategory(cat);
                          if (_selectedCategory == cat)
                            _selectedCategory = 'ALL';
                          Navigator.pop(context);
                        },
                        child: const Text(
                          'DELETE',
                          style: TextStyle(color: Colors.red),
                        ),
                      ),
                    ],
                  ),
                );
              }
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: isSelected
                    ? colorScheme.primary
                    : colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                cat,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                  color: isSelected
                      ? colorScheme.onPrimary
                      : colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildHistorySection(VKeyProvider provider, ColorScheme colorScheme) {
    final filteredHistory = provider.state.history.where((k) {
      if (_selectedCategory == 'ALL') return true;
      return k.category == _selectedCategory;
    }).toList();

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      sliver: filteredHistory.isEmpty
          ? SliverFillRemaining(
              hasScrollBody: false,
              child: _buildEmptyState(colorScheme),
            )
          : SliverList(
              delegate: SliverChildBuilderDelegate((context, index) {
                if (index == 0) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      'RECENT ACTIVITY',
                      style: Theme.of(
                        context,
                      ).textTheme.labelSmall?.copyWith(letterSpacing: 2),
                    ),
                  );
                }
                final item =
                    filteredHistory[filteredHistory.length - 1 - (index - 1)];
                return _buildVaultItem(provider, item, colorScheme);
              }, childCount: filteredHistory.length + 1),
            ),
    );
  }

  Widget _buildVaultItem(
    VKeyProvider provider,
    DerivedKey item,
    ColorScheme colorScheme,
  ) {
    IconData iconData = _getIcon(item.iconKey);

    return GestureDetector(
      onTap: () {
        setState(() {
          _lastDerived = item;
          _showResult = true;
        });
        // Scroll to top to show the promoted card
        _contextController.selection = const TextSelection.collapsed(offset: 0);
      },
      onLongPress: () {
        showModalBottomSheet(
          context: context,
          backgroundColor: AppTheme.surfaceContainerHigh,
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (context) => Container(
            padding: const EdgeInsets.symmetric(vertical: 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ListTile(
                  leading: Icon(
                    Icons.category_outlined,
                    color: colorScheme.primary,
                  ),
                  title: const Text('ASSIGN CATEGORY'),
                  onTap: () {
                    Navigator.pop(context);
                    _showAssignCategoryDialog(provider, item);
                  },
                ),
                ListTile(
                  leading: Icon(
                    Icons.palette_outlined,
                    color: colorScheme.primary,
                  ),
                  title: const Text('CHANGE ICON'),
                  onTap: () {
                    Navigator.pop(context);
                    _showChangeIconDialog(provider, item);
                  },
                ),
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: Colors.red),
                  title: const Text(
                    'DELETE FROM HISTORY',
                    style: TextStyle(color: Colors.red),
                  ),
                  onTap: () {
                    provider.removeKeyFromHistory(item);
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('ITEM REMOVED FROM HISTORY'),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: colorScheme.surfaceContainer,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(iconData, color: colorScheme.primary, size: 24),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.context,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    'ID: ${item.keyHex.substring(0, 16).toUpperCase()}...',
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: () {
                Clipboard.setData(ClipboardData(text: item.keyHex));
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('ID COPIED TO CLIPBOARD')),
                );
              },
              icon: Icon(
                Icons.copy_rounded,
                color: colorScheme.primary,
                size: 20,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showChangeIconDialog(VKeyProvider provider, DerivedKey item) {
    showDialog(
      context: context,
      builder: (context) => IconSelectionDialog(
        onIconSelected: (iconKey) {
          provider.assignIcon(item, iconKey);
          Navigator.pop(context);
        },
      ),
    );
  }

  Widget _buildEmptyState(ColorScheme colorScheme) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.lock_clock_outlined,
            size: 64,
            color: colorScheme.onSurfaceVariant.withValues(alpha: 0.2),
          ),
          const SizedBox(height: 16),
          Text(
            'NO DERIVATIONS IN THIS CATEGORY',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}
