import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

const List<String> kGalleryPhotoCategories = ['Shop', 'Food', 'Menu'];

/// Opens the Cafe Profile & Multi-Photo Gallery (Shop, Food, Menu) for Customers.
void showModernCafeProfileSheet(
  BuildContext context, {
  required String storeId,
  required String fallbackName,
  required String fallbackArea,
  String fallbackAbout = '',
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) {
      return DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.85,
        minChildSize: 0.55,
        maxChildSize: 0.95,
        builder: (ctx, scrollController) {
          return _CafeProfileContent(
            storeId: storeId,
            fallbackName: fallbackName,
            fallbackArea: fallbackArea,
            fallbackAbout: fallbackAbout,
            scrollController: scrollController,
          );
        },
      );
    },
  );
}

class _CafeProfileContent extends StatefulWidget {
  final String storeId;
  final String fallbackName;
  final String fallbackArea;
  final String fallbackAbout;
  final ScrollController scrollController;

  const _CafeProfileContent({
    required this.storeId,
    required this.fallbackName,
    required this.fallbackArea,
    required this.fallbackAbout,
    required this.scrollController,
  });

  @override
  State<_CafeProfileContent> createState() => _CafeProfileContentState();
}

class _CafeProfileContentState extends State<_CafeProfileContent> {
  String _selectedGalleryFilter = 'All';

