import 'package:flutter/material.dart';

enum Tier {
  bubble,
  herring,
  shoal,
  pearl,
  abyssal,
  gem;

  String get label => switch (this) {
        Tier.bubble => 'Bubble',
        Tier.herring => 'Red Herring',
        Tier.shoal => 'Shoal',
        Tier.pearl => 'Pearl',
        Tier.abyssal => 'Abyssal',
        Tier.gem => 'Gem',
      };

  int get points => switch (this) {
        Tier.bubble => 10,
        Tier.herring => 15,
        Tier.shoal => 30,
        Tier.pearl => 60,
        Tier.abyssal => 85,
        Tier.gem => 100,
      };

  int get depthMeters => points * 10;

  String get badgeAsset => switch (this) {
        Tier.bubble => 'assets/art/tiers/badge_t1_10.png',
        Tier.herring => 'assets/art/tiers/badge_t2_15.png',
        Tier.shoal => 'assets/art/tiers/badge_t3_30.png',
        Tier.pearl => 'assets/art/tiers/badge_t4_60.png',
        Tier.abyssal => 'assets/art/tiers/badge_t5_85.png',
        Tier.gem => 'assets/art/tiers/badge_t6_100.png',
      };

  String get chipAsset => switch (this) {
        Tier.bubble => 'assets/art/tiers/chip_t1_10.png',
        Tier.herring => 'assets/art/tiers/chip_t2_15.png',
        Tier.shoal => 'assets/art/tiers/chip_t3_30.png',
        Tier.pearl => 'assets/art/tiers/chip_t4_60.png',
        Tier.abyssal => 'assets/art/tiers/chip_t5_85.png',
        Tier.gem => 'assets/art/tiers/chip_t6_100.png',
      };

  String get audioAsset => switch (this) {
        Tier.bubble => 'audio/tier_1.wav',
        Tier.herring => 'audio/tier_2.wav',
        Tier.shoal => 'audio/tier_3.wav',
        Tier.pearl => 'audio/tier_4.wav',
        Tier.abyssal => 'audio/tier_5.wav',
        Tier.gem => 'audio/tier_6.wav',
      };

  Color get color => switch (this) {
        Tier.bubble => const Color(0xFF1DD1E7),
        Tier.herring => const Color(0xFFFB7869),
        Tier.shoal => const Color(0xFFA1CEF8),
        Tier.pearl => const Color(0xFFCD51CF),
        Tier.abyssal => const Color(0xFF8E59F8),
        Tier.gem => const Color(0xFFFCD153),
      };

  static Tier? fromKey(String key) => switch (key.toLowerCase()) {
        'bubble' => Tier.bubble,
        'herring' => Tier.herring,
        'shoal' => Tier.shoal,
        'pearl' => Tier.pearl,
        'abyssal' => Tier.abyssal,
        'gem' => Tier.gem,
        _ => null,
      };
}

class OceanZone {
  final String name;
  final String description;
  final int minDepth;
  final Color topColor;
  final Color bottomColor;
  final String? farAsset;
  final String? midAsset;

  const OceanZone({
    required this.name,
    required this.description,
    required this.minDepth,
    required this.topColor,
    required this.bottomColor,
    this.farAsset,
    this.midAsset,
  });

  static const List<OceanZone> zones = [
    OceanZone(
      name: 'Surface',
      description: 'Pip at the surface',
      minDepth: 0,
      topColor: Color(0xFF1DD1E7),
      bottomColor: Color(0xFF0186B7),
      farAsset: 'assets/art/backgrounds/surface/bg_surface.png',
    ),
    OceanZone(
      name: 'Sunlit Zone',
      description: 'Warm, bright waters near the top',
      minDepth: 200,
      topColor: Color(0xFF0186B7),
      bottomColor: Color(0xFF0170CE),
      farAsset: 'assets/art/backgrounds/sunlit/bg_sunlit_far.png',
      midAsset: 'assets/art/backgrounds/sunlit/bg_sunlit_mid.png',
    ),
    OceanZone(
      name: 'Reef Zone',
      description: 'Coral shelves teeming with life',
      minDepth: 1000,
      topColor: Color(0xFF0170CE),
      bottomColor: Color(0xFF015196),
      farAsset: 'assets/art/backgrounds/reef/bg_reef_far.png',
      midAsset: 'assets/art/backgrounds/reef/bg_reef_mid.png',
    ),
    OceanZone(
      name: 'Twilight Zone',
      description: 'The sunlit zone ends; too dark for plants to grow below',
      minDepth: 2000,
      topColor: Color(0xFF015196),
      bottomColor: Color(0xFF043C78),
      farAsset: 'assets/art/backgrounds/twilight/bg_twilight_far.png',
      midAsset: 'assets/art/backgrounds/twilight/bg_twilight_mid.png',
    ),
    OceanZone(
      name: 'Midnight Zone',
      description: 'The average depth of the whole ocean',
      minDepth: 3700,
      topColor: Color(0xFF043C78),
      bottomColor: Color(0xFF173064),
      farAsset: 'assets/art/backgrounds/midnight/bg_midnight_far.png',
      midAsset: 'assets/art/backgrounds/midnight/bg_midnight_mid.png',
    ),
    OceanZone(
      name: 'Abyssal Zone',
      description: 'The abyssal zone begins; water just above freezing',
      minDepth: 5000,
      topColor: Color(0xFF173064),
      bottomColor: Color(0xFF0A1430),
      farAsset: 'assets/art/backgrounds/abyss/bg_abyss_far.png',
      midAsset: 'assets/art/backgrounds/abyss/bg_abyss_mid.png',
    ),
  ];

  static OceanZone forDepth(int meters) {
    OceanZone current = zones.first;
    for (final z in zones) {
      if (meters >= z.minDepth) {
        current = z;
      }
    }
    return current;
  }

  static String diveSummaryTitle(int score) {
    if (score >= 550) return 'An Abyssal dive';
    if (score >= 350) return 'A Pearl of a dive';
    if (score >= 180) return 'A Shoal of a dive';
    if (score > 0) return 'A Bubble of a dive';
    return 'Pip at the surface';
  }
}
