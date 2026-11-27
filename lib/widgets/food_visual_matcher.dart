import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';

enum FoodDishType {
  samosa,
  puff,
  burgerSandwich,
  pizza,
  biryaniMeals,
  dosaIdli,
  cakePastry,
  donutCroissant,
  breadBun,
  indianSweets,
  iceCream,
  teaCoffee,
  juiceShake,
  generic,
}

class FoodVisualMatch {
  final FoodDishType type;
  final String label;
  final Color bgColor;
  final Color accentColor;

  const FoodVisualMatch({
    required this.type,
    required this.label,
    required this.bgColor,
    required this.accentColor,
  });
}

FoodVisualMatch matchFoodVisual(String title, String category) {
  final text = '${title.toLowerCase()}${category.toLowerCase()}';

  if (text.contains('samosa') ||
      text.contains('kachori') ||
      text.contains('vada') ||
      text.contains('pakoda') ||
      text.contains('bhaji')) {
    return const FoodVisualMatch(
      type: FoodDishType.samosa,
      label: 'Crispy Samosa & Chutney',
      bgColor: Color(0xFFFFF8E1),
      accentColor: Color(0xFFE65100),
    );
  }
  if (text.contains('puff') ||
      text.contains('roll') ||
      text.contains('shawarma') ||
      text.contains('swarma') ||
      text.contains('cutlet') ||
      text.contains('patty')) {
    return const FoodVisualMatch(
      type: FoodDishType.puff,
      label: 'Fresh Roll / Shawarma / Puff',
      bgColor: Color(0xFFFFF3E0),
      accentColor: Color(0xFFD84315),
    );
  }
  if (text.contains('burger') || text.contains('sandwich')) {
    return const FoodVisualMatch(
      type: FoodDishType.burgerSandwich,
      label: 'Fresh Sandwich / Burger',
      bgColor: Color(0xFFFFF8E1),
      accentColor: Color(0xFFEF6C00),
    );
  }
  if (text.contains('pizza')) {
    return const FoodVisualMatch(
      type: FoodDishType.pizza,
      label: 'Hot Pizza Slice',
      bgColor: Color(0xFFFFEBEE),
      accentColor: Color(0xFFC62828),
    );
  }
  if (text.contains('dosa') ||
      text.contains('dose') ||
      text.contains('idli') ||
      text.contains('uttapam') ||
      text.contains('parotta')) {
    return const FoodVisualMatch(
      type: FoodDishType.dosaIdli,
      label: 'South Indian Tiffin',
      bgColor: Color(0xFFE8F5E9),
      accentColor: Color(0xFF2E7D32),
    );
  }
  if (text.contains('biryani') ||
      text.contains('tikka') ||
      text.contains('pulao') ||
      text.contains('thali') ||
      text.contains('meal') ||
      text.contains('rice') ||
      text.contains('curry') ||
      text.contains('noodle')) {
    return const FoodVisualMatch(
      type: FoodDishType.biryaniMeals,
      label: 'Fresh Hot Meal',
      bgColor: Color(0xFFFFF3E0),
      accentColor: Color(0xFFE65100),
    );
  }
  if (text.contains('cake') ||
      text.contains('pastry') ||
      text.contains('brownie') ||
      text.contains('cupcake') ||
      text.contains('muffin')) {
    return const FoodVisualMatch(
      type: FoodDishType.cakePastry,
      label: 'Bakery Cake & Pastry',
      bgColor: Color(0xFFFCE4EC),
      accentColor: Color(0xFFAD1457),
    );
  }
  if (text.contains('donut') ||
      text.contains('doughnut') ||
      text.contains('croissant')) {
    return const FoodVisualMatch(
      type: FoodDishType.donutCroissant,
      label: 'Sweet Donut & Croissant',
      bgColor: Color(0xFFF3E5F5),
      accentColor: Color(0xFF7B1FA2),
    );
  }
  if (text.contains('bun') ||
      text.contains('bread') ||
      text.contains('loaf') ||
      text.contains('toast') ||
      text.contains('rusk') ||
      text.contains('cookie') ||
      text.contains('biscuit')) {
    return const FoodVisualMatch(
      type: FoodDishType.breadBun,
      label: 'Freshly Baked Bread & Buns',
      bgColor: Color(0xFFEFEBE9),
      accentColor: Color(0xFF5D4037),
    );
  }
  if (text.contains('jamun') ||
      text.contains('jalebi') ||
      text.contains('laddu') ||
      text.contains('mysore pak') ||
      text.contains('halwa') ||
      text.contains('sweet')) {
    return const FoodVisualMatch(
      type: FoodDishType.indianSweets,
      label: 'Traditional Indian Sweets',
      bgColor: Color(0xFFFFF8E1),
      accentColor: Color(0xFFF57F17),
    );
  }
  if (text.contains('ice cream') ||
      text.contains('sundae') ||
      text.contains('kulfi') ||
      category == 'Desserts') {
    return const FoodVisualMatch(
      type: FoodDishType.iceCream,
      label: 'Chilled Dessert',
      bgColor: Color(0xFFFCE4EC),
      accentColor: Color(0xFFC2185B),
    );
  }
  if (text.contains('coffee') ||
      text.contains('tea') ||
      text.contains('chai') ||
      text.contains('latte') ||
      text.contains('cappuccino')) {
    return const FoodVisualMatch(
      type: FoodDishType.teaCoffee,
      label: 'Fresh Brewed Chai & Coffee',
      bgColor: Color(0xFFEFEBE9),
      accentColor: Color(0xFF4E342E),
    );
  }
  if (text.contains('juice') ||
      text.contains('shake') ||
      text.contains('lassi') ||
      text.contains('smoothie') ||
      category == 'Beverages') {
    return const FoodVisualMatch(
      type: FoodDishType.juiceShake,
      label: 'Refreshing Beverage',
      bgColor: Color(0xFFE0F7FA),
      accentColor: Color(0xFF00838F),
    );
  }
  if (category == 'Snacks') {
    return const FoodVisualMatch(
      type: FoodDishType.samosa,
      label: 'Evening Cafe Snacks',
      bgColor: Color(0xFFFFF8E1),
      accentColor: Color(0xFFE65100),
    );
  }
  if (category == 'Bakery & Cakes') {
    return const FoodVisualMatch(
      type: FoodDishType.cakePastry,
      label: 'Bakery Assortment',
      bgColor: Color(0xFFFCE4EC),
      accentColor: Color(0xFFAD1457),
    );
  }

  return FoodVisualMatch(
    type: FoodDishType.generic,
    label: category,
    bgColor: const Color(0xFFE8F5E9),
    accentColor: const Color(0xFF2E7D32),
  );
}

