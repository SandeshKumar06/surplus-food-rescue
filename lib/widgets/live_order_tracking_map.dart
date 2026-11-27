import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'moodbidri_location_picker.dart';

class OrderStatusTrackerCard extends StatelessWidget {
  final String status; // reserved | preparing | out_for_delivery | picked_up
  final String storeName;
  final String storeArea;
  final String storeLandmark;
  final double storePinX;
  final double storePinY;
  final String customerArea;
  final String customerLandmark;
  final double customerPinX;
  final double customerPinY;
  final String deliveryPartnerName;
  final double riderProgress; // 0.0 to 1.0

  const OrderStatusTrackerCard({
    super.key,
    required this.status,
    required this.storeName,
    required this.storeArea,
    this.storeLandmark = '',
    required this.storePinX,
    required this.storePinY,
    required this.customerArea,
    this.customerLandmark = '',
    required this.customerPinX,
    required this.customerPinY,
    this.deliveryPartnerName = '',
    this.riderProgress = 0.0,
  });

  int get _currentStepIndex {
    switch (status) {
      case 'preparing':
        return 1;
      case 'out_for_delivery':
        return 2;
      case 'picked_up':
        return 3;
      case 'reserved':
      default:
        return 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    final int step = _currentStepIndex;
    final bool isLocked = step >= 1 && step < 3;
    final bool isOutForDelivery = status == 'out_for_delivery';
    final bool isDelivered = status == 'picked_up';

    final double effectiveProgress = isDelivered
        ? 1.0
        : (isOutForDelivery ? riderProgress.clamp(0.08, 0.96) : 0.0);

    final int etaMins = isDelivered
        ? 0
        : (isOutForDelivery
            ? math.max(2, ((1.0 - effectiveProgress) * 12).round())
            : 14);

    final String shopDisplay =
        storeLandmark.isNotEmpty ? '$storeLandmark ($storeArea)' : storeArea;
    final String homeDisplay = customerLandmark.isNotEmpty
        ? '$customerLandmark ($customerArea)'
        : customerArea;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF7FAF8),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFC8E6C9), width: 1.3),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.local_shipping_rounded,
                    size: 18,
                    color: Color(0xFF1B5E20),
                  ),
                  SizedBox(width: 6),
                  Text(
                    'MOODBIDRI LIVE ORDER TRACKER',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.5,
                      color: Color(0xFF1B5E20),
                    ),
                  ),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: isDelivered
                      ? const Color(0xFFE8F5E9)
                      : (isOutForDelivery
                          ? const Color(0xFFE3F2FD)
                          : const Color(0xFFFFF3E0)),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isDelivered
                      ? 'Delivered'
                      : (isOutForDelivery
                          ? 'ETA ~$etaMins min'
                          : (step == 1 ? 'Prepared' : 'Placed')),
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: isDelivered
                        ? const Color(0xFF1B5E20)
                        : (isOutForDelivery
                            ? const Color(0xFF0D47A1)
                            : const Color(0xFFE65100)),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // 4-Step Visual Progress Bar
          _OrderStageStepper(currentStep: step),
          const SizedBox(height: 10),

          // Cancellation Lock Banner once Prepared or Out for Delivery
          if (isLocked)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E1),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: const Color(0xFFFFB300)),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.lock_clock_rounded,
                    size: 16,
                    color: Color(0xFFE65100),
                  ),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      isOutForDelivery
                          ? 'Out for delivery${deliveryPartnerName.isNotEmpty ? " with $deliveryPartnerName" : ""} • Order cannot be cancelled now.'
                          : 'Food is prepared at $storeName • Cancellation is now locked.',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF4E342E),
                      ),
                    ),
                  ),
                ],
              ),
            ),

          // Moodbidri Route Map
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              height: 185,
              width: double.infinity,
              child: Stack(
                children: [
                  MoodbidriMapCanvas(
                    storePinX: storePinX,
                    storePinY: storePinY,
                    storeLabel: 'SHOP',
                    customerPinX: customerPinX,
                    customerPinY: customerPinY,
                    customerLabel: 'HOME',
                    riderProgress: step >= 1 ? effectiveProgress : null,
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
                        color: Colors.white.withValues(alpha: 0.93),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        '$shopDisplay  →  $homeDisplay',
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF1A1A1A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  Positioned(
                    bottom: 8,
                    left: 8,
                    right: 8,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.95),
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(color: Colors.grey.shade300),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            isDelivered
                                ? Icons.check_circle
                                : (isOutForDelivery
                                    ? Icons.delivery_dining
                                    : Icons.storefront),
                            size: 18,
                            color: isOutForDelivery
                                ? const Color(0xFF1565C0)
                                : const Color(0xFF1B5E20),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              isDelivered
                                  ? 'Delivered to $homeDisplay'
                                  : (isOutForDelivery
                                      ? 'Rider ${deliveryPartnerName.isNotEmpty ? deliveryPartnerName : "Partner"} on Moodbidri route (${(effectiveProgress * 100).round()}%)'
                                      : (step == 1
                                          ? 'Packed at $storeName • Waiting for rider'
                                          : 'Awaiting preparation at $storeName')),
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF212121),
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _OrderStageStepper extends StatelessWidget {
  final int currentStep;

  const _OrderStageStepper({required this.currentStep});

  static const List<String> _labels = [
    'Placed',
    'Prepared',
    'On the Way',
    'Delivered',
  ];

  static const List<IconData> _icons = [
    Icons.receipt_outlined,
    Icons.restaurant_rounded,
    Icons.delivery_dining_rounded,
    Icons.home_rounded,
  ];

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(_labels.length * 2 - 1, (idx) {
        if (idx.isOdd) {
          final int lineIndex = idx ~/ 2;
          final bool active = currentStep > lineIndex;
          return Expanded(
            child: Container(
              height: 3,
              margin: const EdgeInsets.only(bottom: 16),
              color: active ? const Color(0xFF2E7D32) : Colors.grey.shade300,
            ),
          );
        }

        final int stepIdx = idx ~/ 2;
        final bool completed = currentStep >= stepIdx;
        final bool isCurrent = currentStep == stepIdx;

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: completed
                    ? const Color(0xFF1B5E20)
                    : Colors.grey.shade200,
                shape: BoxShape.circle,
                border: isCurrent
                    ? Border.all(color: const Color(0xFFFFB300), width: 2.2)
                    : null,
              ),
              child: Icon(
                _icons[stepIdx],
                size: 15,
                color: completed ? Colors.white : Colors.grey.shade600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _labels[stepIdx],
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: completed ? FontWeight.w800 : FontWeight.w500,
                color: completed
                    ? const Color(0xFF1B5E20)
                    : Colors.grey.shade600,
              ),
            ),
          ],
        );
      }),
    );
  }
}