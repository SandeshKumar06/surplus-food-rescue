import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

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
      title: 'Surplus Food Rescue',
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

/// Checks whether the logged-in user is a 'store' or 'customer' in real time
class RoleRouter extends StatefulWidget {
  const RoleRouter({super.key});

  @override
  State<RoleRouter> createState() => _RoleRouterState();
}

class _RoleRouterState extends State<RoleRouter> {
  String _selectedRole = 'store';
  final _nameController = TextEditingController();
  bool _isSaving = false;

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile(User user) async {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please enter a name.')),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'name': name,
        'email': user.email ?? '',
        'role': _selectedRole,
        'city': 'Mangalore',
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

        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        if (!snapshot.hasData || !snapshot.data!.exists) {
          return Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 400),
                child: Card(
                  margin: const EdgeInsets.all(24),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Complete Your Profile',
                          style: Theme.of(context).textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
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
                                ? 'Bakery or Cafe Name'
                                : 'Your Full Name',
                            border: const OutlineInputBorder(),
                          ),
                        ),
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
          );
        }

        final data = snapshot.data!.data() as Map<String, dynamic>?;
        final role = data?['role'] ?? 'customer';
        final name = data?['name'] ?? user.email ?? 'User';

        if (role == 'store') {
          return StoreHomeScreen(storeId: user.uid, storeName: name);
        }
        return CustomerHomeScreen(customerId: user.uid, customerName: name);
      },
    );
  }
}

// ============================================================================
// 1. AUTHENTICATION SCREEN (LOGIN & SIGN UP)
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

  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submitAuth() async {
    final email = _emailController.text.trim();
    final password = _passwordController.text.trim();
    final name = _nameController.text.trim();

    if (email.isEmpty || password.isEmpty || (!_isLogin && name.isEmpty)) {
      _showMessage('Please fill in all fields.');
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
          'city': 'Mangalore',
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
            constraints: const BoxConstraints(maxWidth: 420),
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
                          ? 'Sign in to rescue Surprise Bags in Mangalore'
                          : 'Create an account to get started',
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
                              ? 'Bakery or Cafe Name'
                              : 'Your Full Name',
                          prefixIcon: const Icon(Icons.badge_outlined),
                          border: const OutlineInputBorder(),
                        ),
                      ),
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
// 2. BAKERY / CAFE DASHBOARD (POST BAGS & VERIFY PICKUP PINS)
// ============================================================================
class StoreHomeScreen extends StatefulWidget {
  final String storeId;
  final String storeName;

  const StoreHomeScreen({
    super.key,
    required this.storeId,
    required this.storeName,
  });

  @override
  State<StoreHomeScreen> createState() => _StoreHomeScreenState();
}

class _StoreHomeScreenState extends State<StoreHomeScreen> {
  int _tabIndex = 0;

