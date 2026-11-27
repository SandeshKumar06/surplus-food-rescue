import 'dart:math' as math;
import 'package:flutter/material.dart';

const List<String> kMoodbidriPlaces = [
  'Moodbidri Town',
  'Vidyagiri',
  'Alangar',
  'Mijar',
  'Pranthya',
];

const Map<String, Offset> kMoodbidriDefaultCoords = {
  'Moodbidri Town': Offset(0.50, 0.50),
  'Vidyagiri': Offset(0.76, 0.28),
  'Alangar': Offset(0.24, 0.32),
  'Mijar': Offset(0.22, 0.74),
  'Pranthya': Offset(0.75, 0.72),
};

/// Shared Moodbidri town map canvas used for both Shop/Home pin selection
/// and live customer-delivery route tracking (zero device GPS required).
class MoodbidriMapCanvas extends StatelessWidget {
  final double? storePinX;
  final double? storePinY;
  final String storeLabel;
  final double? customerPinX;
  final double? customerPinY;
  final String customerLabel;
  final double? riderProgress; // null = hide rider, 0.0..1.0 = show rider
  final void Function(double normX, double normY)? onTapPoint;

  const MoodbidriMapCanvas({
    super.key,
    this.storePinX,
    this.storePinY,
    this.storeLabel = 'SHOP',
    this.customerPinX,
    this.customerPinY,
    this.customerLabel = 'HOME',
    this.riderProgress,
    this.onTapPoint,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final double w = constraints.maxWidth;
        final double h = constraints.maxHeight;

        return GestureDetector(
          onTapDown: onTapPoint == null
              ? null
              : (details) {
                  final double nx =
                      (details.localPosition.dx / w).clamp(0.08, 0.92);
                  final double ny =
                      (details.localPosition.dy / h).clamp(0.12, 0.88);
                  onTapPoint!(nx, ny);
                },
          child: CustomPaint(
            size: Size(w, h),
            painter: _MoodbidriTownPainter(
              storePin: (storePinX != null && storePinY != null)
                  ? Offset(storePinX!, storePinY!)
                  : null,
              storeLabel: storeLabel,
              customerPin: (customerPinX != null && customerPinY != null)
                  ? Offset(customerPinX!, customerPinY!)
                  : null,
              customerLabel: customerLabel,
              riderProgress: riderProgress,
            ),
          ),
        );
      },
    );
  }
}

class _MoodbidriTownPainter extends CustomPainter {
  final Offset? storePin;
  final String storeLabel;
  final Offset? customerPin;
  final String customerLabel;
  final double? riderProgress;

  _MoodbidriTownPainter({
    required this.storePin,
    required this.storeLabel,
    required this.customerPin,
    required this.customerLabel,
    required this.riderProgress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // 1. Background
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFEAF0EC),
    );

