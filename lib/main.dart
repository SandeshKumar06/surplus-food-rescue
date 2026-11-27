import 'package:flutter/foundation.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'firebase_options.dart';
import 'services/order_cancellation.dart';
import 'widgets/store_impact_banner.dart';
import 'widgets/cafe_profile_sheet.dart';
import 'widgets/food_visual_matcher.dart';
import 'widgets/pickup_completed_badge.dart';
import 'widgets/moodbidri_location_picker.dart';
import 'widgets/live_order_tracking_map.dart';
import 'screens/delivery_partner_screen.dart';

const List<String> kFoodCategories = [
  'Meals',
  'Snacks',
  'Bakery & Cakes',
  'Desserts',
  'Beverages',
];

const List<String> _kMonths = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

String _formatDateTime(DateTime dt) {
  final day = dt.day.toString().padLeft(2, '0');
  final month = _kMonths[dt.month - 1];
  final hour12 = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
  final minute = dt.minute.toString().padLeft(2, '0');
  final period = dt.hour >= 12 ? 'PM' : 'AM';
  return '$day $month ${dt.year}, $hour12:$minute $period';
}

bool _isFoodExpired(Map<String, dynamic> data) {
  final int? endsAtMillis = data['endsAtMillis'] as int?;
  if (endsAtMillis == null) return false;
  return DateTime.now().millisecondsSinceEpoch >= endsAtMillis;
}

int _extractCreatedMillis(Map<String, dynamic> data) {
  final int? localMillis = data['createdAtMillis'] as int?;
  if (localMillis != null) return localMillis;
  final Timestamp? ts = data['createdAt'] as Timestamp?;
  if (ts != null) return ts.millisecondsSinceEpoch;
  return DateTime.now().millisecondsSinceEpoch;
}

List<String> _extractPhotosList(Map<String, dynamic> data) {
  final dynamic rawList = data['photosBase64'];
  if (rawList is List) {
    final cleaned = rawList
        .map((e) => e.toString().trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (cleaned.isNotEmpty) return cleaned;
  }
  final String single = (data['photoBase64'] ?? '').toString().trim();
  if (single.isNotEmpty) return [single];
  return const [];
}

List<String> _extractPhotoLabelsList(Map<String, dynamic> data) {
  final dynamic rawList = data['photoLabels'];
  if (rawList is List) {
    return rawList.map((e) => e.toString().trim()).toList();
  }
  return const [];
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  runApp(const SurplusFoodApp());
}

class SurplusFoodApp extends StatelessWidget {
  const SurplusFoodApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Surplus Food Rescue • Moodbidri',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF1B5E20),
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Scaffold(
              body: Center(child: CircularProgressIndicator()),
            );
          }
          if (snapshot.hasData) {
            return const RoleRouter();
          }
          return const AuthScreen();
        },
      ),
    );
  }
}

// ============================================================================
// ANIMATED WELCOME DIALOG SHOWN RIGHT AFTER SIGNUP
// ============================================================================
class WelcomeCelebrationDialog extends StatefulWidget {
  final String userName;
  final String role;
  final String area;
  final VoidCallback onGetStarted;

  const WelcomeCelebrationDialog({
    super.key,
    required this.userName,
    required this.role,
    required this.area,
    required this.onGetStarted,
  });

  @override
  State<WelcomeCelebrationDialog> createState() =>
      _WelcomeCelebrationDialogState();
}

class _WelcomeCelebrationDialogState extends State<WelcomeCelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scaleAnim;
  late final Animation<double> _fadeAnim;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 750),
    );
    _scaleAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutBack,
    );
    _fadeAnim = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeIn,
    );
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _buildAnimatedHighlight({
    required double startInterval,
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
  }) {
    final slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.25),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Interval(startInterval, 1.0, curve: Curves.easeOutCubic),
      ),
    );

    return SlideTransition(
      position: slideAnim,
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF5F9F5),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC8E6C9)),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: iconColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: iconColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.w800,
                      fontSize: 13.5,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade800,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bool isStore = widget.role == 'store';
    final bool isDelivery = widget.role == 'delivery';

    return FadeTransition(
      opacity: _fadeAnim,
      child: ScaleTransition(
        scale: _scaleAnim,
        child: Dialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 68,
                    height: 68,
                    decoration: const BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Color(0xFF1B5E20), Color(0xFF43A047)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      isStore
                          ? Icons.storefront_rounded
                          : (isDelivery
                              ? Icons.delivery_dining_rounded
                              : Icons.eco_rounded),
                      color: Colors.white,
                      size: 36,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFF8E1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: const Color(0xFFFFB300)),
                    ),
                    child: Text(
                      isStore
                          ? '✨ Partner Cafe • ${widget.area}'
                          : (isDelivery
                              ? '✨ Moodbidri Rider • ${widget.area}'
                              : '✨ Moodbidri Food Rescuer • ${widget.area}'),
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFE65100),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Welcome, ${widget.userName}!',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                          color: const Color(0xFF1B5E20),
                        ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isStore
                        ? 'Your shop pin is saved on the Moodbidri map. Track earnings, add labeled dish photos, and re-list anytime!'
                        : (isDelivery
                            ? 'Pick up prepared surplus orders from Moodbidri cafes and update your live route progress.'
                            : 'Your home pin is saved on the Moodbidri map. Favorite cafes, re-order in 1 tap & save up to 70% OFF!'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: Colors.grey.shade700,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 18),
                  if (isStore) ...[
                    _buildAnimatedHighlight(
                      startInterval: 0.2,
                      icon: Icons.photo_library_outlined,
                      iconColor: const Color(0xFFE65100),
                      title: 'Labeled Sliding Dish Carousel',
                      subtitle:
                          'Tag each photo slide (e.g., Shawarma, Tikka, Masala Dosa) so customers see every item clearly.',
                    ),
                    _buildAnimatedHighlight(
                      startInterval: 0.35,
                      icon: Icons.bar_chart_rounded,
                      iconColor: const Color(0xFF1565C0),
                      title: 'Live Earnings & CO₂ Impact Tracker',
                      subtitle:
                          'Track total revenue, meals rescued, and top-performing dishes in real time.',
                    ),
                  ] else if (isDelivery) ...[
                    _buildAnimatedHighlight(
                      startInterval: 0.2,
                      icon: Icons.delivery_dining,
                      iconColor: const Color(0xFF1565C0),
                      title: 'Moodbidri Route Tracking & PIN',
                      subtitle:
                          'Accept prepared orders, slide your live map progress, and verify the 4-digit doorstep PIN.',
                    ),
                  ] else ...[
                    _buildAnimatedHighlight(
                      startInterval: 0.2,
                      icon: Icons.favorite_rounded,
                      iconColor: const Color(0xFFD32F2F),
                      title: 'Favorite Cafes & Live Deal Alerts',
                      subtitle:
                          'Heart your favorite Moodbidri cafes to get instant top-of-feed deal alerts.',
                    ),
                    _buildAnimatedHighlight(
                      startInterval: 0.35,
                      icon: Icons.replay_rounded,
                      iconColor: const Color(0xFF2E7D32),
                      title: 'One-Tap Order Again & Savings',
                      subtitle:
                          'Repeat your favorite surplus rescues and track total money saved across orders.',
                    ),
                  ],
                  const SizedBox(height: 10),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      onPressed: widget.onGetStarted,
                      icon: const Icon(Icons.explore),
                      label: Text(
                        isStore
                            ? 'Start Posting Food'
                            : (isDelivery
                                ? 'View Ready Orders'
                                : 'Explore Moodbidri Cafes'),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// REUSABLE UI WIDGETS
// ============================================================================
class DietSymbol extends StatelessWidget {
  final String dietType;
  final bool showLabel;

  const DietSymbol({
    super.key,
    required this.dietType,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final bool isNonVeg = dietType == 'Non-Veg';
    final Color symbolColor =
        isNonVeg ? Colors.red.shade700 : Colors.green.shade700;
    final String label = isNonVeg ? 'Non-Veg' : 'Pure Veg';

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: 18,
          decoration: BoxDecoration(
            color: Colors.white,
            border: Border.all(color: symbolColor, width: 2),
            borderRadius: BorderRadius.circular(3),
          ),
          alignment: Alignment.center,
          child: Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              color: symbolColor,
              shape: BoxShape.circle,
            ),
          ),
        ),
        if (showLabel) ...[
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: symbolColor,
            ),
          ),
        ],
      ],
    );
  }
}

class LocationBadge extends StatelessWidget {
  final String location;

  const LocationBadge({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFFE3F2FD),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: const Color(0xFF90CAF9)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.location_on,
            size: 14,
            color: Color(0xFF1565C0),
          ),
          const SizedBox(width: 3),
          Text(
            location,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0D47A1),
            ),
          ),
        ],
      ),
    );
  }
}

class ShopRatingBadge extends StatelessWidget {
  final double rating;
  final int ratingCount;

  const ShopRatingBadge({
    super.key,
    required this.rating,
    this.ratingCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final displayRating = ratingCount == 0 ? 5.0 : rating;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0xFF2E7D32),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            displayRating.toStringAsFixed(1),
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 12,
            ),
          ),
          const SizedBox(width: 2),
          const Icon(Icons.star, size: 13, color: Color(0xFFFFD54F)),
          const SizedBox(width: 3),
          Text(
            ratingCount == 0 ? '(New)' : '($ratingCount)',
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class ShopNameText extends StatelessWidget {
  final String name;
  final double fontSize;
  final VoidCallback? onTap;

  const ShopNameText({
    super.key,
    required this.name,
    this.fontSize = 18,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final textWidget = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Text(
            name,
            style: TextStyle(
              fontFamily: 'Georgia',
              fontSize: fontSize,
              fontWeight: FontWeight.w700,
              letterSpacing: 0.4,
              color: const Color(0xFF5D1049),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        if (onTap != null) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFFF3E5F5),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: const Color(0xFF5D1049).withValues(alpha: 0.35),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.storefront_outlined,
                  size: 13,
                  color: Color(0xFF5D1049),
                ),
                SizedBox(width: 3),
                Text(
                  'About & Photos',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF5D1049),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );

    if (onTap == null) return textWidget;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: textWidget,
      ),
    );
  }
}

class FoodPhotoBanner extends StatelessWidget {
  final String? photoBase64;
  final List<String> photosBase64;
  final List<String> photoLabels;
  final String title;
  final String category;
  final double height;

  const FoodPhotoBanner({
    super.key,
    this.photoBase64,
    this.photosBase64 = const [],
    this.photoLabels = const [],
    this.title = '',
    required this.category,
    this.height = 230,
  });

  @override
  Widget build(BuildContext context) {
    return SmartFoodVisualBanner(
      photoBase64: photoBase64,
      photosBase64: photosBase64,
      photoLabels: photoLabels,
      title: title,
      category: category,
      height: height,
    );
  }
}

class FoodEndsCountdownBadge extends StatefulWidget {
  final int? endsAtMillis;

  const FoodEndsCountdownBadge({
    super.key,
    required this.endsAtMillis,
  });

  @override
  State<FoodEndsCountdownBadge> createState() => _FoodEndsCountdownBadgeState();
}

class _FoodEndsCountdownBadgeState extends State<FoodEndsCountdownBadge> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    _updateRemaining();
    if (widget.endsAtMillis != null) {
      _timer = Timer.periodic(
        const Duration(seconds: 1),
        (_) => _updateRemaining(),
      );
    }
  }

  @override
  void didUpdateWidget(covariant FoodEndsCountdownBadge oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.endsAtMillis != widget.endsAtMillis) {
      _updateRemaining();
    }
  }

  void _updateRemaining() {
    if (widget.endsAtMillis == null) return;
    final endTime = DateTime.fromMillisecondsSinceEpoch(widget.endsAtMillis!);
    final diff = endTime.difference(DateTime.now());
    if (mounted) {
      setState(() {
        _remaining = diff.isNegative ? Duration.zero : diff;
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.endsAtMillis == null) {
      return const SizedBox.shrink();
    }

    final isEnded = _remaining.inSeconds <= 0;
    final totalMins = _remaining.inMinutes;
    final secs = (_remaining.inSeconds % 60).toString().padLeft(2, '0');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: isEnded ? Colors.grey.shade200 : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: isEnded ? Colors.grey.shade400 : const Color(0xFFFF9800),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.timer_outlined,
            size: 15,
            color: isEnded ? Colors.grey.shade700 : const Color(0xFFE65100),
          ),
          const SizedBox(width: 5),
          Text(
            isEnded ? 'Food ended' : 'Food ends in $totalMins min ${secs}s',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: isEnded ? Colors.grey.shade700 : const Color(0xFFE65100),
            ),
          ),
        ],
      ),
    );
  }
}

class DashedDivider extends StatelessWidget {
  final Color color;

