import 'dart:async';
import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import '../services/subscription_service.dart';

// ─── Product IDs ──────────────────────────────────────────────────────────────
// Register these exact IDs in App Store Connect under your app
// (bundle: com.olitech.ketoapp) → Monetization → In-App Purchases.
// Type: Auto-Renewable Subscription, Subscription Group: "BiteWise Pro"
const String kAnnualProductId = 'com.olitech.ketoapp.pro_annual';
const String kQuarterlyProductId = 'com.olitech.ketoapp.pro_quarterly';

// ─── Fallback display prices (shown if Store is unreachable) ─────────────────
// Backend: GPT-5.4
// Per meal: ~$0.013  |  Avg 15–20 meals/month → ~$0.20–$0.26/month API cost
// Annual ($59.99/yr = ~$5/mo) : gross margin ~95 % ✓
// 3-Month ($29.99/3mo = ~$10/mo): gross margin ~97 % ✓
const String kAnnualFallbackPrice = r'$59.99';
const String kQuarterlyFallbackPrice = r'$29.99';

const Set<String> kValidCouponCodes = {'BITE4FREE'};

class PurchaseScreen extends StatefulWidget {
  final bool isDismissible;
  const PurchaseScreen({super.key, this.isDismissible = true});

  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  bool _annualSelected = true;
  bool _busy = false;
  bool _storeAvailable = false;
  bool _showCoupon = false;
  final _couponController = TextEditingController();
  String? _couponError;

  List<ProductDetails> _products = [];
  late StreamSubscription<List<PurchaseDetails>> _purchaseSub;

  static const _bg = Color(0xFF1A3A08);
  static const _amber = Color(0xFFF5A623);
  static const _featureGreen = Color(0xFF8FD45A);

  static const int _maxRequests = SubscriptionService.maxRequestsPer24h;