    // 2. Green Parks & Campus Zones (Swaraj Maidan, Vidyagiri Campus)
    final parkPaint = Paint()..color = const Color(0xFFD2E7D6);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.64, size.height * 0.12, 58, 34),
        const Radius.circular(8),
      ),
      parkPaint,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(size.width * 0.42, size.height * 0.36, 44, 24),
        const Radius.circular(6),
      ),
      parkPaint,
    );

    // 3. Moodbidri Road Network (NH-169 & Local Streets)
    final localRoad = Paint()
      ..color = Colors.white
      ..strokeWidth = 6.5
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final highway = Paint()
      ..color = const Color(0xFFFFF2C6)
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final town = Offset(size.width * 0.50, size.height * 0.50);
    final vidyagiri = Offset(size.width * 0.76, size.height * 0.28);
    final alangar = Offset(size.width * 0.24, size.height * 0.32);
    final mijar = Offset(size.width * 0.22, size.height * 0.74);
    final pranthya = Offset(size.width * 0.75, size.height * 0.72);

    canvas.drawLine(mijar, town, highway);
    canvas.drawLine(town, vidyagiri, highway);
    canvas.drawLine(alangar, town, localRoad);
    canvas.drawLine(town, pranthya, localRoad);
    canvas.drawLine(alangar, mijar, localRoad);
    canvas.drawLine(vidyagiri, pranthya, localRoad);

    // 4. Moodbidri Area Labels
    for (final entry in kMoodbidriDefaultCoords.entries) {
      final pt = Offset(
        entry.value.dx * size.width,
        entry.value.dy * size.height,
      );
      canvas.drawCircle(pt, 3, Paint()..color = Colors.grey.shade500);
      final tp = TextPainter(
        text: TextSpan(
          text: entry.key == 'Moodbidri Town' ? 'Town Center' : entry.key,
          style: TextStyle(
            color: Colors.grey.shade700,
            fontSize: 9.5,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(pt.dx - tp.width / 2, pt.dy + 5));
    }

    // 5. Route Line & Moving Rider (when both Store & Customer pins exist)
    if (storePin != null && customerPin != null) {
      final startPt = Offset(
        storePin!.dx * size.width,
        storePin!.dy * size.height,
      );
      Offset endPt = Offset(
        customerPin!.dx * size.width,
        customerPin!.dy * size.height,
      );

      if ((startPt - endPt).distance < 12) {
        endPt = Offset(
          (startPt.dx + 64).clamp(24.0, size.width - 24.0),
          (startPt.dy - 22).clamp(24.0, size.height - 28.0),
        );
      }

      final midCtrl = Offset(
        (startPt.dx + endPt.dx) / 2,
        math.min(startPt.dy, endPt.dy) - 18,
      );

      final routePath = Path()
        ..moveTo(startPt.dx, startPt.dy)
        ..quadraticBezierTo(midCtrl.dx, midCtrl.dy, endPt.dx, endPt.dy);

      canvas.drawPath(
        routePath,
        Paint()
          ..color = const Color(0xFF90CAF9)
          ..strokeWidth = 4
          ..style = PaintingStyle.stroke,
      );

      final metrics = routePath.computeMetrics().toList();
      if (metrics.isNotEmpty && riderProgress != null) {
        final metric = metrics.first;
        final double clamped = riderProgress!.clamp(0.0, 1.0);
        final completedPath = metric.extractPath(0, metric.length * clamped);

        canvas.drawPath(
          completedPath,
          Paint()
            ..color = const Color(0xFF1B5E20)
            ..strokeWidth = 4.5
            ..style = PaintingStyle.stroke,
        );

        final tangent = metric.getTangentForOffset(metric.length * clamped);
        if (tangent != null) {
          final riderPos = tangent.position;
          canvas.drawCircle(
            riderPos,
            13,
            Paint()..color = const Color(0xFF1565C0).withValues(alpha: 0.22),
          );
          canvas.drawCircle(
            riderPos,
            8,
            Paint()..color = const Color(0xFF1565C0),
          );
          canvas.drawCircle(
            riderPos,
            3.5,
            Paint()..color = Colors.white,
          );
        }
      }

      _drawPin(canvas, startPt, const Color(0xFFE65100), storeLabel);
      _drawPin(canvas, endPt, const Color(0xFF1B5E20), customerLabel);
      return;
    }

    // 6. Single Pin Mode (Registration Map Picker)
    if (storePin != null) {
      final pt = Offset(
        storePin!.dx * size.width,
        storePin!.dy * size.height,
      );
      _drawPin(canvas, pt, const Color(0xFFE65100), storeLabel);
    }
    if (customerPin != null) {
      final pt = Offset(
        customerPin!.dx * size.width,
        customerPin!.dy * size.height,
      );
      _drawPin(canvas, pt, const Color(0xFF1B5E20), customerLabel);
    }
  }

  void _drawPin(Canvas canvas, Offset pos, Color color, String label) {
    canvas.drawCircle(
      pos,
      12,
      Paint()..color = color.withValues(alpha: 0.18),
    );
    canvas.drawCircle(pos, 7, Paint()..color = color);
    canvas.drawCircle(pos, 3, Paint()..color = Colors.white);

    final tp = TextPainter(
      text: TextSpan(
        text: label,
        style: TextStyle(
          color: color,
          fontSize: 9.5,
          fontWeight: FontWeight.w900,
        ),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.dx - tp.width / 2, pos.dy - 21));
  }

  @override
  bool shouldRepaint(covariant _MoodbidriTownPainter oldDelegate) {
    return oldDelegate.storePin != storePin ||
        oldDelegate.customerPin != customerPin ||
        oldDelegate.riderProgress != riderProgress ||
        oldDelegate.storeLabel != storeLabel ||
        oldDelegate.customerLabel != customerLabel;
  }
}

/// Interactive Moodbidri Shop/Home location picker for Sign Up & Profile setup.
class MoodbidriLocationPicker extends StatelessWidget {
  final String role; // 'customer' | 'store' | 'delivery'
  final String selectedArea;
  final double pinX;
  final double pinY;
  final TextEditingController landmarkController;
  final ValueChanged<String> onAreaChanged;
  final void Function(double x, double y) onPinMoved;

  const MoodbidriLocationPicker({
    super.key,
    required this.role,
    required this.selectedArea,
    required this.pinX,
    required this.pinY,
    required this.landmarkController,
    required this.onAreaChanged,
    required this.onPinMoved,
  });

