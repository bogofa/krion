import 'package:flutter/material.dart';
import '../../app/subscription_service.dart';
import '../ocean_scene.dart';
import '../theme.dart';

class PaywallScreen extends StatelessWidget {
  final SubscriptionService subscription;

  const PaywallScreen({
    super.key,
    required this.subscription,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: 4200,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: subscription,
            builder: (context, _) {
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                    child: Row(
                      children: [
                        const Spacer(),
                        IconButton(
                          onPressed: () => Navigator.pop(context),
                          icon: const Icon(Icons.close_rounded),
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                      child: Column(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(
                                colors: [
                                  GlimmerColors.gold.withValues(alpha: 0.35),
                                  Colors.transparent,
                                ],
                              ),
                            ),
                            child: Image.asset(
                              'assets/art/characters/pip/anim/pip_hero_celebrate.gif',
                              width: 82,
                              height: 82,
                              filterQuality: FilterQuality.none,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: GlimmerColors.gold.withValues(alpha: 0.2),
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: GlimmerColors.gold),
                            ),
                            child: const Text(
                              'KRAKIO PREMIUM',
                              style: TextStyle(
                                fontSize: 11,
                                letterSpacing: 1.4,
                                fontWeight: FontWeight.w800,
                                color: GlimmerColors.gold,
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'Dive Unlimited & Ad-Free',
                            style: Theme.of(context).textTheme.headlineMedium,
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Explore every ocean zone with zero interruptions.',
                            style: TextStyle(color: GlimmerColors.sky),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 12),
                          const _BenefitRow(
                            icon: Icons.block_rounded,
                            title: '100% Ad-Free Experience',
                            subtitle: 'No banners, no interstitials, no video gates',
                          ),
                          const _BenefitRow(
                            icon: Icons.all_inclusive_rounded,
                            title: 'All 23 Endless Sets Unlocked',
                            subtitle: 'Play any Endless set as often as you like',
                          ),
                          const _BenefitRow(
                            icon: Icons.category_rounded,
                            title: 'All 7 Theme Categories Open',
                            subtitle: 'Nature, Geography, Movies, Sports, Science, History & Words',
                          ),
                          const SizedBox(height: 10),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(18),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  GlimmerColors.oceanBlue.withValues(alpha: 0.9),
                                  GlimmerColors.trench.withValues(alpha: 0.95),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(22),
                              border: Border.all(
                                color: GlimmerColors.gold,
                                width: 2,
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                      GlimmerColors.gold.withValues(alpha: 0.2),
                                  blurRadius: 18,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.workspace_premium_rounded,
                                      color: GlimmerColors.gold,
                                      size: 28,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            'Weekly Pass',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleLarge,
                                          ),
                                          const Text(
                                            'Unlimited access • Cancel anytime',
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: GlimmerColors.foam,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Flexible(
                                      child: Text(
                                        subscription.weeklyPriceLabel,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontFamily: 'Fredoka',
                                          fontSize: 18,
                                          fontWeight: FontWeight.w700,
                                          color: GlimmerColors.gold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          if (subscription.errorMessage != null) ...[
                            const SizedBox(height: 12),
                            Text(
                              subscription.errorMessage!,
                              style: const TextStyle(
                                color: GlimmerColors.coral,
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                              ),
                              textAlign: TextAlign.center,
                            ),
                          ],
                          const SizedBox(height: 18),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: GlimmerColors.gold,
                                foregroundColor: GlimmerColors.abyss,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 16),
                              ),
                              onPressed: subscription.isLoading ||
                                      subscription.isPremium
                                  ? null
                                  : subscription.buyWeekly,
                              child: subscription.isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                        color: GlimmerColors.abyss,
                                      ),
                                    )
                                  : Text(
                                      subscription.isPremium
                                          ? 'Premium Active'
                                          : 'Subscribe for ${subscription.weeklyPriceLabel}',
                                    ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: subscription.isLoading
                                ? null
                                : subscription.restorePurchases,
                            child: const Text(
                              'Restore Purchases',
                              style: TextStyle(color: GlimmerColors.foam),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            'Payment will be charged to your Apple ID account at confirmation of purchase. '
                            'Subscription automatically renews at ${subscription.weeklyPriceLabel} unless '
                            'canceled at least 24 hours before the end of the current period. '
                            'You can manage or cancel your subscription in App Store Account Settings.',
                            style: const TextStyle(
                              fontSize: 11,
                              color: GlimmerColors.sky,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;

  const _BenefitRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Card(
        child: ListTile(
          dense: true,
          visualDensity: VisualDensity.compact,
          leading: CircleAvatar(
            radius: 16,
            backgroundColor: GlimmerColors.oceanBlue,
            child: Icon(icon, color: GlimmerColors.gold, size: 18),
          ),
          title: Text(
            title,
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          subtitle: Text(
            subtitle,
            style: const TextStyle(fontSize: 12, color: GlimmerColors.sky),
          ),
        ),
      ),
    );
  }
}
