import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../widgets/live_order_tracking_map.dart';
import '../widgets/moodbidri_location_picker.dart';

class DeliveryPartnerScreen extends StatefulWidget {
  final String partnerId;
  final String partnerName;
  final String partnerArea;

  const DeliveryPartnerScreen({
    super.key,
    required this.partnerId,
    required this.partnerName,
    required this.partnerArea,
  });

  @override
  State<DeliveryPartnerScreen> createState() => _DeliveryPartnerScreenState();
}

class _DeliveryPartnerScreenState extends State<DeliveryPartnerScreen> {
  int _tabIndex = 0;

  int _extractCreatedMillis(Map<String, dynamic> data) {
    final int? localMillis = data['createdAtMillis'] as int?;
    if (localMillis != null) return localMillis;
    final Timestamp? ts = data['createdAt'] as Timestamp?;
    if (ts != null) return ts.millisecondsSinceEpoch;
    return DateTime.now().millisecondsSinceEpoch;
  }

  Future<void> _acceptDelivery(DocumentSnapshot orderDoc) async {
    try {
      await FirebaseFirestore.instance.runTransaction((tx) async {
        final fresh = await tx.get(orderDoc.reference);
        final freshData = fresh.data() as Map<String, dynamic>?;
        if (freshData == null) {
          throw Exception('Order no longer exists.');
        }
        final status = (freshData['status'] ?? '').toString();
        final existingRider = (freshData['deliveryPartnerId'] ?? '').toString();
        if (existingRider.isNotEmpty ||
            status == 'out_for_delivery' ||
            status == 'picked_up') {
          throw Exception('Another delivery partner already accepted this order.');
        }

        tx.update(orderDoc.reference, {
          'status': 'out_for_delivery',
          'deliveryPartnerId': widget.partnerId,
          'deliveryPartnerName': widget.partnerName,
          'riderProgress': 0.20,
          'acceptedAt': FieldValue.serverTimestamp(),
        });
      });

      if (!mounted) return;
      setState(() => _tabIndex = 1);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Order accepted! Update your route progress and verify the 4-digit PIN at doorstep.',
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

  Future<void> _updateRiderProgress(
    DocumentReference orderRef,
    double newProgress,
  ) async {
    try {
      await orderRef.update({
        'riderProgress': double.parse(newProgress.toStringAsFixed(2)),
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Could not update route progress: $e')),
        );
      }
    }
  }

  void _verifyDoorstepPinDialog({
    required DocumentReference orderRef,
    required String expectedPin,
    required String customerName,
    required String bagTitle,
    required int totalBill,
  }) {
    final pinCtrl = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Doorstep Delivery PIN'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Collect ₹$totalBill from $customerName and ask for their 4-digit PIN for "$bagTitle":',
              style: const TextStyle(fontSize: 13.5),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: pinCtrl,
              keyboardType: TextInputType.number,
              maxLength: 4,
              autofocus: true,
              decoration: const InputDecoration(
                labelText: '4-Digit Customer PIN',
                prefixIcon: Icon(Icons.pin),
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
          FilledButton.icon(
            icon: const Icon(Icons.check_circle),
            label: const Text('Complete Delivery'),
            onPressed: () async {
              if (pinCtrl.text.trim() == expectedPin) {
                await orderRef.update({
                  'status': 'picked_up',
                  'riderProgress': 1.0,
                  'deliveredAt': FieldValue.serverTimestamp(),
                });
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'PIN verified! Order delivered & food rescued.',
                      ),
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
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F5F4),
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Rider • ${widget.partnerName}',
              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 17),
            ),
            Text(
              'Moodbidri Zone • ${widget.partnerArea}',
              style: TextStyle(fontSize: 12, color: Colors.grey.shade700),
            ),
          ],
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
            icon: Icon(Icons.delivery_dining_outlined),
            selectedIcon: Icon(Icons.delivery_dining),
            label: 'Available Pickups',
          ),
          NavigationDestination(
            icon: Icon(Icons.route_outlined),
            selectedIcon: Icon(Icons.route),
            label: 'My Deliveries',
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: _tabIndex == 0
              ? _buildAvailableOrdersList()
              : _buildMyDeliveriesList(),
        ),
      ),
    );
  }

  Widget _buildAvailableOrdersList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('orders').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading orders: ${snapshot.error}'),
          );
        }
        if (snapshot.connectionState == ConnectionState.waiting &&
            !snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = (snapshot.data?.docs ?? []).where((doc) {
          final d = doc.data() as Map<String, dynamic>;
          final status = (d['status'] ?? 'reserved').toString();
          final riderId = (d['deliveryPartnerId'] ?? '').toString();
          return riderId.isEmpty &&
              (status == 'preparing' || status == 'reserved');
        }).toList();

        // Prioritize prepared orders & orders in rider's current Moodbidri area
        docs.sort((a, b) {
          final aData = a.data() as Map<String, dynamic>;
          final bData = b.data() as Map<String, dynamic>;
          final aPrepared = aData['status'] == 'preparing' ? 0 : 1;
          final bPrepared = bData['status'] == 'preparing' ? 0 : 1;
          if (aPrepared != bPrepared) return aPrepared.compareTo(bPrepared);

          final aLocal = aData['storeArea'] == widget.partnerArea ? 0 : 1;
          final bLocal = bData['storeArea'] == widget.partnerArea ? 0 : 1;
          if (aLocal != bLocal) return aLocal.compareTo(bLocal);

          return _extractCreatedMillis(bData)
              .compareTo(_extractCreatedMillis(aData));
        });

        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'No open delivery pickups in Moodbidri right now.\nNew orders from cafes will appear here automatically.',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final bool isPrepared = data['status'] == 'preparing';
            final String storeName = (data['storeName'] ?? 'Cafe').toString();
            final String storeArea =
                (data['storeArea'] ?? data['area'] ?? 'Moodbidri').toString();
            final String storeLandmark =
                (data['storeLandmark'] ?? '').toString();
            final String customerName =
                (data['customerName'] ?? 'Customer').toString();
            final String customerArea =
                (data['customerArea'] ?? 'Moodbidri').toString();
            final String customerLandmark =
                (data['customerLandmark'] ?? '').toString();
            final int qty = (data['quantity'] ?? 1) as int;
            final int bill = (data['rescuePrice'] ?? 0) as int;

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: isPrepared
                                ? const Color(0xFFE8F5E9)
                                : const Color(0xFFFFF3E0),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            isPrepared
                                ? '✅ Food Prepared • Ready for Pickup'
                                : '⏳ Cafe Preparing Order',
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              color: isPrepared
                                  ? const Color(0xFF1B5E20)
                                  : const Color(0xFFE65100),
                            ),
                          ),
                        ),
                        Text(
                          'Collect ₹$bill',
                          style: const TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 16,
                            color: Color(0xFF1B5E20),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '${data['bagTitle'] ?? 'Surplus Bag'} (×$qty)',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                    const SizedBox(height: 10),
                    _buildStopRow(
                      icon: Icons.storefront,
                      iconColor: const Color(0xFF5D1049),
                      label: 'PICKUP FROM',
                      title: '$storeName ($storeArea)',
                      subtitle: storeLandmark,
                    ),
                    const SizedBox(height: 8),
                    _buildStopRow(
                      icon: Icons.home_rounded,
                      iconColor: const Color(0xFF1565C0),
                      label: 'DELIVER TO',
                      title: '$customerName ($customerArea)',
                      subtitle: customerLandmark,
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 46,
                      child: FilledButton.icon(
                        onPressed: () => _acceptDelivery(doc),
                        icon: const Icon(Icons.two_wheeler),
                        label: const Text(
                          'Accept Delivery Route',
                          style: TextStyle(fontWeight: FontWeight.bold),
                        ),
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

  Widget _buildStopRow({
    required IconData icon,
    required Color iconColor,
    required String label,
    required String title,
    required String subtitle,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: iconColor.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 18, color: iconColor),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                  color: Colors.grey.shade600,
                ),
              ),
              Text(
                title,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 13.5,
                ),
              ),
              if (subtitle.isNotEmpty)
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.grey.shade700,
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildMyDeliveriesList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('deliveryPartnerId', isEqualTo: widget.partnerId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(
            child: Text('Error loading deliveries: ${snapshot.error}'),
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
          final aActive = aData['status'] != 'picked_up' ? 0 : 1;
          final bActive = bData['status'] != 'picked_up' ? 0 : 1;
          if (aActive != bActive) return aActive.compareTo(bActive);
          return _extractCreatedMillis(bData)
              .compareTo(_extractCreatedMillis(aData));
        });

        final int completedCount = docs
            .where((d) =>
                (d.data() as Map<String, dynamic>)['status'] == 'picked_up')
            .length;
        final int activeCount = docs.length - completedCount;

        if (docs.isEmpty) {
          return const Center(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text(
                'You have not accepted any deliveries yet.\nCheck "Available Pickups" to start delivering!',
                textAlign: TextAlign.center,
              ),
            ),
          );
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFF1B5E20),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildMetric('Active Routes', '$activeCount'),
                  Container(width: 1, height: 28, color: Colors.white24),
                  _buildMetric('Completed', '$completedCount'),
                  Container(width: 1, height: 28, color: Colors.white24),
                  _buildMetric('Total Runs', '${docs.length}'),
                ],
              ),
            ),
            ...docs.map((doc) {
              final data = doc.data() as Map<String, dynamic>;
              final String status =
                  (data['status'] ?? 'out_for_delivery').toString();
              final bool isDelivered = status == 'picked_up';
              final String storeName = (data['storeName'] ?? 'Cafe').toString();
              final String storeArea =
                  (data['storeArea'] ?? data['area'] ?? 'Moodbidri').toString();
              final String storeLandmark =
                  (data['storeLandmark'] ?? '').toString();
              final Offset defaultStorePt =
                  kMoodbidriDefaultCoords[storeArea] ?? const Offset(0.50, 0.50);
              final double storePinX =
                  (data['storePinX'] as num?)?.toDouble() ?? defaultStorePt.dx;
              final double storePinY =
                  (data['storePinY'] as num?)?.toDouble() ?? defaultStorePt.dy;

              final String customerName =
                  (data['customerName'] ?? 'Customer').toString();
              final String customerArea =
                  (data['customerArea'] ?? 'Moodbidri').toString();
              final String customerLandmark =
                  (data['customerLandmark'] ?? '').toString();
              final double customerPinX =
                  (data['customerPinX'] as num?)?.toDouble() ?? 0.50;
              final double customerPinY =
                  (data['customerPinY'] as num?)?.toDouble() ?? 0.50;
              final double riderProgress =
                  (data['riderProgress'] as num?)?.toDouble() ?? 0.25;
              final int qty = (data['quantity'] ?? 1) as int;
              final int bill = (data['rescuePrice'] ?? 0) as int;

              return Card(
                margin: const EdgeInsets.only(bottom: 16),
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(
                            child: Text(
                              '${data['bagTitle'] ?? 'Surplus Bag'} (×$qty)',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isDelivered
                                  ? Colors.green.shade100
                                  : Colors.blue.shade100,
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              isDelivered ? 'DELIVERED ✅' : 'IN TRANSIT 🛵',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: isDelivered
                                    ? Colors.green.shade900
                                    : Colors.blue.shade900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Customer: $customerName • Collect ₹$bill',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: Colors.grey.shade800,
                        ),
                      ),
                      const SizedBox(height: 12),

                      // Live Moodbidri Map visible to Rider & synced to Customer
                      OrderStatusTrackerCard(
                        status: status,
                        storeName: storeName,
                        storeArea: storeArea,
                        storeLandmark: storeLandmark,
                        storePinX: storePinX,
                        storePinY: storePinY,
                        customerArea: customerArea,
                        customerLandmark: customerLandmark,
                        customerPinX: customerPinX,
                        customerPinY: customerPinY,
                        deliveryPartnerName: widget.partnerName,
                        riderProgress: riderProgress,
                      ),

                      if (!isDelivered) ...[
                        const SizedBox(height: 14),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Text(
                              'Update Live Map Progress:',
                              style: TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13,
                              ),
                            ),
                            Text(
                              '${(riderProgress * 100).round()}%',
                              style: const TextStyle(
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF1565C0),
                              ),
                            ),
                          ],
                        ),
                        Slider(
                          value: riderProgress.clamp(0.1, 0.98),
                          min: 0.1,
                          max: 0.98,
                          divisions: 18,
                          label: '${(riderProgress * 100).round()}%',
                          onChanged: (val) =>
                              _updateRiderProgress(doc.reference, val),
                        ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 6,
                          children: [
                            ActionChip(
                              avatar: const Icon(Icons.storefront, size: 16),
                              label: const Text('Picked Up (25%)'),
                              onPressed: () =>
                                  _updateRiderProgress(doc.reference, 0.25),
                            ),
                            ActionChip(
                              avatar:
                                  const Icon(Icons.delivery_dining, size: 16),
                              label: const Text('On Way (60%)'),
                              onPressed: () =>
                                  _updateRiderProgress(doc.reference, 0.60),
                            ),
                            ActionChip(
                              avatar: const Icon(Icons.home, size: 16),
                              label: const Text('At Doorstep (95%)'),
                              onPressed: () =>
                                  _updateRiderProgress(doc.reference, 0.95),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 48,
                          child: FilledButton.icon(
                            icon: const Icon(Icons.pin),
                            label: const Text(
                              'Verify Customer 4-Digit PIN & Complete',
                              style: TextStyle(fontWeight: FontWeight.bold),
                            ),
                            onPressed: () => _verifyDoorstepPinDialog(
                              orderRef: doc.reference,
                              expectedPin:
                                  (data['pickupPin'] ?? '').toString(),
                              customerName: customerName,
                              bagTitle:
                                  (data['bagTitle'] ?? 'Food Item').toString(),
                              totalBill: bill,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }

  Widget _buildMetric(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(
            color: Colors.white70,
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}