  void _openFullScreenPhoto({
    required Uint8List bytes,
    required String category,
    required String caption,
  }) {
    showDialog(
      context: context,
      builder: (dlgCtx) => Dialog(
        backgroundColor: Colors.black,
        insetPadding: const EdgeInsets.all(14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppBar(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              title: Text(
                caption.isNotEmpty
                    ? '$category \u2022 $caption'
                    : '$category Photo',
                style: const TextStyle(fontSize: 15),
              ),
              leading: IconButton(
                icon: const Icon(Icons.close),
                onPressed: () => Navigator.pop(dlgCtx),
              ),
            ),
            Flexible(
              child: InteractiveViewer(
                child: Image.memory(
                  bytes,
                  fit: BoxFit.contain,
                ),
              ),
            ),
            const SizedBox(height: 12),
          ],
        ),
      ),
    );
  }

  Widget _buildProfileListView({
    required String name,
    required String area,
    required String landmark,
    required String about,
    required double rating,
    required int ratingCount,
    required String cleanStoreId,
  }) {
    return ListView(
      controller: widget.scrollController,
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
      children: [
        Center(
          child: Container(
            width: 42,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(10),
            ),
          ),
        ),

        // Header
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const CircleAvatar(
              radius: 26,
              backgroundColor: Color(0xFFE8F5E9),
              child: Icon(
                Icons.storefront_rounded,
                color: Color(0xFF1B5E20),
                size: 28,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    name,
                    style: const TextStyle(
                      fontFamily: 'Georgia',
                      fontSize: 21,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF5D1049),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    landmark.isNotEmpty
                        ? '$landmark, $area (Moodbidri)'
                        : '$area, Moodbidri',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0xFF2E7D32),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    (ratingCount == 0 ? 5.0 : rating).toStringAsFixed(1),
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(width: 3),
                  const Icon(Icons.star, size: 15, color: Color(0xFFFFD54F)),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // About Section
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF6FAF7),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFFC8E6C9)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'ABOUT THE CAFE',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.7,
                  color: Color(0xFF1B5E20),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                about.trim().isNotEmpty
                    ? about.trim()
                    : 'Serving freshly prepared snacks, bakery items, and meals in $area.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.4,
                  color: Colors.grey.shade800,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),

        // Multi-Photo Gallery Section (Shop, Food & Menu)
        const Text(
          'Shop, Food & Menu Photos',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: Color(0xFF1A1A1A),
          ),
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: ['All', ...kGalleryPhotoCategories].map((filter) {
            return ChoiceChip(
              label: Text(filter),
              selected: _selectedGalleryFilter == filter,
              onSelected: (_) =>
                  setState(() => _selectedGalleryFilter = filter),
            );
          }).toList(),
        ),
        const SizedBox(height: 12),

        if (cleanStoreId.isEmpty)
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Text(
              'No shop, food, or menu photos uploaded by $name yet.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade700),
            ),
          )
        else
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('users')
                .doc(cleanStoreId)
                .collection('gallery')
                .snapshots(),
            builder: (context, gallerySnap) {
              if (gallerySnap.connectionState == ConnectionState.waiting &&
                  !gallerySnap.hasData) {
                return const Padding(
                  padding: EdgeInsets.all(20),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              final allPhotos = [...(gallerySnap.data?.docs ?? [])];
              allPhotos.sort((a, b) {
                final aMs =
                    ((a.data() as Map<String, dynamic>)['createdAtMillis'] ??
                            0) as int;
                final bMs =
                    ((b.data() as Map<String, dynamic>)['createdAtMillis'] ??
                            0) as int;
                return bMs.compareTo(aMs);
              });

              final filtered = allPhotos.where((doc) {
                if (_selectedGalleryFilter == 'All') return true;
                final data = doc.data() as Map<String, dynamic>;
                return (data['category'] ?? 'Shop') == _selectedGalleryFilter;
              }).toList();

              if (filtered.isEmpty) {
                return Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.grey.shade100,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.grey.shade300),
                  ),
                  child: Text(
                    _selectedGalleryFilter == 'All'
                        ? 'No shop, food, or menu photos uploaded by $name yet.'
                        : 'No $_selectedGalleryFilter photos uploaded yet.',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                );
              }

              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: filtered.length,
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 10,
                  childAspectRatio: 0.92,
                ),
                itemBuilder: (context, index) {
                  final data = filtered[index].data() as Map<String, dynamic>;
                  final String base64Str =
                      (data['photoBase64'] ?? '').toString();
                  final String category =
                      (data['category'] ?? 'Shop').toString();
                  final String caption = (data['caption'] ?? '').toString();

                  Uint8List? bytes;
                  try {
                    if (base64Str.isNotEmpty) {
                      bytes = base64Decode(base64Str);
                    }
                  } catch (_) {}

                  Color tagColor = const Color(0xFF1B5E20);
                  if (category == 'Food') tagColor = const Color(0xFFE65100);
                  if (category == 'Menu') tagColor = const Color(0xFF1565C0);

                  return GestureDetector(
                    onTap: bytes == null
                        ? null
                        : () => _openFullScreenPhoto(
                              bytes: bytes!,
                              category: category,
                              caption: caption,
                            ),
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.grey.shade300),
                        color: Colors.white,
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                bytes != null
                                    ? Image.memory(
                                        bytes,
                                        fit: BoxFit.cover,
                                      )
                                    : const Center(
                                        child: Icon(Icons.image_not_supported),
                                      ),
                                Positioned(
                                  top: 6,
                                  left: 6,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 8,
                                      vertical: 3,
                                    ),
                                    decoration: BoxDecoration(
                                      color: tagColor,
                                      borderRadius: BorderRadius.circular(6),
                                    ),
                                    child: Text(
                                      category.toUpperCase(),
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 9.5,
                                        fontWeight: FontWeight.w900,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (caption.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 6,
                              ),
                              child: Text(
                                caption,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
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
          ),
        const SizedBox(height: 20),

        // Customer Reviews Section
        const Text(
          'Customer Reviews',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 8),
        if (cleanStoreId.isEmpty)
          Text(
            'No customer reviews yet.',
            style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
          )
        else
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance
                .collection('orders')
                .where('storeId', isEqualTo: cleanStoreId)
                .snapshots(),
            builder: (context, revSnap) {
              final reviewedDocs = (revSnap.data?.docs ?? []).where((d) {
                final data = d.data() as Map<String, dynamic>;
                return data['customerRating'] != null;
              }).toList();

              if (reviewedDocs.isEmpty) {
                return Text(
                  'No customer reviews yet.',
                  style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                );
              }

              return Column(
                children: reviewedDocs.take(5).map((doc) {
                  final rData = doc.data() as Map<String, dynamic>;
                  final int stars = (rData['customerRating'] as num).toInt();
                  final String feedback =
                      (rData['customerFeedback'] ?? '').toString();
                  final String custName =
                      (rData['customerName'] ?? 'Customer').toString();

                  return Card(
                    margin: const EdgeInsets.only(bottom: 8),
                    color: const Color(0xFFF9FBF9),
                    child: ListTile(
                      dense: true,
                      title: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            custName,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Row(
                            children: List.generate(
                              5,
                              (i) => Icon(
                                i < stars ? Icons.star : Icons.star_border,
                                size: 14,
                                color: Colors.amber.shade700,
                              ),
                            ),
                          ),
                        ],
                      ),
                      subtitle: feedback.isNotEmpty ? Text(feedback) : null,
                    ),
                  );
                }).toList(),
              );
            },
          ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final String cleanStoreId = widget.storeId.trim();
    if (cleanStoreId.isEmpty) {
      return _buildProfileListView(
        name: widget.fallbackName,
        area: widget.fallbackArea,
        landmark: '',
        about: widget.fallbackAbout,
        rating: 5.0,
        ratingCount: 0,
        cleanStoreId: '',
      );
    }

    return StreamBuilder<DocumentSnapshot>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .doc(cleanStoreId)
          .snapshots(),
      builder: (context, userSnap) {
        final userData = userSnap.data?.data() as Map<String, dynamic>?;
        final String name =
            (userData?['name'] ?? widget.fallbackName).toString();
        final String area =
            (userData?['area'] ?? widget.fallbackArea).toString();
        final String landmark = (userData?['landmark'] ?? '').toString();
        final String about =
            (userData?['about'] ?? widget.fallbackAbout).toString();
        final double rating = (userData?['rating'] ?? 5.0).toDouble();
        final int ratingCount = (userData?['ratingCount'] ?? 0) as int;

        return _buildProfileListView(
          name: name,
          area: area,
          landmark: landmark,
          about: about,
          rating: rating,
          ratingCount: ratingCount,
          cleanStoreId: cleanStoreId,
        );
      },
    );
  }
}

