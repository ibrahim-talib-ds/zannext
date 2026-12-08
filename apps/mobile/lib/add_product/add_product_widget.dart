

import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import '/auth/firebase_auth/auth_util.dart';
import '/repositories/user_repository.dart';
import '/backend/backend.dart';
import '/services/api_client.dart' as zannext_api;
import '/flutter_flow/flutter_flow_icon_button.dart';
import '/flutter_flow/flutter_flow_theme.dart';
import '/flutter_flow/flutter_flow_util.dart';
import '/flutter_flow/flutter_flow_widgets.dart';
import '/flutter_flow/upload_data.dart';
import 'dart:ui';
import '/index.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import 'add_product_model.dart';
import '/flutter_flow/upload_data.dart' show MediaSource;
import '/services/cloudinary_service.dart';
export 'add_product_model.dart';

/// 🎯 MASTER CATEGORY LIST — must match categorys_z exactly
const List<String> kMasterCategories = [
  'Men’s Wear',
  'Women’s Wear',
  'Kids’ Clothing',
  'Shorts Sporty',
  'Shorts Casual',
  'Underwear',
  'Socks',
  'Sneakers & Sports',
  'Formal Shoes',
  'Sandals & Slippers',
  'Heels & Wedge',
  'Computers & Laptops',
  'Smart Phone',
  'Audio & Sound',
  'Skincare',
  'Fragrances',
  'Hair Care',
  'Makeup',
  'Lighting',
  'Wall Art',
  'Furniture',
  'Bedding',
  'Fresh Produce',
  'Grains & Flour',
  'Beverages',
  'Snacks',
  'Wearables',
  'Mobile Accessories',
  'Smart Home',
  'Team Sports',
  'Gym & Fitness',
  'Outdoor',
  'Luxury Watches',
  'Digital Watches',
  'Wall Clocks',
  'Educational Toys',
  'Baby Gear',
  'Electronic Toys',
  'Supplements',
  'Medical Equipment',
  'Personal Hygiene',
  'Stationery',
  'Office Tech',
  'Organization',
  'Car Parts',
  'Interior Accessories',
  'Tires & Rims',
  'Kitchen',
  'Laundry',
  'Cooling',
  'Rings & Wedding',
  'Necklaces & Pendants',
  'Bracelets & Earrings',
  'Digital Cards',
  'Physical Gifts',
];

/// Read at build time — never hardcode your real key in source.
/// Run with:  flutter run --dart-define=IMGBB_KEY=your_actual_key

/// ZanNext — Add Product page
/// Seller flow: user has already picked Main Category + Subcategory.
/// This page collects product details, uploads photos to Cloudinary,
/// then writes the doc to Firestore.
class AddProductWidget extends StatefulWidget {
  const AddProductWidget({super.key});

  static String routeName = 'AddProduct';
  static String routePath = '/addProduct';

  @override
  State<AddProductWidget> createState() => _AddProductWidgetState();
}

class _AddProductWidgetState extends State<AddProductWidget> {
  late AddProductModel _model;

  final scaffoldKey = GlobalKey<ScaffoldState>();

  @override
  void initState() {
    super.initState();
    _model = createModel(context, () => AddProductModel());

    logFirebaseEvent('screen_view', parameters: {'screen_name': 'AddProduct'});

    _model.productNameController ??= TextEditingController();
    _model.productNameFocusNode ??= FocusNode();

    _model.productDescriptionController ??= TextEditingController();
    _model.productDescriptionFocusNode ??= FocusNode();

    _model.priceController ??= TextEditingController();
    _model.priceFocusNode ??= FocusNode();

    _model.stockController ??= TextEditingController(text: '1');
    _model.stockFocusNode ??= FocusNode();

    _model.colorController ??= TextEditingController();
    _model.colorFocusNode ??= FocusNode();

    _model.sizeController ??= TextEditingController();
    _model.sizeFocusNode ??= FocusNode();

    _model.materialController ??= TextEditingController();
    _model.materialFocusNode ??= FocusNode();

    _model.brandController ??= TextEditingController();
    _model.brandFocusNode ??= FocusNode();

    _model.locationController ??= TextEditingController();
    _model.locationFocusNode ??= FocusNode();

    _model.whatsappController ??= TextEditingController();
    _model.whatsappFocusNode ??= FocusNode();

    _model.callController ??= TextEditingController();
    _model.callFocusNode ??= FocusNode();

    // 🎯 Pre-fill seller's saved contact + location
    _loadSellerDefaults();

    WidgetsBinding.instance.addPostFrameCallback((_) => safeSetState(() {}));
  }

