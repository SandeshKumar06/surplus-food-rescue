import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class OrderCancellationService {
  static Future<void> cancelOrderAndRestoreStock({
    required String orderId,
  }) async {
    final firestore = FirebaseFirestore.instance;
    final orderRef = firestore.collection('orders').doc(orderId);

    await firestore.runTransaction((transaction) async {
      final orderSnap = await transaction.get(orderRef);
      if (!orderSnap.exists) {
        throw Exception('Order not found or already cancelled.');
      }

      final orderData = orderSnap.data() as Map<String, dynamic>;
      final String status = (orderData['status'] ?? 'reserved').toString();

      if (status != 'reserved') {
        throw Exception(
          'Cannot cancel order — food is already prepared or out for delivery.',
        );
      }

      final String bagId = (orderData['bagId'] ?? '').toString();
      final int reservedQty = (orderData['quantity'] as num?)?.toInt() ?? 1;

      if (bagId.isNotEmpty) {
        final bagRef = firestore.collection('bags').doc(bagId);
        final bagSnap = await transaction.get(bagRef);

        if (bagSnap.exists) {
          final bagData = bagSnap.data() as Map<String, dynamic>;
          final int currentStock = (bagData['quantity'] as num?)?.toInt() ?? 0;
          transaction.update(bagRef, {
            'quantity': currentStock + reservedQty,
          });
        }
      }

      transaction.delete(orderRef);
    });
  }
}

class CancelOrderButton extends StatefulWidget {
  final String orderId;
  final String bagTitle;
  final int quantity;
  final String storeName;
  final String orderStatus;

  const CancelOrderButton({
    super.key,
    required this.orderId,
    required this.bagTitle,
    required this.quantity,
    required this.storeName,
    this.orderStatus = 'reserved',
  });

  @override
  State<CancelOrderButton> createState() => _CancelOrderButtonState();
}

class _CancelOrderButtonState extends State<CancelOrderButton> {
  bool _isCancelling = false;

  Future<void> _confirmAndCancel() async {
    final bool? confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cancel Reservation?'),
        content: Text(
          'Cancel ${widget.quantity} × "${widget.bagTitle}" from ${widget.storeName}?\n\n'
          'Your reserved item(s) will be returned to the cafe so another customer can rescue them.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep Order'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Colors.red.shade700,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Yes, Cancel'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isCancelling = true);
    try {
      await OrderCancellationService.cancelOrderAndRestoreStock(
        orderId: widget.orderId,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Order cancelled • ${widget.quantity} item(s) returned to ${widget.storeName}.',
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll('Exception: ', '')),
        ),
      );
    } finally {
      if (mounted) setState(() => _isCancelling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    // Lock cancellation once food is prepared or out for delivery
    if (widget.orderStatus != 'reserved') {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Colors.grey.shade100,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.grey.shade300),
        ),
        child: Row(
          children: [
            Icon(Icons.lock_outline, size: 17, color: Colors.grey.shade700),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                widget.orderStatus == 'out_for_delivery'
                    ? 'Cancellation disabled — Order is out for delivery'
                    : 'Cancellation disabled — Food is already prepared',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: Colors.grey.shade700,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        onPressed: _isCancelling ? null : _confirmAndCancel,
        style: OutlinedButton.styleFrom(
          foregroundColor: Colors.red.shade700,
          side: BorderSide(color: Colors.red.shade300),
          padding: const EdgeInsets.symmetric(vertical: 11),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
        icon: _isCancelling
            ? SizedBox(
                width: 16,
                height: 16,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.red.shade700,
                ),
              )
            : const Icon(Icons.cancel_outlined, size: 18),
        label: Text(
          _isCancelling ? 'Cancelling...' : 'Cancel Order & Return Stock',
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    );
  }
}