  const DashedDivider({super.key, this.color = const Color(0xFFBDBDBD)});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const dashWidth = 6.0;
        const dashSpace = 4.0;
        final dashCount =
            (constraints.constrainWidth() / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: 1.2,
              child: DecoratedBox(decoration: BoxDecoration(color: color)),
            );
          }),
        );
      },
    );
  }
}

void showShopDetailsSheet(
  BuildContext context, {
  required String storeId,
  required String fallbackName,
  required String fallbackArea,
  String fallbackAbout = '',
}) {
  showModernCafeProfileSheet(
    context,
    storeId: storeId,
    fallbackName: fallbackName,
    fallbackArea: fallbackArea,
    fallbackAbout: fallbackAbout,
  );
}

// ============================================================================
// REAL-TIME ROLE, MOODBIDRI MAP PIN & WELCOME ROUTER
// ============================================================================
class RoleRouter extends StatefulWidget {
  const RoleRouter({super.key});

  @override
  State<RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<RoleRouter> {
  String _selectedRole = 'customer';
  String _selectedArea = kMoodbidriPlaces.first;
  double _pinX = 0.50;
  double _pinY = 0.50;
  final _nameController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _aboutController = TextEditingController();
  bool _isSaving = false;
  String? _welcomeTriggeredForUid;

  @override
  void dispose() {
    _nameController.dispose();
    _landmarkController.dispose();
    _aboutController.dispose();
    super.dispose();
  }

  void _triggerWelcomePopup({
    required String uid,
    required String name,
    required String role,
    required String area,
  }) {
    if (_welcomeTriggeredForUid == uid) return;
    _welcomeTriggeredForUid = uid;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (dlgCtx) => WelcomeCelebrationDialog(
          userName: name,
          role: role,
          area: area,
          onGetStarted: () async {
            Navigator.of(dlgCtx).pop();
            try {
              await FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .update({'showWelcome': false});
            } catch (_) {}
          },
        ),
      );
    });
  }

  Future<void> _saveProfile(User user) async {
    final name = _nameController.text.trim();
    final landmark = _landmarkController.text.trim();
    if (name.isEmpty || landmark.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please enter your name and Shop/Home landmark.'),
        ),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': name,
        'email': user.email ?? '',
        'role': _selectedRole,
        'area': _selectedArea,
        'landmark': landmark,
        'pinX': _pinX,
        'pinY': _pinY,
        'city': 'Moodbidri',
        'showWelcome': true,
        if (_selectedRole == 'customer') 'favoriteStoreIds': <String>[],
        if (_selectedRole == 'store') 'rating': 5.0,
        if (_selectedRole == 'store') 'ratingCount': 0,
        if (_selectedRole == 'store') 'about': _aboutController.text.trim(),
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Failed to save profile: $e')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser!;

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red, size: 48),
                    const SizedBox(height: 12),
                    Text(
                      'Database error: ${snapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    FilledButton(
                      onPressed: () => FirebaseAuth.instance.signOut(),
                      child: const Text('Sign Out'),
                    ),
                  ],
                ),
              ),
            ),
          );
        }

        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            body: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 460),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            'Complete Your Moodbidri Profile',
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          SegmentedButton<String>(
                            segments: const [
                              ButtonSegment(
                                value: 'customer',
                                label: Text('Customer'),
                                icon: Icon(Icons.person),
                              ),
                              ButtonSegment(
                                value: 'store',
                                label: Text('Bakery / Cafe'),
                                icon: Icon(Icons.storefront),
                              ),
                              ButtonSegment(
                                value: 'delivery',
                                label: Text('Delivery'),
                                icon: Icon(Icons.delivery_dining),
                              ),
                            ],
                            selected: {_selectedRole},
                            onSelectionChanged: (val) {
                              setState(() => _selectedRole = val.first);
                            },
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _nameController,
                            decoration: InputDecoration(
                              labelText: _selectedRole == 'store'
                                  ? 'Bakery or Cafe Name *'
                                  : (_selectedRole == 'delivery'
                                      ? 'Delivery Partner Name *'
                                      : 'Your Full Name *'),
                              border: const OutlineInputBorder(),
                            ),
                          ),
                          const SizedBox(height: 16),
                          MoodbidriLocationPicker(
                            role: _selectedRole,
                            selectedArea: _selectedArea,
                            pinX: _pinX,
                            pinY: _pinY,
                            landmarkController: _landmarkController,
                            onAreaChanged: (val) {
                              setState(() => _selectedArea = val);
                            },
                            onPinMoved: (x, y) {
                              setState(() {
                                _pinX = x;
                                _pinY = y;
                              });
                            },
                          ),
                          if (_selectedRole == 'store') ...[
                            const SizedBox(height: 16),
                            TextField(
                              controller: _aboutController,
                              maxLines: 2,
                              decoration: const InputDecoration(
                                labelText: 'About Your Cafe / Specialty',
                                hintText:
                                    'e.g., Fresh shawarma, tikka, masala dosa & puffs',
                                border: OutlineInputBorder(),
                              ),
                            ),
                          ],
                          const SizedBox(height: 20),
                          SizedBox(
                            width: double.infinity,
                            height: 46,
                            child: FilledButton(
                              onPressed:
                                  _isSaving ? null : () => _saveProfile(user),
                              child: _isSaving
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text('Save & Continue'),
                            ),
                          ),
                          TextButton(
                            onPressed: () => FirebaseAuth.instance.signOut(),
                            child: const Text('Sign Out'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final role = (data?['role'] ?? 'customer').toString();
        final name = (data?['name'] ?? user.email ?? 'User').toString();
        final savedArea = (data?['area'] ?? '').toString();
        final area = kMoodbidriPlaces.contains(savedArea)
            ? savedArea
            : kMoodbidriPlaces.first;
        final String landmark = (data?['landmark'] ?? '').toString();
        final Offset fallbackPin =
            kMoodbidriDefaultCoords[area] ?? const Offset(0.50, 0.50);
        final double pinX =
            (data?['pinX'] as num?)?.toDouble() ?? fallbackPin.dx;
        final double pinY =
            (data?['pinY'] as num?)?.toDouble() ?? fallbackPin.dy;
        final bool showWelcome = data?['showWelcome'] == true;
        final List<String> favoriteStoreIds =
            (data?['favoriteStoreIds'] is List)
                ? (data!['favoriteStoreIds'] as List)
                    .map((e) => e.toString())
                    .toList()
                : const [];

        if (showWelcome) {
          _triggerWelcomePopup(
            uid: user.uid,
            name: name,
            role: role,
            area: area,
          );
        }

        if (role == 'delivery') {
          return DeliveryPartnerScreen(
            partnerId: user.uid,
            partnerName: name,
            partnerArea: area,
          );
        }

        if (role == 'store') {
          final double rating = (data?['rating'] ?? 5.0).toDouble();
          final int ratingCount = (data?['ratingCount'] ?? 0) as int;
          final String about = (data?['about'] ?? '').toString();
          return StoreHomeScreen(
            storeId: user.uid,
            storeName: name,
            storeArea: area,
            storeLandmark: landmark,
            storePinX: pinX,
            storePinY: pinY,
            storeRating: rating,
            ratingCount: ratingCount,
            storeAbout: about,
          );
        }

        return CustomerHomeScreen(
          customerId: user.uid,
          customerName: name,
          customerArea: area,
          customerLandmark: landmark,
          customerPinX: pinX,
          customerPinY: pinY,
          favoriteStoreIds: favoriteStoreIds,
        );
      },
    );
  }
}