  void _openAddBagSheet() {
    final titleCtrl = TextEditingController(text: 'Evening Bakery Mystery Bag');
    final origPriceCtrl = TextEditingController(text: '300');
    final rescuePriceCtrl = TextEditingController(text: '99');
    final qtyCtrl = TextEditingController(text: '5');
    final pickupCtrl = TextEditingController(text: '8:00 PM - 9:30 PM');
    String dietType = 'Veg';

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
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
                    Text(
                      'Post a Surprise Bag',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: titleCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Bag Title',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 12),
                    SegmentedButton<String>(
                      segments: const [
                        ButtonSegment(value: 'Veg', label: Text('Pure Veg')),
                        ButtonSegment(value: 'Egg', label: Text('Contains Egg')),
                        ButtonSegment(value: 'Non-Veg', label: Text('Non-Veg')),
                      ],
                      selected: {dietType},
                      onSelectionChanged: (val) {
                        setSheetState(() => dietType = val.first);
                      },
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: origPriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Original Value (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: TextField(
                            controller: rescuePriceCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Rescue Price (₹)',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: qtyCtrl,
                            keyboardType: TextInputType.number,
                            decoration: const InputDecoration(
                              labelText: 'Bags Available',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          flex: 2,
                          child: TextField(
                            controller: pickupCtrl,
                            decoration: const InputDecoration(
                              labelText: 'Pickup Window',
                              border: OutlineInputBorder(),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: FilledButton.icon(
                        icon: const Icon(Icons.publish),
                        label: const Text('Publish Surprise Bag'),
                        onPressed: () async {
                          final orig = int.tryParse(origPriceCtrl.text.trim());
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
                                content:
                                    Text('Please enter valid prices & quantity.'),
                              ),
                            );
                            return;
                          }

                          await FirebaseFirestore.instance
                              .collection('bags')
                              .add({
                            'storeId': widget.storeId,
                            'storeName': widget.storeName,
                            'title': titleCtrl.text.trim(),
                            'dietType': dietType,
                            'originalPrice': orig,
                            'rescuePrice': rescue,
                            'quantity': qty,
                            'pickupWindow': pickupCtrl.text.trim(),
                            'city': 'Mangalore',
                            'createdAt': FieldValue.serverTimestamp(),
                          });

                          if (ctx.mounted) Navigator.pop(ctx);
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
                    .update({'status': 'picked_up'});
                if (ctx.mounted) Navigator.pop(ctx);
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('PIN verified! Bag marked as picked up.'),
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
        title: Text(widget.storeName),
        actions: [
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
              icon: const Icon(Icons.add),
              label: const Text('Post Bag'),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        onDestinationSelected: (idx) => setState(() => _tabIndex = idx),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.inventory_2_outlined),
            selectedIcon: Icon(Icons.inventory_2),
            label: 'My Bags',
          ),
          NavigationDestination(
            icon: Icon(Icons.pin_outlined),
            selectedIcon: Icon(Icons.pin),
            label: 'Customer Pickups',
          ),
        ],
      ),
      body: _tabIndex == 0 ? _buildMyBagsList() : _buildStoreOrdersList(),
    );
  }

  Widget _buildMyBagsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bags')
          .where('storeId', isEqualTo: widget.storeId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text('No Surprise Bags posted yet.\nTap "+ Post Bag" below.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final qty = data['quantity'] ?? 0;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(
                  data['title'] ?? 'Surprise Bag',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  '${data['dietType']} • ₹${data['rescuePrice']} (was ₹${data['originalPrice']})\n'
                  'Pickup: ${data['pickupWindow']} • Left: $qty',
                ),
                isThreeLine: true,
                trailing: IconButton(
                  icon: const Icon(Icons.delete_outline, color: Colors.red),
                  onPressed: () => doc.reference.delete(),
                ),
              ),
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
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(child: Text('No customer reservations yet.'));
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final isPickedUp = data['status'] == 'picked_up';
            final int qty = data['quantity'] ?? 1;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                title: Text(
                  '${data['customerName']} — ${data['bagTitle']} (×$qty)',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(
                  'Amount to collect: ₹${data['rescuePrice']}\n'
                  'Status: ${isPickedUp ? "Picked Up ✅" : "Waiting for Pickup"}',
                ),
                isThreeLine: true,
                trailing: isPickedUp
                    ? const Icon(Icons.check_circle, color: Colors.green)
                    : FilledButton(
                        onPressed: () => _verifyPinDialog(
                          doc.id,
                          data['pickupPin'] ?? '',
                          '${data['bagTitle']} (×$qty)',
                        ),
                        child: const Text('Verify PIN'),
                      ),
              ),
            );
          },
        );
      },
    );
  }
}

// ============================================================================
// 3. CUSTOMER FEED & RESERVATIONS (QUANTITY PICKER + 4-DIGIT PICKUP PIN)
// ============================================================================
class CustomerHomeScreen extends StatefulWidget {
  final String customerId;
  final String customerName;

  const CustomerHomeScreen({
    super.key,
    required this.customerId,
    required this.customerName,
  });

  @override
  State<CustomerHomeScreen> createState() => _CustomerHomeScreenState();
}

class _CustomerHomeScreenState extends State<CustomerHomeScreen> {
  int _tabIndex = 0;