  void _selectArea(String place) {
    onAreaChanged(place);
    final defaultPt =
        kMoodbidriDefaultCoords[place] ?? const Offset(0.50, 0.50);
    onPinMoved(defaultPt.dx, defaultPt.dy);
  }

  @override
  Widget build(BuildContext context) {
    final bool isStore = role == 'store';
    final bool isDelivery = role == 'delivery';

    final String sectionTitle = isStore
        ? 'Pin Your Shop / Cafe on Moodbidri Map'
        : (isDelivery
            ? 'Pin Your Rider Stand on Moodbidri Map'
            : 'Pin Your Home / Hostel on Moodbidri Map');

    final String landmarkLabel = isStore
        ? 'Shop Address / Landmark *'
        : (isDelivery
            ? 'Rider Base Point *'
            : 'Home / Hostel Landmark *');

    final String landmarkHint = isStore
        ? 'e.g., Near Swaraj Maidan, Main Road'
        : (isDelivery
            ? 'e.g., Moodbidri Bus Stand Circle'
            : 'e.g., Vidyagiri Main Gate / Hostel Block');

    final Color accentColor = isStore
        ? const Color(0xFFE65100)
        : (isDelivery ? const Color(0xFF1565C0) : const Color(0xFF1B5E20));

    final bool hasNavigator = Navigator.maybeOf(context) != null;

    Widget pickerContent = Material(
      type: MaterialType.transparency,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF6FAF7),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFC8E6C9), width: 1.4),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isStore ? Icons.storefront : Icons.home_work_rounded,
                  color: accentColor,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    sectionTitle,
                    style: TextStyle(
                      fontWeight: FontWeight.w900,
                      fontSize: 13.5,
                      color: accentColor,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Moodbidri Locality Selector (uses Dropdown when Navigator exists,
            // or inline ChoiceChips if rendered outside MaterialApp)
            if (hasNavigator)
              DropdownButtonFormField<String>(
                initialValue: selectedArea,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: 'Moodbidri Area',
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 12,
                  ),
                  prefixIcon: Icon(Icons.location_on, color: accentColor),
                  border: const OutlineInputBorder(),
                ),
                items: kMoodbidriPlaces
                    .map((place) => DropdownMenuItem(
                          value: place,
                          child: Text(place),
                        ))
                    .toList(),
                onChanged: (val) {
                  if (val != null) _selectArea(val);
                },
              )
            else
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: kMoodbidriPlaces.map((place) {
                  final bool isSelected = place == selectedArea;
                  return ChoiceChip(
                    label: Text(place),
                    selected: isSelected,
                    selectedColor: accentColor.withValues(alpha: 0.18),
                    labelStyle: TextStyle(
                      fontSize: 12,
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected ? accentColor : Colors.black87,
                    ),
                    onSelected: (_) => _selectArea(place),
                  );
                }).toList(),
              ),
            const SizedBox(height: 10),

            // Tap-to-Pin Moodbidri Town Map
            Container(
              height: 165,
              width: double.infinity,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFB7D6BE)),
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(9),
                child: Stack(
                  children: [
                    MoodbidriMapCanvas(
                      storePinX: isStore ? pinX : null,
                      storePinY: isStore ? pinY : null,
                      storeLabel: 'MY SHOP',
                      customerPinX: !isStore ? pinX : null,
                      customerPinY: !isStore ? pinY : null,
                      customerLabel: isDelivery ? 'RIDER' : 'MY HOME',
                      onTapPoint: onPinMoved,
                    ),
                    Positioned(
                      top: 8,
                      left: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.92),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          isStore
                              ? 'Tap anywhere on Moodbidri map to pin your Shop'
                              : 'Tap anywhere on Moodbidri map to pin your Home',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF212121),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Landmark / Shop / Home Text Field
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.grey.shade400),
              ),
              child: Row(
                children: [
                  Icon(Icons.edit_location_alt, color: accentColor, size: 20),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: landmarkController,
                      maxLines: 1,
                      decoration: InputDecoration(
                        labelText: landmarkLabel,
                        hintText: landmarkHint,
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (Localizations.of<MaterialLocalizations>(
          context,
          MaterialLocalizations,
        ) ==
        null) {
      pickerContent = Localizations(
        locale: const Locale('en', 'US'),
        delegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
        ],
        child: pickerContent,
      );
    }

    if (Directionality.maybeOf(context) == null) {
      pickerContent = Directionality(
        textDirection: TextDirection.ltr,
        child: pickerContent,
      );
    }

    return pickerContent;
  }
}