  /// Pre-fill seller location and contact details from the API profile.
  Future<void> _loadSellerDefaults() async {
    if (currentUserUid.isEmpty) return;
    try {
      final seller = await UserRepository.get(currentUserUid);
      if (!mounted) return;

      final savedLocation = [seller.district, seller.city]
          .whereType<String>()
          .map((value) => value.trim())
          .where((value) => value.isNotEmpty)
          .join(', ');
      final savedPhone = (seller.phoneNumber ?? '').trim();

      safeSetState(() {
        if (savedLocation.isNotEmpty && _model.locationController!.text.isEmpty) {
          _model.locationController!.text = savedLocation;
        }
        if (savedPhone.isNotEmpty && _model.whatsappController!.text.isEmpty) {
          _model.whatsappController!.text = savedPhone;
        }
        if (savedPhone.isNotEmpty && _model.callController!.text.isEmpty) {
          _model.callController!.text = savedPhone;
        }
      });
    } catch (_) {
      // Seller defaults are optional; the form remains editable if profile fetch fails.
    }
  }

  @override
  void dispose() {
    _model.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final subCategory = FFAppState().categories;

    return GestureDetector(
      onTap: () {
        FocusScope.of(context).unfocus();
        FocusManager.instance.primaryFocus?.unfocus();
      },
      child: Scaffold(
        key: scaffoldKey,
        backgroundColor: theme.primaryBackground,
        body: SafeArea(
          top: false,
          child: Column(
            children: [
              _buildHeader(context, subCategory),
              Expanded(
                child: Form(
                  key: _model.formKey,
                  autovalidateMode: AutovalidateMode.disabled,
                  child: SingleChildScrollView(
                    padding:
                        const EdgeInsetsDirectional.fromSTEB(0, 8, 0, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _sectionTitle(context, 'Photos'),
                        _buildPhotoSection(context),
                        const SizedBox(height: 22),

                        _sectionTitle(context, 'Product Details'),
                        _buildTextField(
                          context,
                          controller: _model.productNameController!,
                          focusNode: _model.productNameFocusNode!,
                          label: 'Product name',
                          hint: 'e.g. Mashuka ya laliya',
                          icon: Icons.shopping_bag_outlined,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Enter a product name'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          context,
                          controller: _model.productDescriptionController!,
                          focusNode: _model.productDescriptionFocusNode!,
                          label: 'Description',
                          hint: 'Describe your product in a few sentences',
                          icon: Icons.notes_rounded,
                          maxLines: 4,
                          validator: (v) => (v == null || v.trim().isEmpty)
                              ? 'Add a short description'
                              : null,
                        ),
                        const SizedBox(height: 14),
                        Row(
                          children: [
                            Expanded(
                              child: _buildTextField(
                                context,
                                controller: _model.priceController!,
                                focusNode: _model.priceFocusNode!,
                                label: 'Price (TZS)',
                                hint: '0',
                                icon: Icons.attach_money_rounded,
                                keyboardType:
                                    const TextInputType.numberWithOptions(
                                        decimal: true),
                                inputFormatters: [
                                  FilteringTextInputFormatter.allow(
                                      RegExp(r'[0-9.]')),
                                ],
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Required';
                                  }
                                  final n = double.tryParse(v.trim());
                                  if (n == null || n <= 0) {
                                    return 'Invalid price';
                                  }
                                  return null;
                                },
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildTextField(
                                context,
                                controller: _model.stockController!,
                                focusNode: _model.stockFocusNode!,
                                label: 'Stock',
                                hint: '1',
                                icon: Icons.inventory_2_outlined,
                                keyboardType: TextInputType.number,
                                inputFormatters: [
                                  FilteringTextInputFormatter.digitsOnly,
                                ],
                                validator: (v) {
                                  if (v == null || v.trim().isEmpty) {
                                    return 'Required';
                                  }
                                  final n = int.tryParse(v.trim());
                                  if (n == null || n < 1) {
                                    return 'Min 1';
                                  }
                                  return null;
                                },
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        _sectionTitle(context, 'Attributes (optional)'),
                        _buildTextField(
                          context,
                          controller: _model.colorController!,
                          focusNode: _model.colorFocusNode!,
                          label: 'Color',
                          hint: 'e.g. Black, Red, Multicolor',
                          icon: Icons.palette_outlined,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          context,
                          controller: _model.sizeController!,
                          focusNode: _model.sizeFocusNode!,
                          label: 'Size',
                          hint: 'e.g. S, M, L, XL',
                          icon: Icons.straighten_rounded,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          context,
                          controller: _model.materialController!,
                          focusNode: _model.materialFocusNode!,
                          label: 'Material',
                          hint: 'e.g. Cotton, Leather',
                          icon: Icons.layers_outlined,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          context,
                          controller: _model.brandController!,
                          focusNode: _model.brandFocusNode!,
                          label: 'Brand',
                          hint: 'e.g. Nike, Local',
                          icon: Icons.workspace_premium_outlined,
                        ),
                        const SizedBox(height: 22),

                        _sectionTitle(context, 'Condition & Gender'),
                        Row(
                          children: [
                            Expanded(
                              child: _buildDropdown(
                                context,
                                label: 'Condition',
                                value: _model.conditionValue,
                                items: const [
                                  'Brand New',
                                  'Like New',
                                  'Refurbished',
                                  'Used - Good',
                                  'Used - Fair',
                                ],
                                onChanged: (v) => safeSetState(
                                    () => _model.conditionValue = v),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: _buildDropdown(
                                context,
                                label: 'Gender',
                                value: _model.genderValue,
                                items: const [
                                  'Men',
                                  'Women',
                                  'Unisex',
                                  'Boys',
                                  'Girls',
                                  'Baby',
                                ],
                                onChanged: (v) => safeSetState(
                                    () => _model.genderValue = v),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 22),

                        _sectionTitle(context, 'Shipping'),
                        _buildDropdown(
                          context,
                          label: 'Delivery time',
                          value: _model.shippingDaysValue,
                          items: const [
                            'Same day',
                            'Next day',
                            '1-3 days',
                            '3-5 days',
                            '1 week',
                            '1-2 weeks',
                          ],
                          onChanged: (v) => safeSetState(
                              () => _model.shippingDaysValue = v),
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          context,
                          controller: _model.locationController!,
                          focusNode: _model.locationFocusNode!,
                          label: 'Location',
                          hint: 'City / Region',
                          icon: Icons.location_on_outlined,
                        ),
                        const SizedBox(height: 22),

                        _sectionTitle(context, 'Contact'),
                        _autoFillHint(context),
                        _buildTextField(
                          context,
                          controller: _model.whatsappController!,
                          focusNode: _model.whatsappFocusNode!,
                          label: 'WhatsApp number',
                          hint: '+255 ...',
                          icon: Icons.chat_outlined,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 14),
                        _buildTextField(
                          context,
                          controller: _model.callController!,
                          focusNode: _model.callFocusNode!,
                          label: 'Call number',
                          hint: '+255 ...',
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 22),

                        _sectionTitle(context, 'Visibility'),
                        _visibilityInfoCard(context),
                        const SizedBox(height: 28),

                        _buildPostButton(context, subCategory),
                        const SizedBox(height: 20),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================
  Widget _buildHeader(BuildContext context, String subCategory) {
    final theme = FlutterFlowTheme.of(context);
    final topPad = MediaQuery.of(context).padding.top;

    return Container(
      padding: EdgeInsetsDirectional.fromSTEB(0, topPad + 8, 0, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [theme.primary, const Color(0xFF053020)],
          stops: const [0, 1],
          begin: AlignmentDirectional(0, -1),
          end: AlignmentDirectional(0, 1),
        ),
        borderRadius: const BorderRadius.only(
          bottomLeft: Radius.circular(24),
          bottomRight: Radius.circular(24),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.12),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(8, 0, 16, 0),
        child: Row(
          children: [
            FlutterFlowIconButton(
              borderColor: Colors.transparent,
              borderRadius: 24,
              borderWidth: 1,
              buttonSize: 44,
              fillColor: Colors.white.withOpacity(0.15),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: Colors.white,
                size: 22,
              ),
              onPressed: () async {
                context.safePop();
              },
            ),
            const Spacer(),
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Add Product',
                  style: theme.titleLarge.override(
                    font: GoogleFonts.interTight(
                      fontWeight: FontWeight.w700,
                      fontStyle: theme.titleLarge.fontStyle,
                    ),
                    color: Colors.white,
                    fontSize: 18,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w700,
                    fontStyle: theme.titleLarge.fontStyle,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  valueOrDefault<String>(subCategory, 'No category'),
                  style: theme.bodySmall.override(
                    font: GoogleFonts.inter(
                      fontWeight: FontWeight.w400,
                      fontStyle: theme.bodySmall.fontStyle,
                    ),
                    color: Colors.white70,
                    fontSize: 11,
                    letterSpacing: 0.0,
                    fontWeight: FontWeight.w400,
                    fontStyle: theme.bodySmall.fontStyle,
                  ),
                ),
              ],
            ),
            const Spacer(),
            const SizedBox(width: 44),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================
  Widget _sectionTitle(BuildContext context, String text) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(20, 12, 20, 10),
      child: Row(
        children: [
          Container(
            width: 4,
            height: 16,
            decoration: BoxDecoration(
              color: theme.primary,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            text.toUpperCase(),
            style: theme.bodySmall.override(
              font: GoogleFonts.inter(
                fontWeight: FontWeight.w700,
                fontStyle: theme.bodySmall.fontStyle,
              ),
              color: theme.secondaryText,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w700,
              fontStyle: theme.bodySmall.fontStyle,
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // PHOTO PICKER + GRID
  // ============================================================
  Widget _buildPhotoSection(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    final photos = _model.uploadedPhotoUrls.take(10).toList();

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          GestureDetector(
            onTap: _pickPhotos,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(vertical: 18),
              decoration: BoxDecoration(
                color: theme.secondaryBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: theme.primary.withOpacity(0.3),
                  width: 1,
                  style: BorderStyle.solid,
                ),
              ),
              child: Column(
                children: [
                  Icon(
                    Icons.add_a_photo_outlined,
                    color: theme.primary,
                    size: 28,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    _model.isUploadingPhotos
                        ? 'Uploading…'
                        : 'Tap to add photos',
                    style: theme.bodyMedium.override(
                      font: GoogleFonts.inter(
                        fontWeight: FontWeight.w600,
                        fontStyle: theme.bodyMedium.fontStyle,
                      ),
                      color: theme.primaryText,
                      fontSize: 13,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w600,
                      fontStyle: theme.bodyMedium.fontStyle,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'First image is the cover · max 10',
                    style: theme.bodySmall.override(
                      font: GoogleFonts.inter(
                        fontWeight: FontWeight.w400,
                        fontStyle: theme.bodySmall.fontStyle,
                      ),
                      color: theme.secondaryText,
                      fontSize: 11,
                      letterSpacing: 0.0,
                      fontWeight: FontWeight.w400,
                      fontStyle: theme.bodySmall.fontStyle,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (photos.isNotEmpty) ...[
            const SizedBox(height: 12),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: EdgeInsets.zero,
              gridDelegate:
                  const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1,
              ),
              itemCount: photos.length,
              itemBuilder: (context, i) {
                final url = photos[i];
                return Stack(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Image.network(
                        url,
                        fit: BoxFit.cover,
                        width: double.infinity,
                        height: double.infinity,
                        errorBuilder: (_, __, ___) => Container(
                          color: theme.secondary,
                          child: Icon(
                            Icons.image_not_supported_outlined,
                            color: theme.secondaryText,
                          ),
                        ),
                      ),
                    ),
                    if (i == 0)
                      Positioned(
                        left: 4,
                        top: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFEDB40E),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'COVER',
                            style: TextStyle(
                              fontSize: 8,
                              fontWeight: FontWeight.w700,
                              color: Colors.black,
                            ),
                          ),
                        ),
                      ),
                    Positioned(
                      right: 4,
                      top: 4,
                      child: GestureDetector(
                        onTap: () {
                          safeSetState(() {
                            _model.removeFromGallery(url);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.all(3),
                          decoration: const BoxDecoration(
                            color: Colors.black54,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.close_rounded,
                            color: Colors.white,
                            size: 14,
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // PICK PHOTOS + UPLOAD TO IMGBB
  // ============================================================
  Future<void> _pickPhotos({bool fromCamera = false}) async {
    logFirebaseEvent('ADD_PRODUCT_pick_photos');
    try {
      final selectedMedia = await selectMedia(
        maxWidth: 1280,           // smaller = faster
        maxHeight: 1280,
        imageQuality: 65,         // strong compression
        mediaSource: fromCamera
            ? MediaSource.camera
            : MediaSource.photoGallery,
        multiImage: !fromCamera,  // camera = 1 photo, gallery = many
      );

      if (selectedMedia == null || selectedMedia.isEmpty) return;

      print('📸 Picked ${selectedMedia.length} photo(s)');
      for (final m in selectedMedia) {
        print('   → path: ${m.storagePath}');
        print('   → bytes: ${m.bytes.length} bytes');
        print('   → filename: ${m.storagePath.split('/').last}');
      }

      safeSetState(() {
        _model.isUploadingPhotos = true;
        _model.uploadProgress = 0;
        _model.uploadTotal = selectedMedia.length;
        _model.uploadDone = 0;
      });

      // ⚡ PARALLEL upload — all photos at once, not one by one
      final futures = <Future<String?>>[];
      for (final media in selectedMedia) {
        final bytes = media.bytes;
        print('🔍 Processing: ${media.storagePath} — bytes: ${bytes.length}');
        if (bytes.isEmpty) {
          print('   ❌ Skipping — bytes null or empty');
          continue;
        }
        futures.add(_uploadToCloudinary(
          bytes,
          media.storagePath.split('/').last,
          onDone: () {
            if (!mounted) return;
            safeSetState(() {
              _model.uploadDone = _model.uploadDone + 1;
              _model.uploadProgress =
                  _model.uploadDone / _model.uploadTotal;
            });
          },
        ));
      }

      final results = await Future.wait(futures);
      print('📤 Upload results: $results');
      final urls = results.whereType<String>().toList();
      print('✅ Successful URLs: $urls');

      safeSetState(() {
        _model.isUploadingPhotos = false;
        _model.uploadProgress = 0;
        // ⚡ APPEND — don't overwrite existing photos
        _model.uploadedPhotoUrls = [
          ..._model.uploadedPhotoUrls,
          ...urls,
        ];
      });

      if (urls.isEmpty) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Upload failed. Check your internet and try again.'),
          ),
        );
      }
    } catch (e) {
      if (!mounted) return;
      safeSetState(() => _model.isUploadingPhotos = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
    }
  }

  // ============================================================
  // Cloudinary upload — returns the secure URL of the uploaded image
  // ============================================================
  Future<String?> _uploadToCloudinary(
    Uint8List bytes,
    String filename, {
    void Function()? onDone,
  }) async {
    final url = await CloudinaryService.upload(bytes, filename: filename);
    onDone?.call();
    return url;
  }

  // ============================================================
  // AUTO-FILL HINT
  // ============================================================
  Widget _autoFillHint(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: theme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: theme.primary.withOpacity(0.25)),
        ),
        child: Row(
          children: [
            Icon(Icons.auto_awesome_rounded,
                color: theme.primary, size: 16),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'We saved your details from last time — edit if needed.',
                style: theme.bodySmall.override(
                  font: GoogleFonts.inter(
                    fontWeight: FontWeight.w500,
                    fontStyle: theme.bodySmall.fontStyle,
                  ),
                  color: theme.primary,
                  fontSize: 11.5,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w500,
                  fontStyle: theme.bodySmall.fontStyle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TEXT FIELD
  // ============================================================
  Widget _buildTextField(
    BuildContext context, {
    required TextEditingController controller,
    required FocusNode focusNode,
    required String label,
    required String hint,
    required IconData icon,
    TextInputType? keyboardType,
    List<TextInputFormatter>? inputFormatters,
    int maxLines = 1,
    String? Function(String?)? validator,
  }) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
      child: TextFormField(
        controller: controller,
        focusNode: focusNode,
        keyboardType: keyboardType,
        inputFormatters: inputFormatters,
        maxLines: maxLines,
        validator: validator,
        style: theme.bodyMedium.override(
          font: GoogleFonts.inter(
            fontWeight: FontWeight.w500,
            fontStyle: theme.bodyMedium.fontStyle,
          ),
          color: theme.primaryText,
          fontSize: 14,
          letterSpacing: 0.0,
          fontWeight: FontWeight.w500,
          fontStyle: theme.bodyMedium.fontStyle,
        ),
        cursorColor: theme.primary,
        decoration: InputDecoration(
          isDense: true,
          labelText: label,
          hintText: hint,
          hintStyle: theme.bodyMedium.override(
            font: GoogleFonts.inter(
              fontWeight: FontWeight.w400,
              fontStyle: theme.bodyMedium.fontStyle,
            ),
            color: theme.secondaryText,
            fontSize: 14,
            letterSpacing: 0.0,
            fontWeight: FontWeight.w400,
            fontStyle: theme.bodyMedium.fontStyle,
          ),
          labelStyle: theme.bodySmall.override(
            font: GoogleFonts.inter(
              fontWeight: FontWeight.w500,
              fontStyle: theme.bodySmall.fontStyle,
            ),
            color: theme.secondaryText,
            fontSize: 12,
            letterSpacing: 0.0,
            fontWeight: FontWeight.w500,
            fontStyle: theme.bodySmall.fontStyle,
          ),
          prefixIcon: Icon(icon, color: theme.secondaryText, size: 20),
          filled: true,
          fillColor: theme.secondaryBackground,
          contentPadding: const EdgeInsetsDirectional.fromSTEB(12, 16, 12, 16),
          enabledBorder: OutlineInputBorder(
            borderSide: BorderSide(color: theme.alternate, width: 1),
            borderRadius: BorderRadius.circular(12),
          ),
          focusedBorder: OutlineInputBorder(
            borderSide: BorderSide(color: theme.primary, width: 1.5),
            borderRadius: BorderRadius.circular(12),
          ),
          errorBorder: OutlineInputBorder(
            borderSide: BorderSide(color: theme.error, width: 1),
            borderRadius: BorderRadius.circular(12),
          ),
          focusedErrorBorder: OutlineInputBorder(
            borderSide: BorderSide(color: theme.error, width: 1.5),
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // DROPDOWN
  // ============================================================
  Widget _buildDropdown(
    BuildContext context, {
    required String label,
    required String? value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
  }) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
      child: Container(
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.alternate, width: 1),
        ),
        padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 8, 4),
        child: DropdownButtonHideUnderline(
          child: DropdownButton<String>(
            value: value,
            isExpanded: true,
            hint: Text(
              label,
              style: theme.bodyMedium.override(
                font: GoogleFonts.inter(
                  fontWeight: FontWeight.w500,
                  fontStyle: theme.bodyMedium.fontStyle,
                ),
                color: theme.secondaryText,
                fontSize: 14,
                letterSpacing: 0.0,
                fontWeight: FontWeight.w500,
                fontStyle: theme.bodyMedium.fontStyle,
              ),
            ),
            dropdownColor: theme.secondaryBackground,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: theme.secondaryText,
              size: 22,
            ),
            items: items
                .map(
                  (v) => DropdownMenuItem<String>(
                    value: v,
                    child: Text(
                      v,
                      style: theme.bodyMedium.override(
                        font: GoogleFonts.inter(
                          fontWeight: FontWeight.w500,
                          fontStyle: theme.bodyMedium.fontStyle,
                        ),
                        color: theme.primaryText,
                        fontSize: 14,
                        letterSpacing: 0.0,
                        fontWeight: FontWeight.w500,
                        fontStyle: theme.bodyMedium.fontStyle,
                      ),
                    ),
                  ),
                )
                .toList(),
            onChanged: onChanged,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // VISIBILITY INFO CARD
  // ============================================================
  Widget _visibilityInfoCard(BuildContext context) {
    final theme = FlutterFlowTheme.of(context);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: theme.primary.withOpacity(0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.primary.withOpacity(0.25)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome_rounded,
                    color: theme.primary, size: 18),
                const SizedBox(width: 8),
                Text(
                  'Automatically managed',
                  style: theme.bodyMedium.override(
                    font: GoogleFonts.inter(
                      fontWeight: FontWeight.w700,
                      fontStyle: theme.bodyMedium.fontStyle,
                    ),
                    color: theme.primary,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Your product goes live instantly in the Full Catalog. '
              'It will appear in Trending and New Arrivals automatically '
              'based on real buyer activity — so buyers know it\'s real.',
              style: theme.bodySmall.override(
                font: GoogleFonts.inter(
                  fontWeight: FontWeight.w400,
                  fontStyle: theme.bodySmall.fontStyle,
                ),
                color: theme.secondaryText,
                fontSize: 11.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // SWITCH ROW
  // ============================================================
  Widget _buildSwitchRow(
    BuildContext context, {
    required IconData icon,
    required Color iconColor,
    required String label,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 6, 16, 6),
      child: Container(
        padding: const EdgeInsetsDirectional.fromSTEB(14, 4, 6, 4),
        decoration: BoxDecoration(
          color: theme.secondaryBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: theme.alternate, width: 1),
        ),
        child: Row(
          children: [
            Icon(icon, color: iconColor, size: 20),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: theme.bodyMedium.override(
                  font: GoogleFonts.inter(
                    fontWeight: FontWeight.w600,
                    fontStyle: theme.bodyMedium.fontStyle,
                  ),
                  color: theme.primaryText,
                  fontSize: 14,
                  letterSpacing: 0.0,
                  fontWeight: FontWeight.w600,
                  fontStyle: theme.bodyMedium.fontStyle,
                ),
              ),
            ),
            Switch.adaptive(
              value: value,
              onChanged: onChanged,
              activeColor: theme.primaryBackground,
              activeTrackColor: theme.primary,
              inactiveTrackColor: theme.alternate,
              inactiveThumbColor: theme.secondaryBackground,
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // POST BUTTON
  // ============================================================
  Widget _buildPostButton(BuildContext context, String subCategory) {
    final theme = FlutterFlowTheme.of(context);

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
      child: FFButtonWidget(
        onPressed: () => _submit(subCategory),
        text: 'Post Product',
        icon: const Icon(Icons.rocket_launch_rounded, size: 20),
        options: FFButtonOptions(
          width: double.infinity,
          height: 52,
          padding: const EdgeInsetsDirectional.fromSTEB(16, 0, 16, 0),
          iconAlignment: IconAlignment.end,
          color: theme.primary,
          textStyle: theme.titleSmall.override(
            font: GoogleFonts.interTight(
              fontWeight: FontWeight.w700,
              fontStyle: theme.titleSmall.fontStyle,
            ),
            color: Colors.white,
            fontSize: 16,
            letterSpacing: 0.0,
            fontWeight: FontWeight.w700,
            fontStyle: theme.titleSmall.fontStyle,
          ),
          elevation: 0,
          borderRadius: BorderRadius.circular(14),
        ),
      ),
    );
  }

  // ============================================================
  // SUBMIT
  // ============================================================
  Future<void> _submit(String subCategory) async {
    if (_model.formKey.currentState == null ||
        !_model.formKey.currentState!.validate()) {
      return;
    }

    // ── Pre-flight: name + price (backend enforces these too) ──
    final name = _model.productNameController!.text.trim();
    if (name.length < 2) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Product name is required — scroll up and fill the name field'),
          backgroundColor: Color(0xFFDC0F0F),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final price = double.tryParse(_model.priceController!.text.trim());
    if (price == null || price <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Enter a valid price (greater than 0)'),
          backgroundColor: Color(0xFFDC0F0F),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    if (_model.uploadedPhotoUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Add at least 1 photo')),
      );
      return;
    }

    if (currentUserUid.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('You must be signed in')),
      );
      return;
    }

    safeSetState(() => _model.isSubmitting = true);

    try {
      final stock = int.tryParse(_model.stockController!.text.trim()) ?? 1;

      // Postgres (fix35): POST /products — seller = authenticated user.
      final resp = await zannext_api.ApiClient.post('/products', body: {
        'name': name,
        'price': price,
        'description': _model.productDescriptionController!.text.trim(),
        'category': subCategory,
        'main_category': _extractMainCategory(subCategory),
        'brand': _model.brandController!.text.trim(),
        'condition': _model.conditionValue ?? '',
        'gender': _model.genderValue ?? '',
        'materials': _splitCsv(_model.materialController!.text),
        'available_colors': _splitCsv(_model.colorController!.text),
        'available_alphasize': _splitCsv(_model.sizeController!.text),
        'stock': stock,
        'shipping_days': _model.shippingDaysValue ?? '',
        'images': _model.uploadedPhotoUrls,
        'location': _model.locationController!.text.trim(),
        'seller_whatsapp': _model.whatsappController!.text.trim(),
        'seller_number': _model.callController!.text.trim(),
      });

      if (!mounted) return;
      safeSetState(() => _model.isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Product posted! Pending admin approval.'),
          backgroundColor: Color(0xFF1B7A4E),
          behavior: SnackBarBehavior.floating,
        ),
      );

      await Future.delayed(const Duration(milliseconds: 400));
      if (!mounted) return;
      context.safePop();
    } catch (e) {
      if (!mounted) return;
      safeSetState(() => _model.isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not post product: $e'),
          backgroundColor: const Color(0xFFDC0F0F),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ============================================================
  // HELPERS
  // ============================================================
  List<String> _splitCsv(String text) {
    return text
        .split(',')
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
  }

  String _extractMainCategory(String sub) {
    if (sub.isEmpty) return '';
    return sub;
  }

  FlutterFlowTheme themeOf(BuildContext context) =>
      FlutterFlowTheme.of(context);
}