// ============================================================================
// 1. AUTHENTICATION SCREEN (WITH MOODBIDRI SHOP / HOME MAP PINNING)
// ============================================================================
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  bool _isLogin = true;
  bool _isLoading = false;
  String _selectedRole = 'customer';
  String _selectedArea = kMoodbidriPlaces.first;
  double _pinX = 0.50;
  double _pinY = 0.50;

  final _nameController = TextEditingController();
  final _landmarkController = TextEditingController();
  final _aboutController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _landmarkController.dispose();
    _aboutController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();
    final landmark = _landmarkController.text.trim();

    if (email.isEmpty ||
        password.isEmpty ||
        (!_isLogin && (name.isEmpty || landmark.isEmpty))) {
      _showMessage(
        _isLogin
            ? 'Please enter email and password.'
            : 'Please fill in all fields including your Shop/Home landmark in Moodbidri.',
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      if (_isLogin) {
        await FirebaseAuth.instance.signInWithEmailAndPassword(
          email: email,
          password: password,
        );
      } else {
        final credential =
            await FirebaseAuth.instance.createUserWithEmailAndPassword(
          email: email,
          password: password,
        );

        await FirebaseFirestore.instance
            .collection('users')
            .doc(credential.user!.uid)
            .set({
          'name': name,
          'email': email,
          'role': _selectedRole,
          'area': _selectedArea,
          'landmark': landmark,
          'pinX': _pinX,
          'pinY': _pinY,
          'city': 'Moodbidri',
          'showWelcome': true,
          if (_selectedRole == 'customer') 'favoriteStoreIds': <String>[],
          if (_selectedRole == 'store') 'rating': 5.0,
          if (_selectedRole == 'store') 'ratingCount': 0,
          if (_selectedRole == 'store') 'about': _aboutController.text.trim(),
          'createdAt': FieldValue.serverTimestamp(),
        });
      }
    } on FirebaseAuthException catch (e) {
      _showMessage(e.message ?? 'Authentication failed.');
    } catch (e) {
      _showMessage('Something went wrong: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _showMessage(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8F5),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Card(
              elevation: 2,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.shopping_bag_rounded,
                      size: 56,
                      color: Color(0xFF1B5E20),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Surplus Food Rescue',
                      style:
                          Theme.of(context).textTheme.headlineSmall?.copyWith(
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF1B5E20),
                              ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _isLogin
                          ? 'Sign in to rescue food in Moodbidri'
                          : 'Pin your Shop or Home on the Moodbidri map to begin',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: Colors.grey[700]),
                    ),
                    const SizedBox(height: 24),
                    if (!_isLogin) ...[
                      SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'customer',
                            label: Text('Customer'),
                            icon: Icon(Icons.person),
                          ),
                          ButtonSegment(
                            value: 'store',
                            label: Text('Bakery / Cafe'),
                            icon: Icon(Icons.storefront),
                          ),
                          ButtonSegment(
                            value: 'delivery',
                            label: Text('Delivery'),
                            icon: Icon(Icons.delivery_dining),
                          ),
                        ],
                        selected: {_selectedRole},
                        onSelectionChanged: (newSelection) {
                          setState(() => _selectedRole = newSelection.first);
                        },
                      ),
                      const SizedBox(height: 16),
                      TextField(
                        controller: _nameController,
                        decoration: InputDecoration(
                          labelText: _selectedRole == 'store'
                              ? 'Bakery or Cafe Name *'
                              : (_selectedRole == 'delivery'
                                  ? 'Delivery Partner Name *'
                                  : 'Your Full Name *'),
                          prefixIcon: const Icon(Icons.badge_outlined),
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 16),
                      MoodbidriLocationPicker(
                        role: _selectedRole,
                        selectedArea: _selectedArea,
                        pinX: _pinX,
                        pinY: _pinY,
                        landmarkController: _landmarkController,
                        onAreaChanged: (val) {
                          setState(() => _selectedArea = val);
                        },
                        onPinMoved: (x, y) {
                          setState(() {
                            _pinX = x;
                            _pinY = y;
                          });
                        },
                      ),
                      if (_selectedRole == 'store') ...[
                        const SizedBox(height: 16),
                        TextField(
                          controller: _aboutController,
                          maxLines: 2,
                          decoration: const InputDecoration(
                            labelText: 'About Your Cafe (Optional)',
                            hintText:
                                'e.g., Freshly baked shawarma, tikka, masala dosa & pastries',
                            prefixIcon: Icon(Icons.info_outline),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                      const SizedBox(height: 16),
                    ],
                    TextField(
                      controller: _emailController,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                        labelText: 'Email',
                        prefixIcon: Icon(Icons.email_outlined),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _passwordController,
                      obscureText: true,
                      decoration: const InputDecoration(
                        labelText: 'Password (min 6 characters)',
                        prefixIcon: Icon(Icons.lock_outline),
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 24),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton(
                        onPressed: _isLoading ? null : _submitAuth,
                        child: _isLoading
                            ? const SizedBox(
                                height: 20,
                                width: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : Text(_isLogin ? 'Sign In' : 'Create Account'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: () => setState(() => _isLogin = !_isLogin),
                      child: Text(
                        _isLogin
                            ? "Don't have an account? Sign Up"
                            : 'Already have an account? Sign In',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ============================================================================
// 2. BAKERY / CAFE DASHBOARD (LISTINGS + ORDERS + EARNINGS & IMPACT)
// ============================================================================
class StoreHomeScreen extends StatefulWidget {
  final String storeId;
  final String storeName;
  final String storeArea;
  final String storeLandmark;
  final double storePinX;
  final double storePinY;
  final double storeRating;
  final int ratingCount;
  final String storeAbout;

  const StoreHomeScreen({
    super.key,
    required this.storeId,
    required this.storeName,
    required this.storeArea,
    this.storeLandmark = '',
    this.storePinX = 0.50,
    this.storePinY = 0.50,
    required this.storeRating,
    required this.ratingCount,
    required this.storeAbout,
  });

  @override
  State<StoreHomeScreen> createState() => _StoreHomeScreenState();
}

class _StoreHomeScreenState extends State<StoreHomeScreen> {
  int _tabIndex = 0;

  void _editAboutDialog() {
    openManageCafeAboutAndPhotosSheet(
      context,
      storeId: widget.storeId,
      currentAbout: widget.storeAbout,
    );
  }

  void _openRelistSheet(DocumentSnapshot bagDoc) {
    final data = bagDoc.data() as Map<String, dynamic>;
    final String title = (data['title'] ?? 'Surprise Bag').toString();
    final String category = (data['category'] ?? 'Snacks').toString();
    final List<String> photosList = _extractPhotosList(data);
    final List<String> photoLabels = _extractPhotoLabelsList(data);
    final int currentLeftover = (data['quantity'] ?? 0) as int;
    final int prevInitial = (data['initialQuantity'] ?? 5) as int;
    final int suggestedQty = currentLeftover > 0
        ? currentLeftover
        : (prevInitial > 0 ? prevInitial : 5);

    final qtyCtrl = TextEditingController(text: '$suggestedQty');
    final priceCtrl =
        TextEditingController(text: '${data['rescuePrice'] ?? 55}');
    DateTime endsAt = DateTime.now().add(const Duration(minutes: 60));
    int? selectedPresetMins = 60;
    bool isSaving = false;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final int minsLeft =
              max(1, endsAt.difference(DateTime.now()).inMinutes);
          final String formattedClock =
              TimeOfDay.fromDateTime(endsAt).format(ctx);

          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 20,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(
                        Icons.refresh_rounded,
                        color: Color(0xFF1B5E20),
                        size: 26,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          'Re-list / Extend "$title"',
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'All uploaded dish photos and labels stay saved. Update quantity & timer to go live immediately!',
                    style: TextStyle(fontSize: 12.5, color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: SmartFoodVisualBanner(
                      photosBase64: photosList,
                      photoLabels: photoLabels,
                      title: title,
                      category: category,
                      height: 165,
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: qtyCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Available Quantity',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          controller: priceCtrl,
                          keyboardType: TextInputType.number,
                          decoration: const InputDecoration(
                            labelText: 'Offer Price (₹)',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    children: [3, 5, 10, 15].map((q) {
                      return ActionChip(
                        label: Text('$q items'),
                        onPressed: () {
                          setSheetState(() => qtyCtrl.text = '$q');
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Extend / Reset Food Ends Timer:',
                    style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
                  ),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    children: [30, 45, 60, 90, 120].map((mins) {
                      return ChoiceChip(
                        label: Text('$mins min'),
                        selected: selectedPresetMins == mins,
                        onSelected: (_) {
                          setSheetState(() {
                            selectedPresetMins = mins;
                            endsAt =
                                DateTime.now().add(Duration(minutes: mins));
                          });
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 10),
                  InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () async {
                      final pickedTime = await showTimePicker(
                        context: ctx,
                        initialTime: TimeOfDay.fromDateTime(endsAt),
                        helpText: 'Select New End Time on Clock',
                      );
                      if (pickedTime != null) {
                        final now = DateTime.now();
                        var dt = DateTime(
                          now.year,
                          now.month,
                          now.day,
                          pickedTime.hour,
                          pickedTime.minute,
                        );
                        if (!dt.isAfter(now)) {
                          dt = dt.add(const Duration(days: 1));
                        }
                        setSheetState(() {
                          selectedPresetMins = null;
                          endsAt = dt;
                        });
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF3E0),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: const Color(0xFFFF9800)),
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.access_time_filled,
                            color: Color(0xFFE65100),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Ends at $formattedClock ($minsLeft min left)',
                              style: const TextStyle(
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF4E342E),
                              ),
                            ),
                          ),
                          const Text(
                            'Change Clock',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: Color(0xFFE65100),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.icon(
                      icon: const Icon(Icons.publish),
                      label: Text(
                        isSaving ? 'Updating...' : 'Go Live Now',
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      onPressed: isSaving
                          ? null
                          : () async {
                              final newQty = int.tryParse(qtyCtrl.text.trim());
                              final newPrice =
                                  int.tryParse(priceCtrl.text.trim());
                              if (newQty == null ||
                                  newQty <= 0 ||
                                  newPrice == null ||
                                  newPrice <= 0) {
                                ScaffoldMessenger.of(context).showSnackBar(
                                  const SnackBar(
                                    content: Text(
                                      'Enter a valid quantity and price.',
                                    ),
                                  ),
                                );
                                return;
                              }

                              setSheetState(() => isSaving = true);
                              try {
                                final int qtyDelta =
                                    max(0, newQty - currentLeftover);
                                await bagDoc.reference.update({
                                  'quantity': newQty,
                                  'initialQuantity': prevInitial + qtyDelta,
                                  'rescuePrice': newPrice,
                                  'endsAtMillis':
                                      endsAt.millisecondsSinceEpoch,
                                  'createdAtMillis':
                                      DateTime.now().millisecondsSinceEpoch,
                                  'createdAt': FieldValue.serverTimestamp(),
                                });

                                if (ctx.mounted) Navigator.pop(ctx);
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        '"$title" is live again with $newQty items!',
                                      ),
                                    ),
                                  );
                                }
                              } catch (e) {
                                if (mounted) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(content: Text('Error: $e')),
                                  );
                                }
                              } finally {
                                if (ctx.mounted) {
                                  setSheetState(() => isSaving = false);
                                }
                              }
                            },
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void _openAddBagSheet() {
    final titleCtrl =
        TextEditingController(text: 'Shawarma, Tikka & Masala Dosa');
    final origPriceCtrl = TextEditingController(text: '120');
    final rescuePriceCtrl = TextEditingController(text: '55');
    final qtyCtrl = TextEditingController(text: '8');

    String dietType = 'Non-Veg';
    String category = 'Snacks';
    String selectedArea = widget.storeArea;
    DateTime endsAt = DateTime.now().add(const Duration(minutes: 60));
    int? selectedPresetMins = 60;
    final List<String> photosBase64List = [];
    final List<TextEditingController> slideLabelCtrls = [];
    bool isProcessingPhoto = false;
    bool isPublishing = false;

    const List<String> sampleDishHints = [
      'e.g., Chicken Shawarma',
      'e.g., Paneer / Chicken Tikka',
      'e.g., Masala Dosa',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final int minsLeft =
                max(1, endsAt.difference(DateTime.now()).inMinutes);
            final String formattedClock =
                TimeOfDay.fromDateTime(endsAt).format(ctx);

           Future<void> addDishPhoto() async {
              if (photosBase64List.length >= 3) return;

              ImageSource? source = ImageSource.gallery;
              if (!kIsWeb) {
                source = await showDialog<ImageSource>(
                  context: ctx,
                  builder: (dlgCtx) => AlertDialog(
                    title: const Text('Add Dish Photo'),
                    content: const Text('Choose where to get your food photo:'),
                    actions: [
                      TextButton.icon(
                        onPressed: () =>
                            Navigator.pop(dlgCtx, ImageSource.camera),
                        icon: const Icon(Icons.camera_alt),
                        label: const Text('Camera'),
                      ),
                      FilledButton.icon(
                        onPressed: () =>
                            Navigator.pop(dlgCtx, ImageSource.gallery),
                        icon: const Icon(Icons.photo_library),
                        label: const Text('Gallery'),
                      ),
                    ],
                  ),
                );
              }
              if (source == null) return;

              setSheetState(() => isProcessingPhoto = true);
              try {
                final picker = ImagePicker();
                final picked = await picker.pickImage(
                  source: source,
                  maxWidth: 480,
                  maxHeight: 480,
                  imageQuality: 50,
                  requestFullMetadata: false,
                );
                if (picked != null) {
                  final bytes = await picked.readAsBytes();
                  if (bytes.length > 300000) {
                    if (ctx.mounted) {
                      showDialog(
                        context: ctx,
                        builder: (dCtx) => AlertDialog(
                          title: const Text('Photo Too Large'),
                          content: Text(
                            'Selected image is ${(bytes.length / 1024).round()} KB (limit is 300 KB). Please choose a smaller photo.',
                          ),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(dCtx),
                              child: const Text('OK'),
                            ),
                          ],
                        ),
                      );
                    }
                  } else {
                    setSheetState(() {
                      photosBase64List.add(base64Encode(bytes));
                      slideLabelCtrls.add(TextEditingController());
                    });
                  }
                }
              } catch (e) {
                if (ctx.mounted) {
                  showDialog(
                    context: ctx,
                    builder: (dCtx) => AlertDialog(
                      title: const Text('Photo Upload Issue'),
                      content: Text(
                        'Could not load photo ($e). Allow Camera/Photos permission in settings.',
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(dCtx),
                          child: const Text('OK'),
                        ),
                      ],
                    ),
                  );
                }
              } finally {
                if (ctx.mounted) {
                  setSheetState(() => isProcessingPhoto = false);
                }
              }
            }

            return Padding(
              padding: EdgeInsets.only(
                left: 20,
                right: 20,
                top: 20,
                bottom: MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Post Surplus Food',
                          style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                        ),
                        ShopRatingBadge(
                          rating: widget.storeRating,
                          ratingCount: widget.ratingCount,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 200,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1F5F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFF1B5E20),
                          width: 1.5,
                        ),
                      ),
                      child: isProcessingPhoto
                          ? const Center(child: CircularProgressIndicator())
                          : SmartFoodVisualBanner(
                              photosBase64: photosBase64List,
                              photoLabels: slideLabelCtrls
                                  .map((c) => c.text.trim())
                                  .toList(),
                              title: titleCtrl.text,
                              category: category,
                              height: 196,
                              borderRadius: BorderRadius.circular(10),
                            ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.tonalIcon(
                            onPressed: isProcessingPhoto ||
                                    photosBase64List.length >= 3
                                ? null
                                : addDishPhoto,
                            icon: const Icon(Icons.add_a_photo, size: 18),
                            label: Text(
                              photosBase64List.isEmpty
                                  ? 'Add Dish Photos (Up to 3)'
                                  : 'Add Slide Photo (${photosBase64List.length}/3)',
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (photosBase64List.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      const Text(
                        'Label Each Photo Slide (Shown as slides move left):',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 12.5,
                          color: Color(0xFF1B5E20),
                        ),
                      ),
                      const SizedBox(height: 6),
                      ...List.generate(photosBase64List.length, (idx) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.memory(
                                  base64Decode(photosBase64List[idx]),
                                  width: 44,
                                  height: 44,
                                  fit: BoxFit.cover,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: slideLabelCtrls[idx],
                                  onChanged: (_) => setSheetState(() {}),
                                  decoration: InputDecoration(
                                    labelText: 'Slide ${idx + 1} Dish Name',
                                    hintText: sampleDishHints[
                                        idx % sampleDishHints.length],
                                    isDense: true,
                                    border: const OutlineInputBorder(),
                                  ),
                                ),
                              ),
                              IconButton(
                                tooltip: 'Remove Slide ${idx + 1}',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.red,
                                ),
                                onPressed: () {
                                  setSheetState(() {
                                    photosBase64List.removeAt(idx);
                                    slideLabelCtrls[idx].dispose();
                                    slideLabelCtrls.removeAt(idx);
                                  });
                                },
                              ),
                            ],
                          ),
                        );
                      }),
                    ],
                    const SizedBox(height: 10),
                    TextField(
                      controller: titleCtrl,
                      onChanged: (_) => setSheetState(() {}),
                      decoration: const InputDecoration(
                        labelText:
                            'Food / Dishes Title (e.g., Shawarma, Tikka, Masala Dosa)',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: category,
                            decoration: const InputDecoration(
                              labelText: 'Category',
                              border: OutlineInputBorder(),
                            ),
                            items: kFoodCategories
                                .map((cat) => DropdownMenuItem(
                                      value: cat,
                                      child: Text(cat),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() => category = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: selectedArea,
                            decoration: const InputDecoration(
                              labelText: 'Location',
                              border: OutlineInputBorder(),
                            ),
                            items: kMoodbidriPlaces
                                .map((place) => DropdownMenuItem(
                                      value: place,
                                      child: Text(place),
                                    ))
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setSheetState(() => selectedArea = val);
                              }
                            },
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        segments: const [
                          ButtonSegment(
                            value: 'Veg',
                            label: DietSymbol(dietType: 'Veg'),
                          ),
                          ButtonSegment(
                            value: 'Non-Veg',
                            label: DietSymbol(dietType: 'Non-Veg'),
                          ),
                        ],
                        selected: {dietType},
                        onSelectionChanged: (val) {
                          setSheetState(() => dietType = val.first);
                        },
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: origPriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Original (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: rescuePriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Offer Price (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Total Items',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Food Ends In (Quick Minutes or Set Clock):',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 8,
                      runSpacing: 6,
                      children: [30, 45, 60, 90, 120].map((mins) {
                        return ChoiceChip(
                          label: Text('$mins min'),
                          selected: selectedPresetMins == mins,
                          onSelected: (_) {
                            setSheetState(() {
                              selectedPresetMins = mins;
                              endsAt =
                                  DateTime.now().add(Duration(minutes: mins));
                            });
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () async {
                        final pickedTime = await showTimePicker(
                          context: ctx,
                          initialTime: TimeOfDay.fromDateTime(endsAt),
                          helpText: 'Select Exact Clock Time When Food Ends',
                        );
                        if (pickedTime != null) {
                          final now = DateTime.now();
                          var dt = DateTime(
                            now.year,
                            now.month,
                            now.day,
                            pickedTime.hour,
                            pickedTime.minute,
                          );
                          if (!dt.isAfter(now)) {
                            dt = dt.add(const Duration(days: 1));
                          }
                          setSheetState(() {
                            selectedPresetMins = null;
                            endsAt = dt;
                          });
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFFF3E0),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFFFF9800),
                            width: 1.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.access_time_filled,
                              color: Color(0xFFE65100),
                              size: 24,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Ends at $formattedClock ($minsLeft min left)',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 14,
                                      color: Color(0xFF4E342E),
                                    ),
                                  ),
                                  Text(
                                    'Tap here to set exact time on clock',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.grey.shade700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 5,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE65100),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: const Text(
                                'Set Clock',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.publish),
                        label: Text(
                          isPublishing
                              ? 'Publishing...'
                              : 'Publish Food Listing',
                        ),
                        onPressed: isPublishing
                            ? null
                            : () async {
                                final orig =
                                    int.tryParse(origPriceCtrl.text.trim());
                                final rescue =
                                    int.tryParse(rescuePriceCtrl.text.trim());
                                final qty = int.tryParse(qtyCtrl.text.trim());

                                if (titleCtrl.text.trim().isEmpty ||
                                    orig == null ||
                                    rescue == null ||
                                    qty == null ||
                                    qty <= 0) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text(
                                        'Please enter valid prices & quantity.',
                                      ),
                                    ),
                                  );
                                  return;
                                }

                                setSheetState(() => isPublishing = true);
                                try {
                                  final labelsList = slideLabelCtrls
                                      .map((c) => c.text.trim())
                                      .toList();

                                  await FirebaseFirestore.instance
                                      .collection('bags')
                                      .add({
                                    'storeId': widget.storeId,
                                    'storeName': widget.storeName,
                                    'storeAbout': widget.storeAbout,
                                    'storeRating': widget.storeRating,
                                    'ratingCount': widget.ratingCount,
                                    'area': selectedArea,
                                    'storeLandmark': widget.storeLandmark,
                                    'storePinX': widget.storePinX,
                                    'storePinY': widget.storePinY,
                                    'category': category,
                                    'title': titleCtrl.text.trim(),
                                    'dietType': dietType,
                                    'originalPrice': orig,
                                    'rescuePrice': rescue,
                                    'initialQuantity': qty,
                                    'quantity': qty,
                                    'photoBase64': photosBase64List.isNotEmpty
                                        ? photosBase64List.first
                                        : '',
                                    'photosBase64': photosBase64List,
                                    'photoLabels': labelsList,
                                    'endsAtMillis':
                                        endsAt.millisecondsSinceEpoch,
                                    'createdAtMillis':
                                        DateTime.now().millisecondsSinceEpoch,
                                    'city': 'Moodbidri',
                                    'createdAt': FieldValue.serverTimestamp(),
                                  });

                                  if (ctx.mounted) Navigator.pop(ctx);
                                } catch (e) {
                                  if (mounted) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text('Publish failed: $e'),
                                      ),
                                    );
                                  }
                                } finally {
                                  if (ctx.mounted) {
                                    setSheetState(() => isPublishing = false);
                                  }
                                }
                              },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _verifyPinDialog(String orderId, String expectedPin, String bagTitle) {
    final pinCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verify Customer PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ask the customer for their 4-digit PIN for "$bagTitle":'),
            const SizedBox(height: 12),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              decoration: const InputDecoration(
                labelText: '4-Digit PIN',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () async {
              if (pinCtrl.text.trim() == expectedPin) {
                await FirebaseFirestore.instance
                    .collection('orders')
                    .doc(orderId)
                    .update({
                  'status': 'picked_up',
                  'riderProgress': 1.0,
                });
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('PIN verified! Food marked as picked up.'),
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Incorrect PIN. Ask the customer to check.'),
                  ),
                );
              }
            },
            child: const Text('Confirm Handover'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Flexible(
              child: ShopNameText(
                name: widget.storeName,
                fontSize: 19,
                onTap: () => showShopDetailsSheet(
                  context,
                  storeId: widget.storeId,
                  fallbackName: widget.storeName,
                  fallbackArea: widget.storeArea,
                  fallbackAbout: widget.storeAbout,
                ),
              ),
            ),
            const SizedBox(width: 8),
            ShopRatingBadge(
              rating: widget.storeRating,
              ratingCount: widget.ratingCount,
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'About & Shop/Food/Menu Photos',
            icon: const Icon(Icons.photo_library_outlined),
            onPressed: _editAboutDialog,
          ),
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      floatingActionButton: _tabIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _openAddBagSheet,
              icon: const Icon(Icons.add_a_photo),
              label: const Text('Post Food'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'My Listings',
          ),
          NavigationDestination(
            icon: Icon(Icons.pin_outlined),
            selectedIcon: Icon(Icons.pin),
            label: 'Customer Orders',
          ),
          NavigationDestination(
            icon: Icon(Icons.analytics_outlined),
            selectedIcon: Icon(Icons.analytics),
            label: 'Earnings',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              StoreImpactBanner(storeId: widget.storeId),
              if (_tabIndex == 0)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 4),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: _editAboutDialog,
                      icon: const Icon(Icons.add_photo_alternate, size: 18),
                      label: const Text(
                        'Manage Cafe About & Shop / Food / Menu Photos',
                      ),
                    ),
                  ),
                ),
              Expanded(
                child: _tabIndex == 0
                    ? _buildMyBagsList()
                    : (_tabIndex == 1
                        ? _buildStoreOrdersList()
                        : _buildStoreEarningsDashboard()),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatChip({
    required String label,
    required String value,
    required Color bgColor,
    required Color textColor,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w900,
                color: textColor,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: textColor.withValues(alpha: 0.85),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMyBagsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bags')
          .where('storeId', isEqualTo: widget.storeId)
          .snapshots(),
      builder: (context, bagsSnapshot) {
        if (bagsSnapshot.hasError) {
          return Center(
            child: Text('Error loading listings: ${bagsSnapshot.error}'),
          );
        }
        if (bagsSnapshot.connectionState == ConnectionState.waiting &&
            !bagsSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final bagDocs = [...(bagsSnapshot.data?.docs ?? [])];
        bagDocs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          return _extractCreatedMillis(bData)
              .compareTo(_extractCreatedMillis(aData));
        });

        if (bagDocs.isEmpty) {
          return const Center(
            child: Text(
              'Your cafe is live to customers!\nTap "+ Post Food" to list items.',
              textAlign: TextAlign.center,
            ),
          );
        }

        return StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance
              .collection('orders')
              .where('storeId', isEqualTo: widget.storeId)
              .snapshots(),
          builder: (context, ordersSnapshot) {
            final allStoreOrders = ordersSnapshot.data?.docs ?? [];

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: bagDocs.length,
              itemBuilder: (context, index) {
                final doc = bagDocs[index];
                final data = doc.data() as Map<String, dynamic>;
                final int leftoverQty = (data['quantity'] ?? 0) as int;
                final area = data['area'] ?? widget.storeArea;
                final category = data['category'] ?? 'Bakery & Cakes';
                final diet = data['dietType'] ?? 'Veg';
                final photosList = _extractPhotosList(data);
                final photoLabels = _extractPhotoLabelsList(data);
                final bool expired = _isFoodExpired(data);
                final bool needsRelist = expired || leftoverQty == 0;

                final itemOrders = allStoreOrders.where((oDoc) {
                  final oData = oDoc.data() as Map<String, dynamic>;
                  return oData['bagId'] == doc.id;
                }).toList();

                final int totalOrdered =
                    itemOrders.fold<int>(0, (total, oDoc) {
                      final oData = oDoc.data() as Map<String, dynamic>;
                      return total + ((oData['quantity'] ?? 1) as int);
                    });

                final int totalPosted = (data['initialQuantity'] as int?) ??
                    (leftoverQty + totalOrdered);

                return Card(
                  margin: const EdgeInsets.only(bottom: 16),
                  clipBehavior: Clip.antiAlias,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      FoodPhotoBanner(
                        photosBase64: photosList,
                        photoLabels: photoLabels,
                        title: (data['title'] ?? '').toString(),
                        category: category,
                        height: 205,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(14),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                DietSymbol(dietType: diet, showLabel: false),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    data['title'] ?? 'Surprise Bag',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                IconButton(
                                  icon: const Icon(
                                    Icons.delete_outline,
                                    color: Colors.red,
                                  ),
                                  onPressed: () => doc.reference.delete(),
                                ),
                              ],
                            ),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                LocationBadge(location: area),
                                Chip(
                                  label: Text(
                                    category,
                                    style: const TextStyle(fontSize: 11),
                                  ),
                                  visualDensity: VisualDensity.compact,
                                ),
                                Text(
                                  '₹${data['rescuePrice']} (was ₹${data['originalPrice']})',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                _buildStatChip(
                                  label: 'Total Posted',
                                  value: '$totalPosted',
                                  bgColor: const Color(0xFFE3F2FD),
                                  textColor: const Color(0xFF0D47A1),
                                ),
                                const SizedBox(width: 8),
                                _buildStatChip(
                                  label: 'Ordered',
                                  value: '$totalOrdered',
                                  bgColor: const Color(0xFFFFF3E0),
                                  textColor: const Color(0xFFE65100),
                                ),
                                const SizedBox(width: 8),
                                _buildStatChip(
                                  label: 'Leftover',
                                  value: '$leftoverQty',
                                  bgColor: leftoverQty == 0
                                      ? Colors.grey.shade200
                                      : const Color(0xFFE8F5E9),
                                  textColor: leftoverQty == 0
                                      ? Colors.grey.shade700
                                      : const Color(0xFF1B5E20),
                                ),
                              ],
                            ),
                            const SizedBox(height: 10),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                FoodEndsCountdownBadge(
                                  endsAtMillis: data['endsAtMillis'] as int?,
                                ),
                                needsRelist
                                    ? FilledButton.icon(
                                        onPressed: () => _openRelistSheet(doc),
                                        icon: const Icon(
                                          Icons.refresh_rounded,
                                          size: 18,
                                        ),
                                        label: const Text('Re-list Now'),
                                      )
                                    : OutlinedButton.icon(
                                        onPressed: () => _openRelistSheet(doc),
                                        icon: const Icon(
                                          Icons.more_time,
                                          size: 18,
                                        ),
                                        label: const Text('Extend / Restock'),
                                      ),
                              ],
                            ),
                            if (expired) ...[
                              const SizedBox(height: 6),
                              Text(
                                'Hidden from customers (time ended) — tap "Re-list Now" to make live again.',
                                style: TextStyle(
                                  fontSize: 11.5,
                                  color: Colors.orange.shade900,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        );
      },
    );
  }

  Widget _buildStoreOrdersList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('storeId', isEqualTo: widget.storeId)
          .snapshots(),
      builder: (context, ordersSnapshot) {
        if (ordersSnapshot.hasError) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Text(
                'Could not load customer orders: ${ordersSnapshot.error}',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        if (ordersSnapshot.connectionState == ConnectionState.waiting &&
            !ordersSnapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = [...(ordersSnapshot.data?.docs ?? [])];
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          return _extractCreatedMillis(bData)
              .compareTo(_extractCreatedMillis(aData));
        });

        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'No customer orders yet.\nWhen a customer orders your food, their order will appear here.',
              textAlign: TextAlign.center,
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final String status = (data['status'] ?? 'reserved').toString();
            final bool isPickedUp = status == 'picked_up';
            final bool isOutForDelivery = status == 'out_for_delivery';
            final String riderName =
                (data['deliveryPartnerName'] ?? '').toString();
            final int qty = (data['quantity'] ?? 1) as int;

            String statusLabel = 'Order Placed (Waiting to Prepare)';
            if (status == 'preparing') {
              statusLabel = 'Prepared • Waiting for Delivery Partner';
            } else if (isOutForDelivery) {
              statusLabel =
                  'Out for Delivery${riderName.isNotEmpty ? " ($riderName)" : ""}';
            } else if (isPickedUp) {
              statusLabel = 'Delivered & Rescued';
            }

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            '${data['customerName']} — ${data['bagTitle']}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15.5,
                            ),
                          ),
                        ),
                        if (isPickedUp) const StoreHandoverBadge(),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Ordered: $qty ${qty == 1 ? "item" : "items"} • Bill: ₹${data['rescuePrice']}',
                      style: TextStyle(
                        color: Colors.grey.shade800,
                        fontSize: 13,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Status: $statusLabel',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 12.5,
                        color: isPickedUp
                            ? const Color(0xFF1B5E20)
                            : (isOutForDelivery
                                ? const Color(0xFF1565C0)
                                : const Color(0xFFE65100)),
                      ),
                    ),
                    if (!isPickedUp) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          if (status == 'reserved')
                            OutlinedButton.icon(
                              icon: const Icon(
                                Icons.restaurant_rounded,
                                size: 18,
                              ),
                              onPressed: () =>
                                  doc.reference.update({'status': 'preparing'}),
                              label: const Text('Mark Prepared'),
                            ),
                          if (!isOutForDelivery)
                            FilledButton.icon(
                              icon: const Icon(Icons.pin, size: 18),
                              onPressed: () => _verifyPinDialog(
                                doc.id,
                                data['pickupPin'] ?? '',
                                '${data['bagTitle']} (×$qty)',
                              ),
                              label: const Text('Verify Counter PIN'),
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildStoreEarningsDashboard() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('storeId', isEqualTo: widget.storeId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading earnings: ${snapshot.error}'),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = [...(snapshot.data?.docs ?? [])];
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          return _extractCreatedMillis(bData)
              .compareTo(_extractCreatedMillis(aData));
        });

        int collectedRevenue = 0;
        int pendingRevenue = 0;
        int totalPacksRescued = 0;
        final Map<String, int> itemCounts = {};
        final Map<String, int> itemRevenue = {};
        final List<Map<String, dynamic>> completedOrders = [];

        for (final doc in docs) {
          final d = doc.data() as Map<String, dynamic>;
          final int amount = (d['rescuePrice'] ?? 0) as int;
          final int qty = (d['quantity'] ?? 1) as int;
          final String status = (d['status'] ?? 'reserved').toString();
          final String title = (d['bagTitle'] ?? 'Surplus Item').toString();

          if (status == 'picked_up') {
            collectedRevenue += amount;
            totalPacksRescued += qty;
            itemCounts[title] = (itemCounts[title] ?? 0) + qty;
            itemRevenue[title] = (itemRevenue[title] ?? 0) + amount;
            completedOrders.add(d);
          } else {
            pendingRevenue += amount;
          }
        }

        final double co2SavedKg = totalPacksRescued * 0.85;
        final sortedDishes = itemCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.12),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'TOTAL SURPLUS REVENUE COLLECTED',
                    style: TextStyle(
                      color: Color(0xFFFFD54F),
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 1.0,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '₹$collectedRevenue',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 34,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _buildEarningsSubMetric(
                          label: 'Pending Orders',
                          value: '₹$pendingRevenue',
                        ),
                      ),
                      Container(width: 1, height: 30, color: Colors.white24),
                      Expanded(
                        child: _buildEarningsSubMetric(
                          label: 'Packs Rescued',
                          value: '$totalPacksRescued',
                        ),
                      ),
                      Container(width: 1, height: 30, color: Colors.white24),
                      Expanded(
                        child: _buildEarningsSubMetric(
                          label: 'CO₂ Saved',
                          value: '${co2SavedKg.toStringAsFixed(1)} kg',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            if (sortedDishes.isNotEmpty) ...[
              const Text(
                'Top Rescued Dishes',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
              ),
              const SizedBox(height: 8),
              ...sortedDishes.map((entry) {
                final title = entry.key;
                final count = entry.value;
                final rev = itemRevenue[title] ?? 0;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFE8F5E9),
                      child: const Icon(
                        Icons.restaurant,
                        color: Color(0xFF1B5E20),
                        size: 20,
                      ),
                    ),
                    title: Text(
                      title,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text('$count packs rescued'),
                    trailing: Text(
                      '₹$rev',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        color: Color(0xFF1B5E20),
                      ),
                    ),
                  ),
                );
              }),
              const SizedBox(height: 14),
            ],
            const Text(
              'Completed Payout History',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
            ),
            const SizedBox(height: 8),
            if (completedOrders.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                    'No completed pickups yet. Once customers or riders verify the 4-digit PIN, your earnings will appear here.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                ),
              )
            else
              ...completedOrders.map((o) {
                final int qty = (o['quantity'] ?? 1) as int;
                final int bill = (o['rescuePrice'] ?? 0) as int;
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    leading: const Icon(
                      Icons.check_circle,
                      color: Color(0xFF2E7D32),
                    ),
                    title: Text(
                      '${o['bagTitle'] ?? 'Food'} (×$qty)',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    subtitle: Text(
                      'Customer: ${o['customerName'] ?? 'Customer'} • ${o['orderedTimeText'] ?? ''}',
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: Text(
                      '+₹$bill',
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF1B5E20),
                        fontSize: 15,
                      ),
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Widget _buildEarningsSubMetric({
    required String label,
    required String value,
  }) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ============================================================================
// 3. CUSTOMER FEED (FAVORITES + DEAL ALERTS + ONE-TAP ORDER AGAIN)
// ============================================================================
class CustomerHomeScreen extends StatefulWidget {
  final String customerId;
  final String customerName;
  final String customerArea;
  final String customerLandmark;
  final double customerPinX;
  final double customerPinY;
  final List<String> favoriteStoreIds;

  const CustomerHomeScreen({
    super.key,
    required this.customerId,
    required this.customerName,
    required this.customerArea,
    this.customerLandmark = '',
    this.customerPinX = 0.50,
    this.customerPinY = 0.50,
    this.favoriteStoreIds = const [],
  });

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _tabIndex = 0;
  String _selectedCategory = 'All';
  bool _vegOnly = false;
  bool _favoritesOnly = false;
  final _searchCtrl = TextEditingController();
  String _searchQuery = '';

  Timer? _nextExpiryTimer;
  int? _scheduledExpiryMillis;

  @override
  void dispose() {
    _nextExpiryTimer?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _toggleFavoriteCafe(String storeId, String storeName) async {
    if (storeId.isEmpty) return;
    final bool isFav = widget.favoriteStoreIds.contains(storeId);
    try {
      await FirebaseFirestore.instance
          .collection('users')
          .doc(widget.customerId)
          .update({
        'favoriteStoreIds': isFav
            ? FieldValue.arrayRemove([storeId])
            : FieldValue.arrayUnion([storeId]),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            isFav
                ? 'Removed $storeName from Favorite Cafes'
                : '❤️ Added $storeName to Favorite Cafes! You will see their deals first.',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update favorite: $e')),
        );
      }
    }
  }

  Future<void> _orderAgain({
    required String bagId,
    required String storeId,
    required String storeName,
    required String bagTitle,
  }) async {
    try {
      if (bagId.isNotEmpty) {
        final bagDoc = await FirebaseFirestore.instance
            .collection('bags')
            .doc(bagId)
            .get();
        if (bagDoc.exists) {
          final bData = bagDoc.data() as Map<String, dynamic>;
          final int qty = (bData['quantity'] ?? 0) as int;
          if (qty > 0 && !_isFoodExpired(bData)) {
            if (!mounted) return;
            _openQuantitySelector(bagDoc);
            return;
          }
        }
      }

      if (storeId.isNotEmpty) {
        final storeBags = await FirebaseFirestore.instance
            .collection('bags')
            .where('storeId', isEqualTo: storeId)
            .where('quantity', isGreaterThan: 0)
            .get();

        final activeDocs = storeBags.docs.where((d) {
          final data = d.data();
          return !_isFoodExpired(data);
        }).toList();

        if (activeDocs.isNotEmpty) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '"$bagTitle" ended—showing active surplus deal from $storeName!',
              ),
            ),
          );
          _openQuantitySelector(activeDocs.first);
          return;
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '$storeName has no active surplus stock right now. Check back soon!',
          ),
        ),
      );
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not re-order: $e')),
        );
      }
    }
  }

  void _syncNextExpiryTimer(List<QueryDocumentSnapshot> activeAreaBags) {
    int? earliestEndsAt;
    final nowMillis = DateTime.now().millisecondsSinceEpoch;

    for (final doc in activeAreaBags) {
      final data = doc.data() as Map<String, dynamic>;
      final int? endsAt = data['endsAtMillis'] as int?;
      if (endsAt != null && endsAt > nowMillis) {
        if (earliestEndsAt == null || endsAt < earliestEndsAt) {
          earliestEndsAt = endsAt;
        }
      }
    }

    if (earliestEndsAt == null) {
      _nextExpiryTimer?.cancel();
      _nextExpiryTimer = null;
      _scheduledExpiryMillis = null;
      return;
    }

    if (_scheduledExpiryMillis == earliestEndsAt &&
        (_nextExpiryTimer?.isActive ?? false)) {
      return;
    }

    _nextExpiryTimer?.cancel();
    _scheduledExpiryMillis = earliestEndsAt;
    final delayMs = max(100, earliestEndsAt - nowMillis + 50);
    _nextExpiryTimer = Timer(Duration(milliseconds: delayMs), () {
      _scheduledExpiryMillis = null;
      if (mounted) {
        setState(() {});
      }
    });
  }

  void _openEditHomePinSheet() {
    String selectedArea = widget.customerArea;
    double pinX = widget.customerPinX;
    double pinY = widget.customerPinY;
    final landmarkCtrl = TextEditingController(text: widget.customerLandmark);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) => Padding(
          padding: EdgeInsets.fromLTRB(
            20,
            20,
            20,
            MediaQuery.of(ctx).viewInsets.bottom + 20,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                MoodbidriLocationPicker(
                  role: 'customer',
                  selectedArea: selectedArea,
                  pinX: pinX,
                  pinY: pinY,
                  landmarkController: landmarkCtrl,
                  onAreaChanged: (val) =>
                      setSheetState(() => selectedArea = val),
                  onPinMoved: (x, y) => setSheetState(() {
                    pinX = x;
                    pinY = y;
                  }),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: FilledButton(
                    onPressed: () async {
                      await FirebaseFirestore.instance
                          .collection('users')
                          .doc(widget.customerId)
                          .update({
                        'area': selectedArea,
                        'landmark': landmarkCtrl.text.trim(),
                        'pinX': pinX,
                        'pinY': pinY,
                      });
                      if (ctx.mounted) Navigator.pop(ctx);
                    },
                    child: const Text('Update Moodbidri Home Pin'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openQuantitySelector(DocumentSnapshot bagDoc) {
    final bagData = bagDoc.data() as Map<String, dynamic>;
    if (_isFoodExpired(bagData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sorry, the time for this food has ended!'),
        ),
      );
      return;
    }

    final int maxQty = bagData['quantity'] ?? 1;
    final int unitPrice = bagData['rescuePrice'] ?? 0;
    final int origPrice = bagData['originalPrice'] ?? unitPrice;
    final String area = bagData['area'] ?? widget.customerArea;
    final String diet = bagData['dietType'] ?? 'Veg';
    final String storeId = (bagData['storeId'] ?? '').toString();
    final String storeName = (bagData['storeName'] ?? 'Bakery').toString();
    final String storeAbout = (bagData['storeAbout'] ?? '').toString();
    final double rating = (bagData['storeRating'] ?? 5.0).toDouble();
    final int ratingCount = (bagData['ratingCount'] ?? 0) as int;
    final int? endsAtMillis = bagData['endsAtMillis'] as int?;
    int selectedQty = 1;
    Timer? sheetExpiryTimer;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            if (endsAtMillis != null && sheetExpiryTimer == null) {
              final remainingMs =
                  endsAtMillis - DateTime.now().millisecondsSinceEpoch;
              if (remainingMs > 0) {
                sheetExpiryTimer = Timer(
                  Duration(milliseconds: remainingMs + 50),
                  () {
                    if (ctx.mounted) {
                      setSheetState(() {});
                    }
                  },
                );
              }
            }

            final bool isExpiredNow = _isFoodExpired(bagData);
            final int totalPrice = unitPrice * selectedQty;
            final int totalSaved = (origPrice - unitPrice) * selectedQty;

            return SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(
                24,
                20,
                24,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      DietSymbol(dietType: diet, showLabel: false),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          bagData['title'] ?? 'Surprise Bag',
                          style:
                              Theme.of(ctx).textTheme.titleLarge?.copyWith(
                                    fontWeight: FontWeight.bold,
                                  ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      ShopNameText(
                        name: storeName,
                        fontSize: 16,
                        onTap: storeId.isEmpty
                            ? null
                            : () => showShopDetailsSheet(
                                  context,
                                  storeId: storeId,
                                  fallbackName: storeName,
                                  fallbackArea: area,
                                  fallbackAbout: storeAbout,
                                ),
                      ),
                      ShopRatingBadge(
                        rating: rating,
                        ratingCount: ratingCount,
                      ),
                      LocationBadge(location: area),
                    ],
                  ),
                  const SizedBox(height: 8),
                  FoodEndsCountdownBadge(
                    endsAtMillis: endsAtMillis,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    isExpiredNow
                        ? 'Time has ended for this food item.'
                        : (maxQty <= 3
                            ? '🔥 Only $maxQty ${maxQty == 1 ? "item" : "items"} left! Buy fast'
                            : '$maxQty items available'),
                    style: TextStyle(
                      color: isExpiredNow || maxQty <= 3
                          ? Colors.red.shade700
                          : Colors.grey.shade700,
                      fontWeight: isExpiredNow || maxQty <= 3
                          ? FontWeight.w800
                          : FontWeight.normal,
                      fontSize: 13,
                    ),
                  ),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Select Quantity:',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Row(
                        children: [
                          IconButton.outlined(
                            onPressed: !isExpiredNow && selectedQty > 1
                                ? () => setSheetState(() => selectedQty--)
                                : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              '$selectedQty',
                              style: Theme.of(ctx)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.bold),
                            ),
                          ),
                          IconButton.outlined(
                            onPressed: !isExpiredNow && selectedQty < maxQty
                                ? () => setSheetState(() => selectedQty++)
                                : null,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        totalSaved > 0
                            ? 'Total Bill (Save ₹$totalSaved):'
                            : 'Total Bill:',
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      Text(
                        '₹$totalPrice',
                        style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1B5E20),
                            ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton(
                      onPressed: isExpiredNow
                          ? null
                          : () {
                              Navigator.pop(ctx);
                              _reserveBag(bagDoc, selectedQty);
                            },
                      child: Text(
                        isExpiredNow
                            ? 'Food Time Ended'
                            : 'Generate Bill • $selectedQty ${selectedQty == 1 ? "Item" : "Items"} (₹$totalPrice)',
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      sheetExpiryTimer?.cancel();
    });
  }

  Future<void> _reserveBag(DocumentSnapshot bagDoc, int selectedQty) async {
    final bagData = bagDoc.data() as Map<String, dynamic>;
    if (_isFoodExpired(bagData)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Sorry, the time for this food has ended!'),
        ),
      );
      return;
    }

    final pin = (1000 + Random().nextInt(9000)).toString();
    final int unitPrice = bagData['rescuePrice'] ?? 0;
    final int origUnitPrice = bagData['originalPrice'] ?? unitPrice;
    final DateTime now = DateTime.now();
    final String orderedTimeText = _formatDateTime(now);
    final String storeArea =
        (bagData['area'] ?? widget.customerArea).toString();
    final Offset defaultStorePt =
        kMoodbidriDefaultCoords[storeArea] ?? const Offset(0.50, 0.50);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final freshBag = await transaction.get(bagDoc.reference);
        final freshData = freshBag.data() as Map<String, dynamic>?;
        if (freshData == null) {
          throw Exception('Sorry, this listing is no longer available.');
        }

        if (_isFoodExpired(freshData)) {
          throw Exception('Sorry, the time for this food has ended!');
        }

        final int currentQty = freshData['quantity'] ?? 0;
        if (currentQty < selectedQty) {
          throw Exception(
            currentQty == 0
                ? 'Sorry, this item just sold out!'
                : 'Only $currentQty item(s) left!',
          );
        }

        transaction.update(bagDoc.reference, {
          'quantity': currentQty - selectedQty,
        });

        final orderRef =
            FirebaseFirestore.instance.collection('orders').doc();
        transaction.set(orderRef, {
          'bagId': bagDoc.id,
          'bagTitle': bagData['title'],
          'dietType': bagData['dietType'] ?? 'Veg',
          'storeId': bagData['storeId'],
          'storeName': bagData['storeName'],
          'storeAbout': bagData['storeAbout'] ?? '',
          'area': storeArea,
          'storeArea': storeArea,
          'storeLandmark': (bagData['storeLandmark'] ?? '').toString(),
          'storePinX':
              (bagData['storePinX'] as num?)?.toDouble() ?? defaultStorePt.dx,
          'storePinY':
              (bagData['storePinY'] as num?)?.toDouble() ?? defaultStorePt.dy,
          'customerArea': widget.customerArea,
          'customerLandmark': widget.customerLandmark,
          'customerPinX': widget.customerPinX,
          'customerPinY': widget.customerPinY,
          'riderProgress': 0.0,
          'customerId': widget.customerId,
          'customerName': widget.customerName,
          'quantity': selectedQty,
          'unitPrice': unitPrice,
          'originalTotalPrice': origUnitPrice * selectedQty,
          'rescuePrice': unitPrice * selectedQty,
          'orderedTimeText': orderedTimeText,
          'createdAtMillis': now.millisecondsSinceEpoch,
          'pickupPin': pin,
          'status': 'reserved',
          'createdAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;
      setState(() => _tabIndex = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Bill generated for $selectedQty item(s)! Pickup PIN: $pin',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString().replaceAll('Exception: ', ''))),
      );
    }
  }

  void _openRatingFeedbackDialog({
    required String orderId,
    required String storeId,
    required String storeName,
    required String bagTitle,
  }) {
    int selectedStars = 5;
    final feedbackCtrl = TextEditingController();
    bool isSubmitting = false;

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDlgState) => AlertDialog(
          title: Text('Rate $storeName'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'How was "$bagTitle"? Your rating & feedback will be visible to other customers.',
                  style: TextStyle(color: Colors.grey.shade700, fontSize: 13),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starNum = index + 1;
                    return IconButton(
                      onPressed: () =>
                          setDlgState(() => selectedStars = starNum),
                      icon: Icon(
                        starNum <= selectedStars
                            ? Icons.star
                            : Icons.star_border,
                        color: Colors.amber.shade700,
                        size: 32,
                      ),
                    );
                  }),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: feedbackCtrl,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Write your feedback',
                    hintText:
                        'e.g., Fresh food, generous quantity, friendly staff!',
                    border: OutlineInputBorder(),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: isSubmitting
                  ? null
                  : () async {
                      setDlgState(() => isSubmitting = true);
                      try {
                        await FirebaseFirestore.instance
                            .collection('orders')
                            .doc(orderId)
                            .update({
                          'customerRating': selectedStars,
                          'customerFeedback': feedbackCtrl.text.trim(),
                          'reviewedAt': FieldValue.serverTimestamp(),
                        });

                        final storeOrdersSnap = await FirebaseFirestore
                            .instance
                            .collection('orders')
                            .where('storeId', isEqualTo: storeId)
                            .get();

                        double sum = 0;
                        int count = 0;
                        for (final doc in storeOrdersSnap.docs) {
                          final r = doc.data()['customerRating'];
                          if (r != null) {
                            sum += (r as num).toDouble();
                            count++;
                          }
                        }
                        if (count > 0) {
                          final double newAvg =
                              double.parse((sum / count).toStringAsFixed(1));
                          try {
                            await FirebaseFirestore.instance
                                .collection('users')
                                .doc(storeId)
                                .update({
                              'rating': newAvg,
                              'ratingCount': count,
                            });
                          } catch (_) {}
                        }

                        if (ctx.mounted) Navigator.pop(ctx);
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(
                                'Submitted $selectedStars ★ rating & feedback!',
                              ),
                            ),
                          );
                        }
                      } catch (e) {
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Error: $e')),
                          );
                        }
                      }
                    },
              child: Text(isSubmitting ? 'Saving...' : 'Submit Review'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F4),
      appBar: AppBar(
        titleSpacing: 12,
        title: InkWell(
          onTap: _openEditHomePinSheet,
          borderRadius: BorderRadius.circular(8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.location_on, color: Color(0xFF1565C0), size: 20),
              const SizedBox(width: 4),
              Flexible(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          widget.customerArea,
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 15,
                            color: Color(0xFF0D47A1),
                          ),
                        ),
                        const Icon(
                          Icons.arrow_drop_down,
                          color: Color(0xFF0D47A1),
                        ),
                      ],
                    ),
                    if (widget.customerLandmark.isNotEmpty)
                      Text(
                        widget.customerLandmark,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade700,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Sign Out',
            icon: const Icon(Icons.logout),
            onPressed: () => FirebaseAuth.instance.signOut(),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.storefront_outlined),
            selectedIcon: Icon(Icons.storefront),
            label: 'Cafes & Food',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'My Pickups',
          ),
        ],
      ),
      body: _tabIndex == 0 ? _buildCafesAndFoodFeed() : _buildMyPickupsList(),
    );
  }

  Widget _buildTopSearchAndCategories() {
    return Container(
      width: double.infinity,
      color: Colors.white,
      padding: const EdgeInsets.only(bottom: 6),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (val) => setState(() => _searchQuery = val.trim()),
                  decoration: InputDecoration(
                    hintText:
                        'Search restaurant or food (e.g., Shawarma, Tikka, Dosa)...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchQuery.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _searchQuery = '');
                            },
                          )
                        : null,
                    isDense: true,
                    filled: true,
                    fillColor: const Color(0xFFF5F7F6),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                  children: [
                    FilterChip(
                      label: Text(
                        widget.favoriteStoreIds.isEmpty
                            ? 'Favorites'
                            : 'Favorites (${widget.favoriteStoreIds.length})',
                      ),
                      avatar: Icon(
                        _favoritesOnly
                            ? Icons.favorite
                            : Icons.favorite_border,
                        size: 16,
                        color: Colors.red.shade700,
                      ),
                      selected: _favoritesOnly,
                      onSelected: (val) => setState(() => _favoritesOnly = val),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Pure Veg'),
                      avatar:
                          const DietSymbol(dietType: 'Veg', showLabel: false),
                      selected: _vegOnly,
                      onSelected: (val) => setState(() => _vegOnly = val),
                    ),
                    const SizedBox(width: 8),
                    ChoiceChip(
                      label: const Text('All Items'),
                      selected: _selectedCategory == 'All',
                      onSelected: (_) =>
                          setState(() => _selectedCategory = 'All'),
                    ),
                    ...kFoodCategories.map((cat) {
                      return Padding(
                        padding: const EdgeInsets.only(left: 8),
                        child: ChoiceChip(
                          label: Text(cat),
                          selected: _selectedCategory == cat,
                          onSelected: (_) =>
                              setState(() => _selectedCategory = cat),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDealAlertBanner(List<QueryDocumentSnapshot> areaBags) {
    if (areaBags.isEmpty) return const SizedBox.shrink();

    QueryDocumentSnapshot alertDoc = areaBags.first;
    bool isFavoriteDeal = false;
    for (final doc in areaBags) {
      final d = doc.data() as Map<String, dynamic>;
      final sid = (d['storeId'] ?? '').toString();
      if (widget.favoriteStoreIds.contains(sid)) {
        alertDoc = doc;
        isFavoriteDeal = true;
        break;
      }
    }

    final alertData = alertDoc.data() as Map<String, dynamic>;
    final String storeName = (alertData['storeName'] ?? 'Cafe').toString();
    final String title = (alertData['title'] ?? 'Surplus Deal').toString();
    final int rescuePrice = (alertData['rescuePrice'] ?? 0) as int;
    final int origPrice = (alertData['originalPrice'] ?? rescuePrice) as int;
    final int savings = max(0, origPrice - rescuePrice);
    final int qty = (alertData['quantity'] ?? 1) as int;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isFavoriteDeal
              ? [const Color(0xFF880E4F), const Color(0xFFC2185B)]
              : [const Color(0xFF1B5E20), const Color(0xFF2E7D32)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.12),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              isFavoriteDeal
                  ? Icons.favorite_rounded
                  : Icons.notifications_active_rounded,
              color: const Color(0xFFFFD54F),
              size: 26,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isFavoriteDeal
                      ? 'FAVORITE CAFE DEAL ALERT • $storeName'
                      : 'FRESH DEAL IN ${widget.customerArea.toUpperCase()}',
                  style: const TextStyle(
                    color: Color(0xFFFFD54F),
                    fontSize: 10.5,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.6,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '$title • ₹$rescuePrice${savings > 0 ? " (Save ₹$savings)" : ""}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                    fontSize: 14,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$storeName • $qty ${qty == 1 ? "pack" : "packs"} available now',
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 11.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: isFavoriteDeal
                  ? const Color(0xFF880E4F)
                  : const Color(0xFF1B5E20),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
            onPressed: () => _openQuantitySelector(alertDoc),
            child: const Text(
              'Grab Deal',
              style: TextStyle(fontWeight: FontWeight.w900, fontSize: 12),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCafesAndFoodFeed() {
    return Column(
      children: [
        _buildTopSearchAndCategories(),
        Expanded(
          child: StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('bags')
                .where('quantity', isGreaterThan: 0)
                .snapshots(),
            builder: (context, bagsSnapshot) {
              if (bagsSnapshot.hasError) {
                return Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Error loading food listings: ${bagsSnapshot.error}',
                      textAlign: TextAlign.center,
                    ),
                  ),
                );
              }
              if (bagsSnapshot.connectionState == ConnectionState.waiting &&
                  !bagsSnapshot.hasData) {
                return const Center(child: CircularProgressIndicator());
              }

              final allBagDocs = bagsSnapshot.data?.docs ?? [];

              final areaBags = allBagDocs.where((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final bool inArea = (d['area'] ?? '') == widget.customerArea;
                final bool expired = _isFoodExpired(d);
                return inArea && !expired;
              }).toList();

              areaBags.sort((a, b) {
                final aData = a.data() as Map<String, dynamic>;
                final bData = b.data() as Map<String, dynamic>;
                return _extractCreatedMillis(bData)
                    .compareTo(_extractCreatedMillis(aData));
              });

              _syncNextExpiryTimer(areaBags);

              final matchingBags = areaBags.where((doc) {
                final d = doc.data() as Map<String, dynamic>;
                final storeId = (d['storeId'] ?? '').toString();
                final storeName = (d['storeName'] ?? '').toString();
                final title = (d['title'] ?? '').toString();
                final category =
                    (d['category'] ?? 'Bakery & Cakes').toString();
                final diet = (d['dietType'] ?? 'Veg').toString();

                final matchesSearch = _searchQuery.isEmpty ||
                    storeName
                        .toLowerCase()
                        .contains(_searchQuery.toLowerCase()) ||
                    title
                        .toLowerCase()
                        .contains(_searchQuery.toLowerCase()) ||
                    category
                        .toLowerCase()
                        .contains(_searchQuery.toLowerCase());
                final matchesCategory = _selectedCategory == 'All' ||
                    category == _selectedCategory;
                final matchesVeg = !_vegOnly || diet == 'Veg';
                final matchesFav = !_favoritesOnly ||
                    widget.favoriteStoreIds.contains(storeId);

                return matchesSearch &&
                    matchesCategory &&
                    matchesVeg &&
                    matchesFav;
              }).toList();

              return StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('role', isEqualTo: 'store')
                    .snapshots(),
                builder: (context, storesSnapshot) {
                  final Map<String, Map<String, dynamic>> cafesMap = {};

                  if (!storesSnapshot.hasError && storesSnapshot.hasData) {
                    for (final storeDoc in storesSnapshot.data!.docs) {
                      final sData = storeDoc.data() as Map<String, dynamic>;
                      if ((sData['area'] ?? '') == widget.customerArea) {
                        cafesMap[storeDoc.id] = {
                          'id': storeDoc.id,
                          'name': (sData['name'] ?? 'Cafe').toString(),
                          'area':
                              (sData['area'] ?? widget.customerArea).toString(),
                          'about': (sData['about'] ?? '').toString(),
                          'rating': (sData['rating'] ?? 5.0).toDouble(),
                          'ratingCount': (sData['ratingCount'] ?? 0) as int,
                        };
                      }
                    }
                  }

                  for (final bagDoc in areaBags) {
                    final bData = bagDoc.data() as Map<String, dynamic>;
                    final sid = (bData['storeId'] ?? '').toString();
                    if (sid.isNotEmpty && !cafesMap.containsKey(sid)) {
                      cafesMap[sid] = {
                        'id': sid,
                        'name': (bData['storeName'] ?? 'Cafe').toString(),
                        'area':
                            (bData['area'] ?? widget.customerArea).toString(),
                        'about': (bData['storeAbout'] ?? '').toString(),
                        'rating': (bData['storeRating'] ?? 5.0).toDouble(),
                        'ratingCount': (bData['ratingCount'] ?? 0) as int,
                      };
                    }
                  }

                  final visibleCafes = cafesMap.values.where((cafe) {
                    final sid = cafe['id'].toString();
                    if (_favoritesOnly &&
                        !widget.favoriteStoreIds.contains(sid)) {
                      return false;
                    }
                    if (_searchQuery.isEmpty) return true;
                    final sName = cafe['name'].toString();
                    final hasMatchingBag = matchingBags.any((b) =>
                        (b.data() as Map<String, dynamic>)['storeId'] == sid);
                    return sName
                            .toLowerCase()
                            .contains(_searchQuery.toLowerCase()) ||
                        hasMatchingBag;
                  }).toList();

                  if (visibleCafes.isEmpty && matchingBags.isEmpty) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          _favoritesOnly
                              ? 'No favorite cafes or active deals in ${widget.customerArea} yet.\nTap the heart icon ❤️ on any cafe to add it to your Favorites!'
                              : 'No surplus food or cafes available in ${widget.customerArea} right now.\nTap your Moodbidri location at the top to switch areas.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    );
                  }

                  return Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: ListView(
                        key: const PageStorageKey<String>('customer_feed_list'),
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
                        children: [
                          _buildDealAlertBanner(areaBags),
                          if (matchingBags.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: Text(
                                'Available Food in ${widget.customerArea}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            ...matchingBags.map((doc) {
                              final data = doc.data() as Map<String, dynamic>;
                              final diet = data['dietType'] ?? 'Veg';
                              final area = (data['area'] ?? widget.customerArea)
                                  .toString();
                              final category =
                                  (data['category'] ?? 'Bakery & Cakes')
                                      .toString();
                              final photosList = _extractPhotosList(data);
                              final photoLabels = _extractPhotoLabelsList(data);
                              final int qty = data['quantity'] ?? 0;
                              final String storeId =
                                  (data['storeId'] ?? '').toString();
                              final String storeName =
                                  (data['storeName'] ?? 'Local Bakery')
                                      .toString();
                              final String storeAbout =
                                  (data['storeAbout'] ?? '').toString();
                              final double rating =
                                  (data['storeRating'] ?? 5.0).toDouble();
                              final int ratingCount =
                                  (data['ratingCount'] ?? 0) as int;
                              final bool isFavCafe =
                                  widget.favoriteStoreIds.contains(storeId);

                              return Card(
                                key: ValueKey('bag_${doc.id}'),
                                margin: const EdgeInsets.only(bottom: 16),
                                elevation: 2,
                                color: Colors.white,
                                clipBehavior: Clip.antiAlias,
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Stack(
                                      children: [
                                        FoodPhotoBanner(
                                          photosBase64: photosList,
                                          photoLabels: photoLabels,
                                          title:
                                              (data['title'] ?? '').toString(),
                                          category: category,
                                          height: 235,
                                        ),
                                        Positioned(
                                          top: 10,
                                          left: 10,
                                          child: Container(
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 10,
                                              vertical: 4,
                                            ),
                                            decoration: BoxDecoration(
                                              color: Colors.black
                                                  .withValues(alpha: 0.72),
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Text(
                                              category,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 11,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ),
                                        if (qty >= 1 && qty <= 3)
                                          Positioned(
                                            top: 44,
                                            left: 10,
                                            child: Container(
                                              padding:
                                                  const EdgeInsets.symmetric(
                                                horizontal: 9,
                                                vertical: 4,
                                              ),
                                              decoration: BoxDecoration(
                                                color: Colors.red.shade700,
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                              ),
                                              child: Text(
                                                '🔥 Only $qty ${qty == 1 ? "item" : "left"}!',
                                                style: const TextStyle(
                                                  color: Colors.white,
                                                  fontSize: 11.5,
                                                  fontWeight: FontWeight.w900,
                                                ),
                                              ),
                                            ),
                                          ),
                                      ],
                                    ),
                                    Padding(
                                      padding: const EdgeInsets.all(16),
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Expanded(
                                                child: Row(
                                                  children: [
                                                    Flexible(
                                                      child: ShopNameText(
                                                        name: storeName,
                                                        fontSize: 18,
                                                        onTap: storeId.isEmpty
                                                            ? null
                                                            : () =>
                                                                showShopDetailsSheet(
                                                                  context,
                                                                  storeId:
                                                                      storeId,
                                                                  fallbackName:
                                                                      storeName,
                                                                  fallbackArea:
                                                                      area,
                                                                  fallbackAbout:
                                                                      storeAbout,
                                                                ),
                                                      ),
                                                    ),
                                                    const SizedBox(width: 6),
                                                    ShopRatingBadge(
                                                      rating: rating,
                                                      ratingCount: ratingCount,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              IconButton(
                                                tooltip: isFavCafe
                                                    ? 'Remove from Favorites'
                                                    : 'Add to Favorite Cafes',
                                                visualDensity:
                                                    VisualDensity.compact,
                                                icon: Icon(
                                                  isFavCafe
                                                      ? Icons.favorite
                                                      : Icons.favorite_border,
                                                  color: isFavCafe
                                                      ? Colors.red.shade700
                                                      : Colors.grey.shade600,
                                                ),
                                                onPressed: () =>
                                                    _toggleFavoriteCafe(
                                                  storeId,
                                                  storeName,
                                                ),
                                              ),
                                              DietSymbol(
                                                dietType: diet,
                                                showLabel: false,
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 4),
                                          LocationBadge(location: area),
                                          const SizedBox(height: 10),
                                          Text(
                                            data['title'] ?? 'Surprise Bag',
                                            style: Theme.of(context)
                                                .textTheme
                                                .titleMedium
                                                ?.copyWith(
                                                  fontWeight: FontWeight.bold,
                                                ),
                                          ),
                                          const SizedBox(height: 8),
                                          FoodEndsCountdownBadge(
                                            endsAtMillis:
                                                data['endsAtMillis'] as int?,
                                          ),
                                          const SizedBox(height: 14),
                                          Row(
                                            mainAxisAlignment:
                                                MainAxisAlignment.spaceBetween,
                                            children: [
                                              Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    '₹${data['originalPrice']}',
                                                    style: const TextStyle(
                                                      decoration: TextDecoration
                                                          .lineThrough,
                                                      color: Colors.grey,
                                                    ),
                                                  ),
                                                  Text(
                                                    '₹${data['rescuePrice']}',
                                                    style: Theme.of(context)
                                                        .textTheme
                                                        .titleLarge
                                                        ?.copyWith(
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: const Color(
                                                              0xFF1B5E20),
                                                        ),
                                                  ),
                                                ],
                                              ),
                                              FilledButton(
                                                onPressed: () =>
                                                    _openQuantitySelector(doc),
                                                child: Text(
                                                  qty <= 3
                                                      ? 'Buy Fast ($qty left)'
                                                      : 'Reserve ($qty left)',
                                                ),
                                              ),
                                            ],
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              );
                            }),
                          ],
                          if (visibleCafes.isNotEmpty) ...[
                            Padding(
                              padding: const EdgeInsets.only(top: 6, bottom: 8),
                              child: Text(
                                'Cafes & Bakeries in ${widget.customerArea}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                            ...visibleCafes.map((cafe) {
                              final sId = cafe['id'].toString();
                              final sName = cafe['name'].toString();
                              final sArea = cafe['area'].toString();
                              final sAbout = cafe['about'].toString();
                              final double sRating = cafe['rating'] as double;
                              final int sCount = cafe['ratingCount'] as int;
                              final bool isFavCafe =
                                  widget.favoriteStoreIds.contains(sId);
                              final int activeItemCount = areaBags
                                  .where((b) =>
                                      (b.data() as Map<String, dynamic>)[
                                          'storeId'] ==
                                      sId)
                                  .length;

                              return Card(
                                key: ValueKey('store_$sId'),
                                margin: const EdgeInsets.only(bottom: 10),
                                color: Colors.white,
                                child: ListTile(
                                  onTap: () => showShopDetailsSheet(
                                    context,
                                    storeId: sId,
                                    fallbackName: sName,
                                    fallbackArea: sArea,
                                    fallbackAbout: sAbout,
                                  ),
                                  leading: CircleAvatar(
                                    backgroundColor: const Color(0xFFE8F5E9),
                                    child: const Icon(
                                      Icons.storefront,
                                      color: Color(0xFF1B5E20),
                                    ),
                                  ),
                                  title: Row(
                                    children: [
                                      Flexible(
                                        child: ShopNameText(
                                          name: sName,
                                          fontSize: 16,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      ShopRatingBadge(
                                        rating: sRating,
                                        ratingCount: sCount,
                                      ),
                                    ],
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 4),
                                    child: Text(
                                      activeItemCount > 0
                                          ? '$activeItemCount surplus listing(s) active • Tap for Shop, Food & Menu photos'
                                          : 'Tap to view Shop, Food & Menu photos & reviews',
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: activeItemCount > 0
                                            ? Colors.green.shade800
                                            : Colors.grey.shade600,
                                        fontWeight: activeItemCount > 0
                                            ? FontWeight.w600
                                            : FontWeight.normal,
                                      ),
                                    ),
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(
                                        tooltip: isFavCafe
                                            ? 'Remove from Favorites'
                                            : 'Favorite Cafe',
                                        icon: Icon(
                                          isFavCafe
                                              ? Icons.favorite
                                              : Icons.favorite_border,
                                          color: isFavCafe
                                              ? Colors.red.shade700
                                              : Colors.grey.shade600,
                                        ),
                                        onPressed: () =>
                                            _toggleFavoriteCafe(sId, sName),
                                      ),
                                      const Icon(Icons.chevron_right),
                                    ],
                                  ),
                                ),
                              );
                            }),
                          ],
                        ],
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildMyPickupsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('customerId', isEqualTo: widget.customerId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading pickups: ${snapshot.error}'),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = [...(snapshot.data?.docs ?? [])];
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          return _extractCreatedMillis(bData)
              .compareTo(_extractCreatedMillis(aData));
        });

        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'No bills generated yet.\nReserve food to get your bill!',
              textAlign: TextAlign.center,
            ),
          );
        }

        int rescuedPacksTotal = 0;
        int estimatedSavedTotal = 0;
        for (final d in docs) {
          final map = d.data() as Map<String, dynamic>;
          final int qty = (map['quantity'] ?? 1) as int;
          final int paid = (map['rescuePrice'] ?? 0) as int;
          final int orig = (map['originalTotalPrice'] as int?) ?? (paid * 2);
          if (map['status'] == 'picked_up') {
            rescuedPacksTotal += qty;
          }
          estimatedSavedTotal += max(0, orig - paid);
        }

        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  margin: const EdgeInsets.only(bottom: 16),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B5E20),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildCustomerStat('Total Bills', '${docs.length}'),
                      Container(width: 1, height: 28, color: Colors.white24),
                      _buildCustomerStat(
                        'Packs Rescued',
                        '$rescuedPacksTotal',
                      ),
                      Container(width: 1, height: 28, color: Colors.white24),
                      _buildCustomerStat(
                        'Total Saved',
                        '₹$estimatedSavedTotal',
                      ),
                    ],
                  ),
                ),
                ...List.generate(docs.length, (index) {
                  final doc = docs[index];
                  final data = doc.data() as Map<String, dynamic>;
                  final String orderStatus =
                      (data['status'] ?? 'reserved').toString();
                  final isPickedUp = orderStatus == 'picked_up';
                  final int qty = data['quantity'] ?? 1;
                  final int totalBill = data['rescuePrice'] ?? 0;
                  final int unitPrice = data['unitPrice'] ??
                      (qty > 0 ? (totalBill ~/ qty) : totalBill);
                  final String area = (data['area'] ?? 'Moodbidri').toString();
                  final String storeArea =
                      (data['storeArea'] ?? area).toString();
                  final String storeLandmark =
                      (data['storeLandmark'] ?? '').toString();
                  final Offset defaultStorePt =
                      kMoodbidriDefaultCoords[storeArea] ??
                          const Offset(0.50, 0.50);
                  final double storePinX =
                      (data['storePinX'] as num?)?.toDouble() ??
                          defaultStorePt.dx;
                  final double storePinY =
                      (data['storePinY'] as num?)?.toDouble() ??
                          defaultStorePt.dy;

                  final String customerArea =
                      (data['customerArea'] ?? widget.customerArea).toString();
                  final String customerLandmark =
                      (data['customerLandmark'] ?? widget.customerLandmark)
                          .toString();
                  final double customerPinX =
                      (data['customerPinX'] as num?)?.toDouble() ??
                          widget.customerPinX;
                  final double customerPinY =
                      (data['customerPinY'] as num?)?.toDouble() ??
                          widget.customerPinY;

                  final String riderName =
                      (data['deliveryPartnerName'] ?? '').toString();
                  final double riderProgress =
                      (data['riderProgress'] as num?)?.toDouble() ?? 0.0;
                  final String diet = (data['dietType'] ?? 'Veg').toString();
                  final String bagId = (data['bagId'] ?? '').toString();
                  final String bagTitle =
                      (data['bagTitle'] ?? 'Surprise Bag').toString();
                  final String storeId = (data['storeId'] ?? '').toString();
                  final String storeName =
                      (data['storeName'] ?? 'Bakery').toString();
                  final String storeAbout =
                      (data['storeAbout'] ?? '').toString();
                  final int? givenRating = data['customerRating'] as int?;
                  final String givenFeedback =
                      (data['customerFeedback'] ?? '').toString();
                  final String receiptNo =
                      doc.id.substring(0, min(6, doc.id.length)).toUpperCase();

                  String orderedTimeDisplay =
                      (data['orderedTimeText'] ?? '').toString();
                  if (orderedTimeDisplay.isEmpty) {
                    final ts = data['createdAt'] as Timestamp?;
                    orderedTimeDisplay = ts != null
                        ? _formatDateTime(ts.toDate())
                        : _formatDateTime(DateTime.now());
                  }

                  String badgeText = 'PAY AT COUNTER';
                  Color badgeBg = Colors.orange.shade100;
                  Color badgeFg = Colors.deepOrange.shade900;
                  if (isPickedUp) {
                    badgeText = 'PAID & COLLECTED';
                    badgeBg = Colors.green.shade100;
                    badgeFg = Colors.green.shade900;
                  } else if (orderStatus == 'out_for_delivery') {
                    badgeText = 'OUT FOR DELIVERY';
                    badgeBg = Colors.blue.shade100;
                    badgeFg = Colors.blue.shade900;
                  } else if (orderStatus == 'preparing') {
                    badgeText = 'FOOD PREPARED';
                    badgeBg = Colors.amber.shade100;
                    badgeFg = Colors.brown.shade900;
                  }

                  return Container(
                    margin: const EdgeInsets.only(bottom: 18),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: index == 0 && !isPickedUp
                            ? const Color(0xFF2E7D32)
                            : Colors.grey.shade300,
                        width: index == 0 && !isPickedUp ? 1.8 : 1.2,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.06),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(18),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'SURPLUS RESCUE BILL #$receiptNo',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.2,
                                      color: Colors.grey.shade600,
                                    ),
                                  ),
                                  if (index == 0) ...[
                                    const SizedBox(width: 6),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFE8F5E9),
                                        borderRadius: BorderRadius.circular(4),
                                      ),
                                      child: const Text(
                                        'LATEST',
                                        style: TextStyle(
                                          fontSize: 9.5,
                                          fontWeight: FontWeight.w900,
                                          color: Color(0xFF1B5E20),
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 3,
                                ),
                                decoration: BoxDecoration(
                                  color: badgeBg,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  badgeText,
                                  style: TextStyle(
                                    fontSize: 10,
                                    fontWeight: FontWeight.w800,
                                    color: badgeFg,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: ShopNameText(
                                  name: storeName,
                                  fontSize: 19,
                                  onTap: storeId.isEmpty
                                      ? null
                                      : () => showShopDetailsSheet(
                                            context,
                                            storeId: storeId,
                                            fallbackName: storeName,
                                            fallbackArea: area,
                                            fallbackAbout: storeAbout,
                                          ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              LocationBadge(location: area),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const DashedDivider(),
                          const SizedBox(height: 14),
                          Row(
                            children: [
                              DietSymbol(dietType: diet, showLabel: false),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  bagTitle,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 15,
                                  ),
                                ),
                              ),
                              Text(
                                '₹$totalBill',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Rate × Quantity',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                '₹$unitPrice × $qty ${qty == 1 ? "item" : "items"}',
                                style: TextStyle(
                                  color: Colors.grey.shade800,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Food Ordered Time',
                                style: TextStyle(
                                  color: Colors.grey.shade700,
                                  fontSize: 13,
                                ),
                              ),
                              Text(
                                orderedTimeDisplay,
                                style: TextStyle(
                                  color: Colors.grey.shade800,
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          const DashedDivider(),
                          const SizedBox(height: 14),
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFF8E1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFFFB300),
                                width: 1.5,
                              ),
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text(
                                  'TOTAL BILL',
                                  style: TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.8,
                                    color: Color(0xFF4E342E),
                                  ),
                                ),
                                Text(
                                  '₹$totalBill',
                                  style: const TextStyle(
                                    fontSize: 22,
                                    fontWeight: FontWeight.w900,
                                    color: Color(0xFF1B5E20),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          OrderStatusTrackerCard(
                            status: orderStatus,
                            storeName: storeName,
                            storeArea: storeArea,
                            storeLandmark: storeLandmark,
                            storePinX: storePinX,
                            storePinY: storePinY,
                            customerArea: customerArea,
                            customerLandmark: customerLandmark,
                            customerPinX: customerPinX,
                            customerPinY: customerPinY,
                            deliveryPartnerName: riderName,
                            riderProgress: riderProgress,
                          ),
                          const SizedBox(height: 14),
                          if (isPickedUp) ...[
                            CustomerPickupSuccessBanner(storeName: storeName),
                            const SizedBox(height: 10),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.tonalIcon(
                                icon: const Icon(Icons.replay_rounded),
                                label: Text('Order Again from $storeName'),
                                onPressed: () => _orderAgain(
                                  bagId: bagId,
                                  storeId: storeId,
                                  storeName: storeName,
                                  bagTitle: bagTitle,
                                ),
                              ),
                            ),
                          ] else ...[
                            Container(
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE8F5E9),
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(
                                  color: const Color(0xFF81C784),
                                ),
                              ),
                              child: Row(
                                mainAxisAlignment:
                                    MainAxisAlignment.spaceBetween,
                                children: [
                                  Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'PICKUP / DELIVERY PIN',
                                        style: TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: 1.0,
                                          color: Colors.grey.shade700,
                                        ),
                                      ),
                                      Text(
                                        orderStatus == 'out_for_delivery'
                                            ? 'Share with delivery partner'
                                            : 'Show at counter or to rider',
                                        style: TextStyle(
                                          fontSize: 11,
                                          color: Colors.grey.shade600,
                                        ),
                                      ),
                                    ],
                                  ),
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 4,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.white,
                                      borderRadius: BorderRadius.circular(6),
                                      border: Border.all(
                                        color: const Color(0xFF1B5E20),
                                      ),
                                    ),
                                    child: Text(
                                      data['pickupPin'] ?? '----',
                                      style: const TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w900,
                                        letterSpacing: 4,
                                        color: Color(0xFF1B5E20),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 12),
                            CancelOrderButton(
                              orderId: doc.id,
                              bagTitle: bagTitle,
                              quantity: qty,
                              storeName: storeName,
                              orderStatus: orderStatus,
                            ),
                          ],
                          if (isPickedUp) ...[
                            const SizedBox(height: 10),
                            if (givenRating == null)
                              SizedBox(
                                width: double.infinity,
                                child: OutlinedButton.icon(
                                  icon: const Icon(Icons.rate_review_outlined),
                                  label: const Text('Rate & Give Feedback'),
                                  onPressed: () => _openRatingFeedbackDialog(
                                    orderId: doc.id,
                                    storeId: storeId,
                                    storeName: storeName,
                                    bagTitle: bagTitle,
                                  ),
                                ),
                              )
                            else
                              Container(
                                width: double.infinity,
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: Colors.amber.shade50,
                                  borderRadius: BorderRadius.circular(8),
                                  border:
                                      Border.all(color: Colors.amber.shade200),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      mainAxisAlignment:
                                          MainAxisAlignment.spaceBetween,
                                      children: [
                                        const Text(
                                          'Your Rating & Feedback:',
                                          style: TextStyle(
                                            fontWeight: FontWeight.bold,
                                            fontSize: 12,
                                          ),
                                        ),
                                        Row(
                                          children: List.generate(5, (i) {
                                            return Icon(
                                              i < givenRating
                                                  ? Icons.star
                                                  : Icons.star_border,
                                              size: 16,
                                              color: Colors.amber.shade700,
                                            );
                                          }),
                                        ),
                                      ],
                                    ),
                                    if (givenFeedback.isNotEmpty) ...[
                                      const SizedBox(height: 4),
                                      Text(
                                        '"$givenFeedback"',
                                        style: TextStyle(
                                          fontSize: 13,
                                          fontStyle: FontStyle.italic,
                                          color: Colors.grey.shade800,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCustomerStat(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}