/// Displays uploaded Base64 food photo(s) fitted properly without cropping
/// (`BoxFit.contain`), automatically slides left when multiple dish photos
/// are uploaded, and displays each slide's dish label tag.
class SmartFoodVisualBanner extends StatefulWidget {
  final String? photoBase64;
  final List<String> photosBase64;
  final List<String> photoLabels;
  final String title;
  final String category;
  final double height;
  final BorderRadius borderRadius;
  final bool autoSlide;

  const SmartFoodVisualBanner({
    super.key,
    this.photoBase64,
    this.photosBase64 = const [],
    this.photoLabels = const [],
    this.title = '',
    required this.category,
    this.height = 220,
    this.borderRadius = const BorderRadius.vertical(top: Radius.circular(12)),
    this.autoSlide = true,
  });

  @override
  State<SmartFoodVisualBanner> createState() => _SmartFoodVisualBannerState();
}

class _SmartFoodVisualBannerState extends State<SmartFoodVisualBanner> {
  List<Uint8List> _decodedImages = [];
  List<String> _validLabels = [];
  late final PageController _pageController;
  Timer? _autoSlideTimer;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
    _decodePhotos();
    _startAutoSlideIfNeeded();
  }

  @override
  void didUpdateWidget(covariant SmartFoodVisualBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    final bool photosChanged = oldWidget.photoBase64 != widget.photoBase64 ||
        !_listEquals(oldWidget.photosBase64, widget.photosBase64);
    final bool labelsChanged =
        !_listEquals(oldWidget.photoLabels, widget.photoLabels);

    if (photosChanged || labelsChanged) {
      _decodePhotos();
      if (_currentPage >= _decodedImages.length) {
        _currentPage = 0;
        if (_pageController.hasClients) {
          _pageController.jumpToPage(0);
        }
      }
      if (photosChanged) {
        _startAutoSlideIfNeeded();
      }
    }
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _decodePhotos() {
    final List<String> rawList = [];
    final List<String> rawLabels = [];

    if (widget.photosBase64.isNotEmpty) {
      for (int i = 0; i < widget.photosBase64.length; i++) {
        final s = widget.photosBase64[i].trim();
        if (s.isNotEmpty) {
          rawList.add(s);
          rawLabels.add(
            i < widget.photoLabels.length ? widget.photoLabels[i].trim() : '',
          );
        }
      }
    } else if (widget.photoBase64 != null &&
        widget.photoBase64!.trim().isNotEmpty) {
      rawList.add(widget.photoBase64!.trim());
      rawLabels.add(
        widget.photoLabels.isNotEmpty ? widget.photoLabels.first.trim() : '',
      );
    }

    final List<Uint8List> bytesList = [];
    final List<String> filteredLabels = [];
    for (int i = 0; i < rawList.length; i++) {
      try {
        bytesList.add(base64Decode(rawList[i]));
        filteredLabels.add(rawLabels[i]);
      } catch (_) {}
    }
    _decodedImages = bytesList;
    _validLabels = filteredLabels;
  }

  void _startAutoSlideIfNeeded() {
    _autoSlideTimer?.cancel();
    if (!widget.autoSlide || _decodedImages.length <= 1) return;

    _autoSlideTimer = Timer.periodic(const Duration(seconds: 3), (_) {
      if (!mounted || !_pageController.hasClients || _decodedImages.length <= 1) {
        return;
      }
      final nextPage = (_currentPage + 1) % _decodedImages.length;
      _pageController.animateToPage(
        nextPage,
        duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic,
      );
    });
  }

  @override
  void dispose() {
    _autoSlideTimer?.cancel();
    _pageController.dispose();
    super.dispose();
  }

  Widget _buildFittedImageSlide(Uint8List bytes) {
    return Container(
      width: double.infinity,
      height: widget.height,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [
            Color(0xFFF7F4EF),
            Color(0xFFEDE8DF),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
      ),
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: Image.memory(
            bytes,
            fit: BoxFit.contain,
            gaplessPlayback: true,
            errorBuilder: (_, __, ___) => _buildDishIllustration(),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_decodedImages.isNotEmpty) {
      final String currentSlideLabel = (_currentPage < _validLabels.length)
          ? _validLabels[_currentPage]
          : '';

      return ClipRRect(
        borderRadius: widget.borderRadius,
        child: SizedBox(
          height: widget.height,
          width: double.infinity,
          child: Stack(
            children: [
              PageView.builder(
                controller: _pageController,
                itemCount: _decodedImages.length,
                onPageChanged: (idx) {
                  if (mounted) {
                    setState(() => _currentPage = idx);
                  }
                },
                itemBuilder: (context, index) {
                  return _buildFittedImageSlide(_decodedImages[index]);
                },
              ),

              // Active slide's dish name badge (e.g., Shawarma / Tikka / Masala Dosa)
              if (currentSlideLabel.isNotEmpty)
                Positioned(
                  bottom: 10,
                  left: 10,
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    child: Container(
                      key: ValueKey('dish_tag_${_currentPage}_$currentSlideLabel'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1B5E20).withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.22),
                            blurRadius: 5,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.restaurant_menu,
                            color: Color(0xFFFFD54F),
                            size: 13,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            currentSlideLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),

              if (_decodedImages.length > 1) ...[
                // Top-right slide counter badge (e.g., 1 / 3)
                Positioned(
                  top: 10,
                  right: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.swipe_left,
                          color: Colors.white,
                          size: 13,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          '${_currentPage + 1} /${_decodedImages.length}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

                // Bottom-right dot indicators (cleanly separated from bottom-left dish tag)
                Positioned(
                  bottom: 10,
                  right: currentSlideLabel.isNotEmpty ? 10 : 0,
                  left: currentSlideLabel.isNotEmpty ? null : 0,
                  child: Center(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.50),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: List.generate(_decodedImages.length, (idx) {
                          final bool isActive = idx == _currentPage;
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: isActive ? 16 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: isActive ? Colors.white : Colors.white60,
                              borderRadius: BorderRadius.circular(6),
                            ),
                          );
                        }),
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      );
    }

    return _buildDishIllustration();
  }

  Widget _buildDishIllustration() {
    final match = matchFoodVisual(widget.title, widget.category);
    final double illustrationHeight = widget.height * 0.78;

    return Container(
      height: illustrationHeight,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            match.bgColor,
            Colors.white,
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ),
        borderRadius: widget.borderRadius,
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          SizedBox(
            width: 150,
            height: 92,
            child: CustomPaint(
              painter: _FoodDishIllustrationPainter(
                dishType: match.type,
                accentColor: match.accentColor,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
            decoration: BoxDecoration(
              color: match.accentColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              widget.title.trim().isNotEmpty ? widget.title : match.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 12,
                color: match.accentColor,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FoodDishIllustrationPainter extends CustomPainter {
  final FoodDishType dishType;
  final Color accentColor;

  _FoodDishIllustrationPainter({
    required this.dishType,
    required this.accentColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 13),
        width: size.width * 0.84,
        height: 22,
      ),
      Paint()..color = Colors.black.withValues(alpha: 0.08),
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 16),
        width: size.width * 0.80,
        height: 20,
      ),
      Paint()..color = Colors.white,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(cx, size.height - 16),
        width: size.width * 0.80,
        height: 20,
      ),
      Paint()
        ..color = Colors.grey.shade300
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    switch (dishType) {
      case FoodDishType.samosa:
        _drawSamosas(canvas, cx, cy);
        break;
      case FoodDishType.puff:
        _drawPuff(canvas, cx, cy);
        break;
      case FoodDishType.cakePastry:
        _drawCake(canvas, cx, cy);
        break;
      case FoodDishType.biryaniMeals:
        _drawBiryaniBowl(canvas, cx, cy);
        break;
      case FoodDishType.dosaIdli:
        _drawDosa(canvas, cx, cy);
        break;
      case FoodDishType.teaCoffee:
        _drawCoffeeCup(canvas, cx, cy);
        break;
      case FoodDishType.burgerSandwich:
        _drawBurger(canvas, cx, cy);
        break;
      case FoodDishType.pizza:
        _drawPizza(canvas, cx, cy);
        break;
      case FoodDishType.donutCroissant:
        _drawDonut(canvas, cx, cy);
        break;
      case FoodDishType.breadBun:
        _drawBun(canvas, cx, cy);
        break;
      case FoodDishType.indianSweets:
        _drawSweets(canvas, cx, cy);
        break;
      case FoodDishType.iceCream:
        _drawIceCream(canvas, cx, cy);
        break;
      case FoodDishType.juiceShake:
        _drawJuice(canvas, cx, cy);
        break;
      case FoodDishType.generic:
        _drawBiryaniBowl(canvas, cx, cy);
        break;
    }
  }

  void _drawSamosas(Canvas canvas, double cx, double cy) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + 34, cy + 20), width: 28, height: 14),
      Paint()..color = const Color(0xFF2E7D32),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx + 34, cy + 19), width: 22, height: 9),
      Paint()..color = const Color(0xFF66BB6A),
    );

    final backSamosa = Path()
      ..moveTo(cx - 2, cy - 26)
      ..lineTo(cx - 38, cy + 20)
      ..quadraticBezierTo(cx - 8, cy + 28, cx + 22, cy + 18)
      ..close();
    canvas.drawPath(backSamosa, Paint()..color = const Color(0xFFD98218));
    canvas.drawPath(
      backSamosa,
      Paint()
        ..color = const Color(0xFF9E5808)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );

    final frontSamosa = Path()
      ..moveTo(cx - 24, cy - 18)
      ..lineTo(cx - 52, cy + 24)
      ..quadraticBezierTo(cx - 22, cy + 31, cx + 6, cy + 22)
      ..close();
    canvas.drawPath(frontSamosa, Paint()..color = const Color(0xFFF4A62A));
    canvas.drawPath(
      frontSamosa,
      Paint()
        ..color = const Color(0xFFB3630A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    final bubblePaint = Paint()..color = const Color(0xFFCC7712);
    canvas.drawCircle(Offset(cx - 26, cy + 4), 2.2, bubblePaint);
    canvas.drawCircle(Offset(cx - 17, cy + 12), 2.5, bubblePaint);
    canvas.drawCircle(Offset(cx - 34, cy + 15), 2.0, bubblePaint);
    canvas.drawCircle(Offset(cx - 6, cy + 8), 2.1, bubblePaint);
  }

  void _drawPuff(Canvas canvas, double cx, double cy) {
    final rect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, cy + 8), width: 76, height: 38),
      const Radius.circular(14),
    );
    canvas.drawRRect(rect, Paint()..color = const Color(0xFFE0912B));
    canvas.drawRRect(
      rect,
      Paint()
        ..color = const Color(0xFF9C590C)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6,
    );
    final layerPaint = Paint()
      ..color = const Color(0xFFFFD584)
      ..strokeWidth = 2;
    canvas.drawLine(Offset(cx - 32, cy + 3), Offset(cx + 32, cy + 3), layerPaint);
    canvas.drawLine(
        Offset(cx - 34, cy + 10), Offset(cx + 34, cy + 10), layerPaint);
  }

  void _drawCake(Canvas canvas, double cx, double cy) {
    final slice = Path()
      ..moveTo(cx - 34, cy - 6)
      ..lineTo(cx + 32, cy - 18)
      ..lineTo(cx + 32, cy + 24)
      ..lineTo(cx - 34, cy + 24)
      ..close();
    canvas.drawPath(slice, Paint()..color = const Color(0xFF5D4037));

    canvas.drawRect(
      Rect.fromLTWH(cx - 34, cy + 4, 66, 6),
      Paint()..color = const Color(0xFFF8BBD0),
    );
    final top = Path()
      ..moveTo(cx - 34, cy - 6)
      ..lineTo(cx + 32, cy - 18)
      ..lineTo(cx + 12, cy - 26)
      ..close();
    canvas.drawPath(top, Paint()..color = const Color(0xFFFCE4EC));

    canvas.drawCircle(
      Offset(cx + 4, cy - 18),
      6,
      Paint()..color = const Color(0xFFD32F2F),
    );
  }

  void _drawBiryaniBowl(Canvas canvas, double cx, double cy) {
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + 4), width: 68, height: 42),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFFFB74D),
    );
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + 4), width: 76, height: 44),
      0,
      math.pi,
      true,
      Paint()..color = const Color(0xFFD84315),
    );
    canvas.drawCircle(
      Offset(cx, cy - 12),
      5,
      Paint()..color = const Color(0xFF2E7D32),
    );
  }

  void _drawDosa(Canvas canvas, double cx, double cy) {
    final dosa = Path()
      ..moveTo(cx - 42, cy + 18)
      ..lineTo(cx + 38, cy - 12)
      ..lineTo(cx + 42, cy + 20)
      ..close();
    canvas.drawPath(dosa, Paint()..color = const Color(0xFFD99B26));
    canvas.drawCircle(
      Offset(cx - 26, cy + 20),
      8,
      Paint()..color = Colors.white,
    );
    canvas.drawCircle(
      Offset(cx - 8, cy + 22),
      7,
      Paint()..color = const Color(0xFFE65100),
    );
  }

  void _drawCoffeeCup(Canvas canvas, double cx, double cy) {
    final cup = RRect.fromRectAndCorners(
      Rect.fromCenter(center: Offset(cx, cy + 6), width: 46, height: 38),
      bottomLeft: const Radius.circular(18),
      bottomRight: const Radius.circular(18),
    );
    canvas.drawRRect(cup, Paint()..color = const Color(0xFF6D4C41));
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy - 12), width: 46, height: 10),
      Paint()..color = const Color(0xFFD7CCC8),
    );
  }

  void _drawBurger(Canvas canvas, double cx, double cy) {
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + 2), width: 64, height: 34),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFE0912B),
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - 32, cy + 2, 64, 5),
      Paint()..color = const Color(0xFF43A047),
    );
    canvas.drawRect(
      Rect.fromLTWH(cx - 30, cy + 7, 60, 7),
      Paint()..color = const Color(0xFF5D4037),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(cx - 32, cy + 14, 64, 9),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFE0912B),
    );
  }

  void _drawPizza(Canvas canvas, double cx, double cy) {
    final slice = Path()
      ..moveTo(cx, cy - 22)
      ..lineTo(cx - 28, cy + 22)
      ..lineTo(cx + 28, cy + 22)
      ..close();
    canvas.drawPath(slice, Paint()..color = const Color(0xFFFFCA28));
    canvas.drawCircle(
      Offset(cx - 4, cy + 4),
      4,
      Paint()..color = const Color(0xFFD32F2F),
    );
    canvas.drawCircle(
      Offset(cx + 8, cy + 13),
      4,
      Paint()..color = const Color(0xFFD32F2F),
    );
  }

  void _drawDonut(Canvas canvas, double cx, double cy) {
    canvas.drawCircle(
      Offset(cx, cy + 4),
      24,
      Paint()..color = const Color(0xFFEC407A),
    );
    canvas.drawCircle(
      Offset(cx, cy + 4),
      8,
      Paint()..color = Colors.white,
    );
  }

  void _drawBun(Canvas canvas, double cx, double cy) {
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, cy + 16), width: 68, height: 48),
      math.pi,
      math.pi,
      true,
      Paint()..color = const Color(0xFFC67C28),
    );
  }

  void _drawSweets(Canvas canvas, double cx, double cy) {
    canvas.drawCircle(
      Offset(cx - 16, cy + 12),
      12,
      Paint()..color = const Color(0xFFFFA000),
    );
    canvas.drawCircle(
      Offset(cx + 14, cy + 12),
      12,
      Paint()..color = const Color(0xFFFF8F00),
    );
    canvas.drawCircle(
      Offset(cx, cy - 2),
      12,
      Paint()..color = const Color(0xFFFFB300),
    );
  }

  void _drawIceCream(Canvas canvas, double cx, double cy) {
    final cone = Path()
      ..moveTo(cx - 16, cy + 2)
      ..lineTo(cx + 16, cy + 2)
      ..lineTo(cx, cy + 28)
      ..close();
    canvas.drawPath(cone, Paint()..color = const Color(0xFFD99B26));
    canvas.drawCircle(
      Offset(cx, cy - 4),
      16,
      Paint()..color = const Color(0xFFF48FB1),
    );
  }

  void _drawJuice(Canvas canvas, double cx, double cy) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, cy + 4), width: 32, height: 42),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFFFF9800),
    );
  }

  @override
  bool shouldRepaint(covariant _FoodDishIllustrationPainter oldDelegate) {
    return oldDelegate.dishType != dishType ||
        oldDelegate.accentColor != accentColor;
  }
}