/// Opens the Cafe Owner editor to update About text AND add/delete multiple
/// photos of their Shop, Food items, and Menu cards.
void openManageCafeAboutAndPhotosSheet(
  BuildContext context, {
  required String storeId,
  required String currentAbout,
}) {
  final String cleanStoreId = storeId.trim();
  final aboutCtrl = TextEditingController(text: currentAbout);
  final captionCtrl = TextEditingController();
  String selectedPhotoCategory = 'Shop';
  bool isUploading = false;
  bool isSavingAbout = false;
  bool loadedLatestAbout = false;
  String? statusMessage;
  bool statusIsError = false;

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    backgroundColor: Colors.white,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
    ),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setSheetState) {
        if (!loadedLatestAbout && cleanStoreId.isNotEmpty) {
          loadedLatestAbout = true;
          FirebaseFirestore.instance
              .collection('users')
              .doc(cleanStoreId)
              .get()
              .then((doc) {
            final latestAbout = (doc.data()?['about'] ?? '').toString();
            if (latestAbout.isNotEmpty &&
                aboutCtrl.text.trim() != latestAbout.trim() &&
                ctx.mounted) {
              aboutCtrl.text = latestAbout;
            }
          }).catchError((_) {});
        }

        Future<void> saveAboutDescription() async {
          if (cleanStoreId.isEmpty) {
            setSheetState(() {
              statusIsError = true;
              statusMessage = 'Store ID missing. Please sign out and sign in.';
            });
            return;
          }
          setSheetState(() {
            isSavingAbout = true;
            statusMessage = null;
          });
          try {
            await FirebaseFirestore.instance
                .collection('users')
                .doc(cleanStoreId)
                .set(
                  {'about': aboutCtrl.text.trim()},
                  SetOptions(merge: true),
                );
            if (ctx.mounted) {
              setSheetState(() {
                statusIsError = false;
                statusMessage = 'Cafe About description saved!';
              });
            }
          } catch (e) {
            if (ctx.mounted) {
              setSheetState(() {
                statusIsError = true;
                statusMessage = 'Could not save About: $e';
              });
            }
          } finally {
            if (ctx.mounted) setSheetState(() => isSavingAbout = false);
          }
        }

        Future<void> pickAndUploadGalleryPhoto(ImageSource source) async {
          if (cleanStoreId.isEmpty) {
            setSheetState(() {
              statusIsError = true;
              statusMessage = 'Store ID missing. Please sign out and sign in.';
            });
            return;
          }
          setSheetState(() {
            isUploading = true;
            statusMessage = null;
          });
          try {
            final picker = ImagePicker();
            final ImageSource effectiveSource =
                kIsWeb ? ImageSource.gallery : source;
            final picked = await picker.pickImage(
              source: effectiveSource,
              maxWidth: 600,
              maxHeight: 600,
              imageQuality: 55,
              requestFullMetadata: false,
            );
            if (picked == null) return;

            final bytes = await picked.readAsBytes();
            // Keep raw bytes under 700 KB so Base64 stays under Firestore's 1 MB limit
            if (bytes.length > 700000) {
              if (ctx.mounted) {
                setSheetState(() {
                  statusIsError = true;
                  statusMessage =
                      'Photo is too large (${(bytes.length / 1024).round()} KB). Please pick an image under 700 KB.';
                });
              }
              return;
            }

            await FirebaseFirestore.instance
                .collection('users')
                .doc(cleanStoreId)
                .collection('gallery')
                .add({
              'category': selectedPhotoCategory,
              'caption': captionCtrl.text.trim(),
              'photoBase64': base64Encode(bytes),
              'createdAtMillis': DateTime.now().millisecondsSinceEpoch,
              'createdAt': FieldValue.serverTimestamp(),
            });

            captionCtrl.clear();
            if (ctx.mounted) {
              setSheetState(() {
                statusIsError = false;
                statusMessage =
                    'Added $selectedPhotoCategory photo! Customers can see it now.';
              });
            }
          } on PlatformException catch (e) {
            if (ctx.mounted) {
              setSheetState(() {
                statusIsError = true;
                statusMessage =
                    'Permission or picker error (${e.code}): Allow Camera/Photos permission in settings.';
              });
            }
          } on MissingPluginException {
            if (ctx.mounted) {
              setSheetState(() {
                statusIsError = true;
                statusMessage =
                    'Rebuild the app once to activate gallery & camera upload.';
              });
            }
          } catch (e) {
            if (ctx.mounted) {
              setSheetState(() {
                statusIsError = true;
                statusMessage = 'Upload failed: $e';
              });
            }
          } finally {
            if (ctx.mounted) setSheetState(() => isUploading = false);
          }
        }

        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.88,
          minChildSize: 0.60,
          maxChildSize: 0.95,
          builder: (ctx, scrollCtrl) => ListView(
            controller: scrollCtrl,
            padding: EdgeInsets.fromLTRB(
              20,
              16,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            children: [
              const Text(
                'Edit Cafe About & Photo Gallery',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
              ),
              const SizedBox(height: 14),
              if (statusMessage != null) ...[
                Container(
                  padding: const EdgeInsets.all(10),
                  margin: const EdgeInsets.only(bottom: 12),
                  decoration: BoxDecoration(
                    color: statusIsError
                        ? Colors.red.shade50
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: statusIsError
                          ? Colors.red.shade300
                          : Colors.green.shade400,
                    ),
                  ),
                  child: Text(
                    statusMessage!,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: statusIsError
                          ? Colors.red.shade900
                          : Colors.green.shade900,
                    ),
                  ),
                ),
              ],
              TextField(
                controller: aboutCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'About Your Cafe / Specialty',
                  hintText:
                      'e.g., Famous for hot evening samosas, puffs & fresh cakes',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: isSavingAbout ? null : saveAboutDescription,
                  icon: isSavingAbout
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(
                    isSavingAbout ? 'Saving...' : 'Save About Description',
                  ),
                ),
              ),
              const Divider(height: 28),
              const Text(
                'Add Photos of Your Shop, Food & Menu',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(
                    value: 'Shop',
                    label: Text('Shop'),
                    icon: Icon(Icons.storefront, size: 17),
                  ),
                  ButtonSegment(
                    value: 'Food',
                    label: Text('Food'),
                    icon: Icon(Icons.fastfood, size: 17),
                  ),
                  ButtonSegment(
                    value: 'Menu',
                    label: Text('Menu'),
                    icon: Icon(Icons.menu_book, size: 17),
                  ),
                ],
                selected: {selectedPhotoCategory},
                onSelectionChanged: (val) =>
                    setSheetState(() => selectedPhotoCategory = val.first),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: captionCtrl,
                decoration: InputDecoration(
                  labelText: 'Photo Caption (Optional)',
                  hintText: selectedPhotoCategory == 'Food'
                      ? 'e.g., Hot Crispy Samosa'
                      : (selectedPhotoCategory == 'Menu'
                          ? 'e.g., Evening Snacks Menu'
                          : 'e.g., Main Road Storefront'),
                  border: const OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 46,
                      child: FilledButton.tonalIcon(
                        onPressed: isUploading
                            ? null
                            : () =>
                                pickAndUploadGalleryPhoto(ImageSource.gallery),
                        icon: isUploading
                            ? const SizedBox(
                                width: 18,
                                height: 18,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            : const Icon(Icons.photo_library),
                        label: Text(
                          isUploading ? 'Uploading...' : 'Gallery',
                        ),
                      ),
                    ),
                  ),
                  if (!kIsWeb) ...[
                    const SizedBox(width: 10),
                    Expanded(
                      child: SizedBox(
                        height: 46,
                        child: FilledButton.tonalIcon(
                          onPressed: isUploading
                              ? null
                              : () =>
                                  pickAndUploadGalleryPhoto(ImageSource.camera),
                          icon: const Icon(Icons.camera_alt),
                          label: const Text('Camera'),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
              const Text(
                'Uploaded Gallery Photos (Visible to Customers):',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
              const SizedBox(height: 8),
              if (cleanStoreId.isEmpty)
                Text(
                  'Sign in as a store owner to view gallery photos.',
                  style: TextStyle(color: Colors.grey.shade600),
                )
              else
                StreamBuilder<QuerySnapshot>(
                  stream: FirebaseFirestore.instance
                      .collection('users')
                      .doc(cleanStoreId)
                      .collection('gallery')
                      .snapshots(),
                  builder: (context, snap) {
                    final docs = [...(snap.data?.docs ?? [])];
                    docs.sort((a, b) {
                      final aMs = ((a.data()
                              as Map<String, dynamic>)['createdAtMillis'] ??
                          0) as int;
                      final bMs = ((b.data()
                              as Map<String, dynamic>)['createdAtMillis'] ??
                          0) as int;
                      return bMs.compareTo(aMs);
                    });

                    if (docs.isEmpty) {
                      return Text(
                        'No photos uploaded yet. Upload your Shop, Food, and Menu photos above!',
                        style: TextStyle(color: Colors.grey.shade600),
                      );
                    }

                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      itemCount: docs.length,
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 0.95,
                      ),
                      itemBuilder: (context, idx) {
                        final doc = docs[idx];
                        final data = doc.data() as Map<String, dynamic>;
                        final String cat =
                            (data['category'] ?? 'Shop').toString();
                        final String cap = (data['caption'] ?? '').toString();
                        final String b64 =
                            (data['photoBase64'] ?? '').toString();

                        Uint8List? bytes;
                        try {
                          if (b64.isNotEmpty) bytes = base64Decode(b64);
                        } catch (_) {}

                        return Card(
                          clipBehavior: Clip.antiAlias,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              if (bytes != null)
                                Image.memory(bytes, fit: BoxFit.cover),
                              Positioned(
                                top: 6,
                                left: 6,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7,
                                    vertical: 3,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.72),
                                    borderRadius: BorderRadius.circular(6),
                                  ),
                                  child: Text(
                                    cap.isNotEmpty ? '$cat \u2022 $cap' : cat,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ),
                              Positioned(
                                top: 4,
                                right: 4,
                                child: CircleAvatar(
                                  radius: 15,
                                  backgroundColor: Colors.red.shade700,
                                  child: IconButton(
                                    padding: EdgeInsets.zero,
                                    icon: const Icon(
                                      Icons.delete,
                                      size: 16,
                                      color: Colors.white,
                                    ),
                                    onPressed: () => doc.reference.delete(),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    );
                  },
                ),
            ],
          ),
        );
      },
    ),
  );
}