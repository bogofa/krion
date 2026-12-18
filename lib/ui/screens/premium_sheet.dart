import 'package:flutter/material.dart';
import '../../app/subscription_service.dart';
import '../arena_theme.dart';

class PremiumSheet extends StatelessWidget {
  final SubscriptionService subscription;

  const PremiumSheet({super.key, required this.subscription});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: subscription,
      builder: (context, _) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.workspace_premium_rounded,
                      color: ArenaTheme.amber,
                      size: 28,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'Krakio Premium Pass',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const Spacer(),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close_rounded),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                const _BenefitRow(
                  icon: Icons.block_rounded,
                  text: '100% ad-free across Expedition, Duel, Blitz, and Deck Studio',
                ),
                const _BenefitRow(
                  icon: Icons.flash_on_rounded,
                  text: 'Instant rematches with zero interstitial breaks',
                ),
                const _BenefitRow(
                  icon: Icons.favorite_rounded,
                  text: 'Directly supports ongoing question pack updates',
                ),
                const SizedBox(height: 16),
                if (subscription.errorMessage != null)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Text(
                      subscription.errorMessage!,
                      style: const TextStyle(color: ArenaTheme.coral),
                    ),
                  ),
                if (subscription.isPremium)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: ArenaTheme.mint.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Text(
                      'Your Krakio Premium Pass is active.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: ArenaTheme.mint,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  FilledButton(
                    onPressed: subscription.isLoading
                        ? null
                        : () => subscription.buyWeekly(),
                    child: subscription.isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : Text('Subscribe — ${subscription.weeklyPriceLabel}'),
                  ),
                const SizedBox(height: 8),
                TextButton(
                  onPressed: subscription.isLoading
                      ? null
                      : () => subscription.restorePurchases(),
                  child: const Text('Restore Purchases'),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Payment is charged to your Apple Account upon confirmation. Subscription automatically renews weekly unless canceled at least 24 hours before the end of the current period in your Apple Account settings.',
                  style: TextStyle(
                    color: ArenaTheme.textSecondary,
                    fontSize: 11,
                    height: 1.35,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _BenefitRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _BenefitRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, color: ArenaTheme.teal, size: 20),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(fontSize: 14, color: ArenaTheme.textPrimary),
            ),
          ),
        ],
      ),
    );
  }
}
