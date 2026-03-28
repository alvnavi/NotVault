import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:vkey_flutter/shared/widgets/glass_card.dart';
import 'package:vkey_flutter/shared/widgets/neon_button.dart';
import 'package:vkey_flutter/shared/utils/icon_registry.dart';

class IconSelectionDialog extends StatefulWidget {
  final Function(String) onIconSelected;

  const IconSelectionDialog({super.key, required this.onIconSelected});

  @override
  State<IconSelectionDialog> createState() => _IconSelectionDialogState();
}

class _IconSelectionDialogState extends State<IconSelectionDialog> {
  final TextEditingController _searchController = TextEditingController();
  late final List<String> _allIconKeys;
  List<String> _filteredIconKeys = [];

  @override
  void initState() {
    super.initState();
    _allIconKeys = IconRegistry.icons.keys.toList();
    _filteredIconKeys = _allIconKeys;
    _searchController.addListener(_filterIcons);
  }

  void _filterIcons() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      if (query.isEmpty) {
        _filteredIconKeys = _allIconKeys;
      } else {
        _filteredIconKeys = _allIconKeys.where((key) {
          final label = _getIconLabel(key).toLowerCase();
          return key.toLowerCase().contains(query) || label.contains(query);
        }).toList();
      }
    });
  }

  String _getIconLabel(String key) {
    // Convert keys like 'fa-google' to 'Google'
    final parts = key.split('-');
    if (parts.length > 1) {
      return parts
          .sublist(1)
          .map((p) => p[0].toUpperCase() + p.substring(1))
          .join(' ');
    }
    return key;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 40),
      child: GlassCard(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'SELECT ICON',
              style: GoogleFonts.spaceGrotesk(
                fontSize: 12,
                fontWeight: FontWeight.bold,
                letterSpacing: 2,
                color: colorScheme.primary,
              ),
            ),
            const SizedBox(height: 24),
            TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search icons...',
                prefixIcon: const Icon(Icons.search, size: 20),
                filled: true,
                fillColor: colorScheme.surfaceContainerHigh,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 400,
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  mainAxisSpacing: 16,
                  crossAxisSpacing: 16,
                ),
                itemCount: _filteredIconKeys.length,
                itemBuilder: (context, index) {
                  final key = _filteredIconKeys[index];
                  final icon = IconRegistry.getIcon(key);
                  return InkWell(
                    onTap: () => widget.onIconSelected(key),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      decoration: BoxDecoration(
                        color: colorScheme.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Icon(icon, color: colorScheme.primary, size: 24),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 24),
            NeonButton(
              width: double.infinity,
              onPressed: () => Navigator.pop(context),
              label: const Text('CANCEL'),
            ),
          ],
        ),
      ),
    );
  }
}