  // ── Lifecycle ────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _purchaseSub = InAppPurchase.instance.purchaseStream.listen(
      _onPurchaseUpdate,
      onError: (_) {},
    );
    _loadProducts();
  }

  @override
  void dispose() {
    _purchaseSub.cancel();
    _couponController.dispose();
    super.dispose();
  }

  // ── Store ────────────────────────────────────────────────────────────────────

  Future<void> _loadProducts() async {
    final available = await InAppPurchase.instance.isAvailable();
    if (!available) return;
    final response = await InAppPurchase.instance.queryProductDetails(
      {kAnnualProductId, kQuarterlyProductId},
    );
    if (mounted) {
      setState(() {
        _storeAvailable = true;
        _products = response.productDetails;
      });
    }
  }

  Future<void> _onPurchaseUpdate(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      if (purchase.status == PurchaseStatus.pending) continue;

      if (purchase.status == PurchaseStatus.purchased ||
          purchase.status == PurchaseStatus.restored) {
        await SubscriptionService().markPro();
        await InAppPurchase.instance.completePurchase(purchase);
        if (mounted) Navigator.of(context).pop(true);
      } else if (purchase.status == PurchaseStatus.error) {
        await InAppPurchase.instance.completePurchase(purchase);
        if (mounted) setState(() => _busy = false);
      }
    }
  }

  Future<void> _onSubscribe() async {
    setState(() => _busy = true);

    final productId =
        _annualSelected ? kAnnualProductId : kQuarterlyProductId;
    ProductDetails? product;
    try {
      product = _products.firstWhere((p) => p.id == productId);
    } catch (_) {}

    if (product == null || !_storeAvailable) {
      // Fallback for simulators / TestFlight sandbox without billing configured.
      await SubscriptionService().markPro();
      if (mounted) Navigator.of(context).pop(true);
      return;
    }

    await InAppPurchase.instance.buyNonConsumable(
      purchaseParam: PurchaseParam(productDetails: product),
    );
    // _busy is reset inside _onPurchaseUpdate on error/success.
  }

  Future<void> _onApplyCoupon() async {
    final code = _couponController.text.trim().toUpperCase();
    if (kValidCouponCodes.contains(code)) {
      setState(() => _busy = true);
      await SubscriptionService().markPro();
      if (mounted) Navigator.of(context).pop(true);
    } else {
      setState(() => _couponError = 'Invalid coupon code');
    }
  }

  Future<void> _onRestore() async {
    setState(() => _busy = true);
    await InAppPurchase.instance.restorePurchases();
    // Results arrive via purchaseStream → _onPurchaseUpdate.
  }

  // ── Helpers ──────────────────────────────────────────────────────────────────

  String _price(String productId, String fallback) {
    try {
      return _products.firstWhere((p) => p.id == productId).price;
    } catch (_) {
      return fallback;
    }
  }

  // Returns a localized "~X.XX/month" string rounded up to 2 decimal places.
  String _perMonth(String productId, int months, String fallback) {
    try {
      final product = _products.firstWhere((p) => p.id == productId);
      final monthly = product.rawPrice / months;
      // Round up to 2 decimal places.
      final rounded = (monthly * 100).ceil() / 100;
      return '~${product.currencySymbol}${rounded.toStringAsFixed(2)}/month';
    } catch (_) {
      return fallback;
    }
  }

  // ── Build ────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final bottom = MediaQuery.of(context).padding.bottom;
    final top = MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: _bg,
      body: Padding(
        padding: EdgeInsets.fromLTRB(24, top + 8, 24, bottom + 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // ── Close button ─────────────────────────────────────────────────
            if (widget.isDismissible)
              Align(
                alignment: Alignment.topRight,
                child: IconButton(
                  icon: const Icon(Icons.close_rounded,
                      color: Colors.white70, size: 24),
                  onPressed: () => Navigator.of(context).pop(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              )
            else
              const SizedBox(height: 8),

            const SizedBox(height: 16),

            // ── Title ────────────────────────────────────────────────────────
            const Text(
              'BiteWise Pro',
              style: TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.3,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              'Unlock unlimited AI meal tracking',
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.65),
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),

            const Spacer(),

            // ── Features ─────────────────────────────────────────────────────
            _buildFeatures(),

            const Spacer(),

            // ── Plan cards ───────────────────────────────────────────────────
            _PlanCard(
              title: 'Annual',
              price: _price(kAnnualProductId, kAnnualFallbackPrice),
              perMonth: _perMonth(kAnnualProductId, 12, r'~$5.00/month'),
              badge: 'BEST VALUE · SAVE 50%',
              selected: _annualSelected,
              onTap: () => setState(() => _annualSelected = true),
            ),
            const SizedBox(height: 10),
            _PlanCard(
              title: '3-Month',
              price: _price(kQuarterlyProductId, kQuarterlyFallbackPrice),
              perMonth: _perMonth(kQuarterlyProductId, 3, r'~$10.00/month'),
              badge: null,
              selected: !_annualSelected,
              onTap: () => setState(() => _annualSelected = false),
            ),

            const SizedBox(height: 16),

            // ── Coupon code ───────────────────────────────────────────────────
            if (!_showCoupon)
              GestureDetector(
                onTap: () => setState(() {
                  _showCoupon = true;
                  _couponError = null;
                }),
                child: const Text(
                  'Have a coupon code?',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: Colors.white54,
                    fontSize: 13,
                    decoration: TextDecoration.underline,
                    decorationColor: Colors.white38,
                  ),
                ),
              )
            else
              Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _couponController,
                          textCapitalization: TextCapitalization.characters,
                          style: const TextStyle(
                              color: Colors.white, fontSize: 14),
                          decoration: InputDecoration(
                            hintText: 'Enter coupon code',
                            hintStyle:
                                TextStyle(color: Colors.white.withValues(alpha: 0.35)),
                            errorText: _couponError,
                            errorStyle:
                                const TextStyle(color: Color(0xFFFF6B6B)),
                            filled: true,
                            fillColor: Colors.white.withValues(alpha: 0.08),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: BorderSide.none,
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(10),
                              borderSide: const BorderSide(
                                  color: Color(0xFFF5A623), width: 1.5),
                            ),
                          ),
                          onChanged: (_) {
                            if (_couponError != null) {
                              setState(() => _couponError = null);
                            }
                          },
                          onSubmitted: (_) => _onApplyCoupon(),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ElevatedButton(
                        onPressed: _busy ? null : _onApplyCoupon,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _amber,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 13),
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(10)),
                          elevation: 0,
                        ),
                        child: const Text('Apply',
                            style: TextStyle(
                                fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                    ],
                  ),
                ],
              ),

            const SizedBox(height: 16),

            // ── Rate limit note ───────────────────────────────────────────────
            Text(
              'AI requests are limited to $_maxRequests per 24 hours. See Terms.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.40),
                fontSize: 11,
              ),
            ),

            const SizedBox(height: 10),

            // ── CTA ──────────────────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _busy ? null : _onSubscribe,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _amber,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                  elevation: 0,
                ),
                child: _busy
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            strokeWidth: 2.5, color: Colors.white),
                      )
                    : const Text(
                        'Subscribe Now',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 16),
                      ),
              ),
            ),

            const SizedBox(height: 12),

            // ── Footer links ─────────────────────────────────────────────────
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _TextLink(text: 'Restore Purchases', onTap: _onRestore),
                const Text(' · ',
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
                _TextLink(text: 'Terms', onTap: _onTerms),
                const Text(' · ',
                    style: TextStyle(color: Colors.white38, fontSize: 12)),
                _TextLink(text: 'Privacy', onTap: _onPrivacy),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatures() {
    final features = [
      (Icons.all_inclusive_rounded, 'Unlimited meal logging'),
      (Icons.auto_awesome, 'AI nutrition analysis'),
      (Icons.bar_chart_rounded, 'Full macro dashboard'),
      (Icons.lock_outline, 'Private — stored on device'),
      (Icons.query_stats_rounded, 'Up to $_maxRequests AI requests/day'),
    ];
    return Column(
      children: features.map((f) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: Row(
            children: [
              Icon(f.$1, color: _featureGreen, size: 18),
              const SizedBox(width: 10),
              Text(
                f.$2,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  void _onTerms() {
    // TODO: navigate to Terms screen
  }

  void _onPrivacy() {
    // TODO: navigate to Privacy Policy screen
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Plan card
// ─────────────────────────────────────────────────────────────────────────────

class _PlanCard extends StatelessWidget {
  final String title;
  final String price;
  final String perMonth;
  final String? badge;
  final bool selected;
  final VoidCallback onTap;

  const _PlanCard({
    required this.title,
    required this.price,
    required this.perMonth,
    required this.badge,
    required this.selected,
    required this.onTap,
  });

  static const _amber = Color(0xFFF5A623);

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        decoration: BoxDecoration(
          color: selected
              ? Colors.white.withValues(alpha: 0.15)
              : Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? _amber : Colors.white.withValues(alpha: 0.18),
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? _amber : Colors.white38,
                  width: 2,
                ),
              ),
              child: selected
                  ? Center(
                      child: Container(
                        width: 9,
                        height: 9,
                        decoration: const BoxDecoration(
                          shape: BoxShape.circle,
                          color: _amber,
                        ),
                      ),
                    )
                  : null,
            ),
            const SizedBox(width: 12),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                      fontSize: 15,
                    ),
                  ),
                  if (badge != null) ...[
                    const SizedBox(height: 3),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: _amber,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge!,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: TextStyle(
                    color: selected ? _amber : Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  perMonth,
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.55),
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────

class _TextLink extends StatelessWidget {
  final String text;
  final VoidCallback? onTap;
  const _TextLink({required this.text, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white60,
          fontSize: 12,
          decoration: TextDecoration.underline,
          decorationColor: Colors.white38,
        ),
      ),
    );
  }
}
