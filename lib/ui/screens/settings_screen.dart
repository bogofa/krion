import 'package:flutter/material.dart';
import '../../app/review_manager.dart';
import '../../app/subscription_service.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../ocean_scene.dart';
import '../theme.dart';
import 'paywall_screen.dart';

class SettingsScreen extends StatelessWidget {
  final SettingsStore settings;
  final ProgressStore progress;
  final ReviewManager reviews;
  final SubscriptionService subscription;

  const SettingsScreen({
    super.key,
    required this.settings,
    required this.progress,
    required this.reviews,
    required this.subscription,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: OceanScene(
        depthMeters: 400,
        child: SafeArea(
          child: AnimatedBuilder(
            animation: Listenable.merge([settings, subscription]),
            builder: (context, _) {
              return ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Row(
                    children: [
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.arrow_back_rounded),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Settings',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        SwitchListTile(
                          title: const Text('Sound Effects'),
                          subtitle: const Text('Bubbles, sonar pings and tier chimes'),
                          value: settings.soundEnabled,
                          onChanged: settings.setSoundEnabled,
                        ),
                        const Divider(height: 1),
                        SwitchListTile(
                          title: const Text('Haptics'),
                          subtitle: const Text('Tactile feedback on answers'),
                          value: settings.hapticsEnabled,
                          onChanged: settings.setHapticsEnabled,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Column(
                      children: [
                        ListTile(
                          leading: const Icon(
                            Icons.workspace_premium_rounded,
                            color: GlimmerColors.gold,
                          ),
                          title: Text(
                            subscription.isPremium
                                ? 'Krakio Premium Active'
                                : 'Upgrade to Krakio Premium',
                          ),
                          subtitle: Text(
                            subscription.isPremium
                                ? 'All sets unlocked & ad-free'
                                : '${subscription.weeklyPriceLabel} • All sets & ad-free',
                          ),
                          trailing: const Icon(Icons.chevron_right_rounded),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    PaywallScreen(subscription: subscription),
                              ),
                            );
                          },
                        ),
                        const Divider(height: 1),
                        ListTile(
                          leading: const Icon(
                            Icons.restore_rounded,
                            color: GlimmerColors.cyanBright,
                          ),
                          title: const Text('Restore Purchases'),
                          onTap: subscription.restorePurchases,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.star_rate_rounded,
                        color: GlimmerColors.gold,
                      ),
                      title: const Text('Rate Krakio on App Store'),
                      subtitle: const Text('Share feedback on the App Store'),
                      trailing: const Icon(Icons.open_in_new_rounded),
                      onTap: reviews.openStoreListing,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: ListTile(
                      leading: const Icon(
                        Icons.delete_outline_rounded,
                        color: GlimmerColors.coral,
                      ),
                      title: const Text('Reset Local Progress'),
                      subtitle: const Text('Clears streaks, scores, and daily history'),
                      onTap: () async {
                        final confirm = await showDialog<bool>(
                          context: context,
                          builder: (ctx) => AlertDialog(
                            title: const Text('Reset progress?'),
                            content: const Text(
                              'This clears all local daily records, streaks, and set scores.',
                            ),
                            actions: [
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, false),
                                child: const Text('Cancel'),
                              ),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx, true),
                                child: const Text(
                                  'Reset',
                                  style: TextStyle(color: GlimmerColors.coral),
                                ),
                              ),
                            ],
                          ),
                        );
                        if (confirm == true) {
                          await progress.resetAll();
                        }
                      },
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
