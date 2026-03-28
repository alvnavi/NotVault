import 'package:flutter/material.dart';
import 'package:font_awesome_flutter/font_awesome_flutter.dart';

class IconRegistry {
  static const Map<String, IconData> icons = {
    // Brands (FontAwesome)
    'fa-google': FontAwesomeIcons.google,
    'fa-facebook': FontAwesomeIcons.facebook,
    'fa-apple': FontAwesomeIcons.apple,
    'fa-github': FontAwesomeIcons.github,
    'fa-discord': FontAwesomeIcons.discord,
    'fa-x-twitter': FontAwesomeIcons.xTwitter,
    'fa-amazon': FontAwesomeIcons.amazon,
    'fa-spotify': FontAwesomeIcons.spotify,
    'fa-steam': FontAwesomeIcons.steam,
    'fa-twitch': FontAwesomeIcons.twitch,
    'fa-microsoft': FontAwesomeIcons.microsoft,
    'fa-linkedin': FontAwesomeIcons.linkedin,
    'fa-instagram': FontAwesomeIcons.instagram,
    'fa-whatsapp': FontAwesomeIcons.whatsapp,
    'fa-telegram': FontAwesomeIcons.telegram,
    'fa-slack': FontAwesomeIcons.slack,
    'fa-reddit': FontAwesomeIcons.reddit,
    'fa-youtube': FontAwesomeIcons.youtube,
    'fa-paypal': FontAwesomeIcons.paypal,
    'fa-stripe': FontAwesomeIcons.stripe,
    'fa-cc-visa': FontAwesomeIcons.ccVisa,
    'fa-cc-mastercard': FontAwesomeIcons.ccMastercard,

    // Security & Tech (Material)
    'mi-key': Icons.key_rounded,
    'mi-lock': Icons.lock_outline,
    'mi-shield': Icons.shield_outlined,
    'mi-fingerprint': Icons.fingerprint,
    'mi-vpn-key': Icons.vpn_key,
    'mi-password': Icons.password,
    'mi-terminal': Icons.terminal,
    'mi-code': Icons.code,
    'mi-cloud': Icons.cloud_outlined,
    'mi-dns': Icons.dns_outlined,
    'mi-storage': Icons.storage_outlined,

    // Finance & Work (Material)
    'mi-bank': Icons.account_balance,
    'mi-credit-card': Icons.credit_card,
    'mi-wallet': Icons.wallet,
    'mi-work': Icons.work_outline,
    'mi-business': Icons.business_center_outlined,
    'mi-receipt': Icons.receipt_long_outlined,

    // General (Material)
    'mi-language': Icons.language,
    'mi-mail': Icons.mail_outline,
    'mi-home': Icons.home_outlined,
    'mi-person': Icons.person_outline,
    'mi-group': Icons.group_outlined,
    'mi-cart': Icons.shopping_cart_outlined,
    'mi-travel': Icons.travel_explore,
    'mi-map': Icons.map_outlined,
    'mi-phone': Icons.phone_android,
    'mi-laptop': Icons.laptop,
  };

  static IconData getIcon(String? key) {
    if (key == null) return Icons.key_rounded;
    return icons[key] ?? Icons.key_rounded;
  }

  static String? getKey(IconData icon) {
    for (var entry in icons.entries) {
      if (entry.value == icon) return entry.key;
    }
    return null;
  }
}
