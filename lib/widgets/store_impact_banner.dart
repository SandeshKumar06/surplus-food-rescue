import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class StoreImpactBanner extends StatelessWidget {
  final String storeId;

  const StoreImpactBanner({
    super.key,
    required this.storeId,
  });

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('storeId', isEqualTo: storeId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const SizedBox.shrink();
        }

        final docs = snapshot.data?.docs ?? [];

        int totalRevenue = 0;
        int collectedRevenue = 0;
        int totalItemsRescued = 0;
        int completedPickups = 0;
        int pendingPickups = 0;

        for (final doc in docs) {
          final data = doc.data() as Map<String, dynamic>;
          final int price = (data['rescuePrice'] as num?)?.toInt() ?? 0;
          final int qty = (data['quantity'] as num?)?.toInt() ?? 1;
          final bool isPickedUp = data['status'] == 'picked_up';

          totalRevenue += price;
          totalItemsRescued += qty;

          if (isPickedUp) {
            collectedRevenue += price;
            completedPickups++;
          } else {
            pendingPickups++;
          }
        }

        return Container(
          margin: const EdgeInsets.fromLTRB(16, 12, 16, 4),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF1B5E20), Color(0xFF2E7D32)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFF1B5E20).withValues(alpha: 0.22),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.insights_rounded,
                        color: Color(0xFFFFD54F),
                        size: 18,
                      ),
                      SizedBox(width: 6),
                      Text(
                        'Cafe Sales & Rescue Impact',
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 13.5,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      '₹$collectedRevenue Collected',
                      style: const TextStyle(
                        color: Color(0xFFFFF8E1),
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  _buildMetricTile(
                    icon: Icons.currency_rupee_rounded,
                    iconColor: const Color(0xFFFFD54F),
                    value: '₹$totalRevenue',
                    label: 'Total Sales',
                  ),
                  const SizedBox(width: 8),
                  _buildMetricTile(
                    icon: Icons.eco_rounded,
                    iconColor: const Color(0xFFA5D6A7),
                    value: '$totalItemsRescued',
                    label:
                        totalItemsRescued == 1 ? 'Item Saved' : 'Items Saved',
                  ),
                  const SizedBox(width: 8),
                  _buildMetricTile(
                    icon: Icons.check_circle_outline_rounded,
                    iconColor: const Color(0xFF81D4FA),
                    value: '$completedPickups / ${docs.length}',
                    label: pendingPickups > 0
                        ? '$pendingPickups Pending'
                        : 'Picked Up',
                  ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildMetricTile({
    required IconData icon,
    required Color iconColor,
    required String value,
    required String label,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: Colors.white.withValues(alpha: 0.18),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 15, color: iconColor),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    value,
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                      fontSize: 15.5,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                color: Colors.white.withValues(alpha: 0.85),
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      ),
    );
  }
}