  void _openQuantitySelector(DocumentSnapshot bagDoc) {
    final bagData = bagDoc.data() as Map<String, dynamic>;
    final int maxQty = bagData['quantity'] ?? 1;
    final int unitPrice = bagData['rescuePrice'] ?? 0;
    final int origPrice = bagData['originalPrice'] ?? unitPrice;
    int selectedQty = 1;

    showModalBottomSheet(
      context: context,
      useSafeArea: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final int totalPrice = unitPrice * selectedQty;
            final int totalSaved = (origPrice - unitPrice) * selectedQty;

            return Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    bagData['title'] ?? 'Surprise Bag',
                    style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${bagData['storeName']} • $maxQty bags available',
                    style: TextStyle(color: Colors.grey[700]),
                  ),
                  const Divider(height: 28),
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
                            onPressed: selectedQty > 1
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
                            onPressed: selectedQty < maxQty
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
                            ? 'Total (You save ₹$totalSaved):'
                            : 'Total to Pay:',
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
                      onPressed: () {
                        Navigator.pop(ctx);
                        _reserveBag(bagDoc, selectedQty);
                      },
                      child: Text(
                        'Confirm $selectedQty ${selectedQty == 1 ? "Bag" : "Bags"} • ₹$totalPrice',
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _reserveBag(DocumentSnapshot bagDoc, int selectedQty) async {
    final bagData = bagDoc.data() as Map<String, dynamic>;
    final pin = (1000 + Random().nextInt(9000)).toString();
    final int unitPrice = bagData['rescuePrice'] ?? 0;

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final freshBag = await transaction.get(bagDoc.reference);
        final int currentQty =
            (freshBag.data() as Map<String, dynamic>)['quantity'] ?? 0;

        if (currentQty < selectedQty) {
          throw Exception(
            currentQty == 0
                ? 'Sorry, this bag just sold out!'
                : 'Only $currentQty bag(s) left!',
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
          'storeId': bagData['storeId'],
          'storeName': bagData['storeName'],
          'customerId': widget.customerId,
          'customerName': widget.customerName,
          'quantity': selectedQty,
          'unitPrice': unitPrice,
          'rescuePrice': unitPrice * selectedQty,
          'pickupWindow': bagData['pickupWindow'],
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
            'Reserved $selectedQty bag(s)! Your 4-digit pickup PIN is $pin',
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Rescue Food • Mangalore'),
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
            label: 'Available Bags',
          ),
          NavigationDestination(
            icon: Icon(Icons.receipt_long_outlined),
            selectedIcon: Icon(Icons.receipt_long),
            label: 'My Pickups',
          ),
        ],
      ),
      body: _tabIndex == 0 ? _buildAvailableBagsFeed() : _buildMyPickupsList(),
    );
  }

  Widget _buildAvailableBagsFeed() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('bags')
          .where('quantity', isGreaterThan: 0)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child:
                Text('No Surprise Bags available right now.\nCheck back soon!'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final doc = docs[index];
            final data = doc.data() as Map<String, dynamic>;
            final diet = data['dietType'] ?? 'Veg';
            final isVeg = diet == 'Veg';

            return Card(
              margin: const EdgeInsets.only(bottom: 14),
              elevation: 2,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          data['storeName'] ?? 'Local Bakery',
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color: Colors.green.shade800,
                          ),
                        ),
                        Chip(
                          label: Text(
                            diet,
                            style: TextStyle(
                              fontSize: 12,
                              color: isVeg
                                  ? Colors.green.shade900
                                  : Colors.brown.shade900,
                            ),
                          ),
                          backgroundColor: isVeg
                              ? Colors.green.shade50
                              : Colors.orange.shade50,
                          visualDensity: VisualDensity.compact,
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      data['title'] ?? 'Surprise Bag',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 6),
                    Text('Pickup today: ${data['pickupWindow']}'),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              '₹${data['originalPrice']}',
                              style: const TextStyle(
                                decoration: TextDecoration.lineThrough,
                                color: Colors.grey,
                              ),
                            ),
                            Text(
                              '₹${data['rescuePrice']} / bag',
                              style: Theme.of(context)
                                  .textTheme
                                  .titleLarge
                                  ?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    color: const Color(0xFF1B5E20),
                                  ),
                            ),
                          ],
                        ),
                        FilledButton(
                          onPressed: () => _openQuantitySelector(doc),
                          child: Text('Reserve (${data['quantity']} left)'),
                        ),
                      ],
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

  Widget _buildMyPickupsList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('orders')
          .where('customerId', isEqualTo: widget.customerId)
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final docs = snapshot.data?.docs ?? [];
        if (docs.isEmpty) {
          return const Center(
            child: Text('You have not reserved any bags yet.'),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final data = docs[index].data() as Map<String, dynamic>;
            final isPickedUp = data['status'] == 'picked_up';
            final int qty = data['quantity'] ?? 1;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              color: isPickedUp ? Colors.grey.shade100 : Colors.green.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      data['storeName'] ?? 'Bakery',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    Text('${data['bagTitle']} × $qty'),
                    const SizedBox(height: 6),
                    Text('Pickup window: ${data['pickupWindow']}'),
                    Text(
                      'Pay at counter ($qty ${qty == 1 ? "bag" : "bags"}): ₹${data['rescuePrice']}',
                    ),
                    const Divider(height: 20),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          '4-Digit Pickup PIN:',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          isPickedUp
                              ? 'COMPLETED ✅'
                              : (data['pickupPin'] ?? '----'),
                          style:
                              Theme.of(context).textTheme.headlineSmall?.copyWith(
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 3,
                                    color: const Color(0xFF1B5E20),
                                  ),
                        ),
                      ],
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
}