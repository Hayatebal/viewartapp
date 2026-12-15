import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import '../../models/art_material_model.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';

class AddArtMaterialScreen extends StatefulWidget {
  final ArtMaterialModel? material; // non-null when editing
  const AddArtMaterialScreen({super.key, this.material});

  @override
  State<AddArtMaterialScreen> createState() => _AddArtMaterialScreenState();
}

class _AddArtMaterialScreenState extends State<AddArtMaterialScreen> {
  final _form = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _descCtrl = TextEditingController();
  final _priceCtrl = TextEditingController();
  final _stockCtrl = TextEditingController();
  final _brandCtrl = TextEditingController();
  final _skuCtrl = TextEditingController();

  String _category = AppConstants.materialCategories.first;
  final List<File> _newImages = [];
  final List<String> _existingUrls = [];
  bool _saving = false;
  bool _isAvailable = true;

  bool get _isEditing => widget.material != null;

  @override
  void initState() {
    super.initState();
    if (_isEditing) {
      final m = widget.material!;
      _nameCtrl.text = m.name;
      _descCtrl.text = m.description;
      _priceCtrl.text = m.price.toString();
      _stockCtrl.text = m.stockQuantity.toString();
      _brandCtrl.text = m.brand;
      _skuCtrl.text = m.sku ?? '';
      _category = m.category;
      _isAvailable = m.isAvailable;
      _existingUrls.addAll(m.imageUrls);
    }
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _descCtrl.dispose();
    _priceCtrl.dispose();
    _stockCtrl.dispose();
    _brandCtrl.dispose();
    _skuCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picker = ImagePicker();
    final picked = await picker.pickMultiImage(imageQuality: 80);
    if (picked.isNotEmpty) {
      setState(() => _newImages.addAll(picked.map((x) => File(x.path))));
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_existingUrls.isEmpty && _newImages.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one product photo'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }
    final currentUser = context.read<AuthProvider>().userModel;

    setState(() => _saving = true);
    try {
      // Upload new local images to Cloudinary
      List<String> uploadedUrls = [];
      if (_newImages.isNotEmpty) {
        uploadedUrls = await CloudinaryService.instance.uploadMaterialImages(
          _newImages,
        );
      }
      final allUrls = [..._existingUrls, ...uploadedUrls];

      if (_isEditing) {
        await FirestoreService.instance.updateMaterial(widget.material!.id, {
          'name': _nameCtrl.text.trim(),
          'description': _descCtrl.text.trim(),
          'price': double.parse(_priceCtrl.text.trim()),
          'stockQuantity': int.parse(_stockCtrl.text.trim()),
          'brand': _brandCtrl.text.trim(),
          'category': _category,
          'imageUrls': allUrls,
          'isAvailable': _isAvailable,
        });
        if (currentUser != null) {
          await FirestoreService.instance.addNotification(
            NotificationModel(
              id: '',
              userId: currentUser.uid,
              title: 'Material updated',
              message:
                  'Your material "${_nameCtrl.text.trim()}" has been updated successfully.',
              type: 'materials',
              isRead: false,
              createdAt: DateTime.now(),
            ),
          );
        }
      } else {
        final material = ArtMaterialModel(
          id: '',
          name: _nameCtrl.text.trim(),
          description: _descCtrl.text.trim(),
          price: double.parse(_priceCtrl.text.trim()),
          stockQuantity: int.parse(_stockCtrl.text.trim()),
          brand: _brandCtrl.text.trim(),
          category: _category,
          imageUrls: allUrls,
          sku: _skuCtrl.text.trim().isEmpty ? null : _skuCtrl.text.trim(),
          isAvailable: true,
          createdAt: DateTime.now(),
          updatedAt: DateTime.now(),
        );
        await FirestoreService.instance.addMaterial(material);
        if (currentUser != null) {
          await FirestoreService.instance.addNotification(
            NotificationModel(
              id: '',
              userId: currentUser.uid,
              title: 'Material listed',
              message:
                  'Your material "${_nameCtrl.text.trim()}" is now listed for sale.',
              type: 'materials',
              isRead: false,
              createdAt: DateTime.now(),
            ),
          );
        }
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isEditing ? 'Material updated!' : 'Material listed for sale!',
          ),
          backgroundColor: AppColors.success,
        ),
      );
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e'), backgroundColor: AppColors.error),
      );
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: Text(_isEditing ? 'Edit Art Material' : 'Add Art Material'),
        actions: [
          if (_saving)
            const Padding(
              padding: EdgeInsets.all(16),
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              ),
            )
          else
            TextButton.icon(
              onPressed: _submit,
              icon: const Icon(Icons.check, color: AppColors.khakiLight),
              label: Text(
                _isEditing ? 'Update' : 'List',
                style: const TextStyle(
                  color: AppColors.khakiLight,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _form,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Product photos ───────────────────────────────────────
              _SectionLabel('Product Photos'),
              const SizedBox(height: 4),
              const Text(
                'Add clear photos of your product (max 6)',
                style: TextStyle(fontSize: 12, color: AppColors.textHint),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 110,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  children: [
                    // Add-photo tile
                    GestureDetector(
                      onTap: _pickImages,
                      child: Container(
                        width: 110,
                        height: 110,
                        margin: const EdgeInsets.only(right: 10),
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: AppColors.purple.withValues(alpha: 102),
                            style: BorderStyle.solid,
                          ),
                        ),
                        child: const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.add_photo_alternate_outlined,
                              size: 32,
                              color: AppColors.purple,
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Add Photos',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Existing network images
                    ..._existingUrls.asMap().entries.map(
                      (e) => _ImageThumb.network(
                        url: e.value,
                        onRemove: () =>
                            setState(() => _existingUrls.removeAt(e.key)),
                      ),
                    ),
                    // Newly picked local images
                    ..._newImages.asMap().entries.map(
                      (e) => _ImageThumb.file(
                        file: e.value,
                        onRemove: () =>
                            setState(() => _newImages.removeAt(e.key)),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 22),

              // ── Product details ──────────────────────────────────────
              _SectionLabel('Product Details'),
              const SizedBox(height: 10),
              TextFormField(
                controller: _nameCtrl,
                decoration: const InputDecoration(labelText: 'Product Name *'),
                textCapitalization: TextCapitalization.words,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Product name is required'
                    : null,
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _descCtrl,
                decoration: const InputDecoration(
                  labelText: 'Description *',
                  alignLabelWithHint: true,
                  hintText: 'Describe the material, quality, usage...',
                ),
                maxLines: 4,
                validator: (v) => v == null || v.trim().isEmpty
                    ? 'Description is required'
                    : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(labelText: 'Category *'),
                items: AppConstants.materialCategories
                    .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                    .toList(),
                onChanged: (v) => setState(() => _category = v!),
                validator: (v) => v == null ? 'Select a category' : null,
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _brandCtrl,
                      decoration: const InputDecoration(labelText: 'Brand *'),
                      validator: (v) => v == null || v.trim().isEmpty
                          ? 'Brand is required'
                          : null,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _skuCtrl,
                      decoration: const InputDecoration(
                        labelText: 'SKU / Item Code',
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 22),

              // ── Pricing & stock ──────────────────────────────────────
              _SectionLabel('Pricing & Inventory'),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _priceCtrl,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Price (₱) *',
                        prefixText: '₱ ',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        final n = double.tryParse(v.trim());
                        if (n == null || n <= 0) return 'Enter valid price';
                        return null;
                      },
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: _stockCtrl,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Stock Qty *',
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Required';
                        if (int.tryParse(v.trim()) == null) {
                          return 'Whole number';
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              if (_isEditing) ...[
                const SizedBox(height: 12),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text(
                    'Available for sale',
                    style: TextStyle(fontWeight: FontWeight.w500),
                  ),
                  subtitle: Text(
                    _isAvailable ? 'Visible to buyers' : 'Hidden from buyers',
                    style: const TextStyle(
                      fontSize: 12,
                      color: AppColors.textHint,
                    ),
                  ),
                  value: _isAvailable,
                  onChanged: (v) => setState(() => _isAvailable = v),
                  activeThumbColor: AppColors.purple,
                ),
              ],
              const SizedBox(height: 28),

              // ── Submit button ────────────────────────────────────────
              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _saving ? null : _submit,
                  child: _saving
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            color: Colors.white,
                            strokeWidth: 2,
                          ),
                        )
                      : Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.storefront_outlined),
                            const SizedBox(width: 8),
                            Text(
                              _isEditing ? 'Update Material' : 'List for Sale',
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

// ── Shared helpers ─────────────────────────────────────────────────────────────

class _SectionLabel extends StatelessWidget {
  final String text;
  const _SectionLabel(this.text);
  @override
  Widget build(BuildContext context) => Text(
    text,
    style: const TextStyle(
      fontWeight: FontWeight.bold,
      fontSize: 15,
      color: AppColors.purple,
    ),
  );
}

class _ImageThumb extends StatelessWidget {
  final String? url;
  final File? file;
  final VoidCallback onRemove;

  const _ImageThumb.network({required String this.url, required this.onRemove})
    : file = null;
  const _ImageThumb.file({required File this.file, required this.onRemove})
    : url = null;

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      Container(
        width: 110,
        height: 110,
        margin: const EdgeInsets.only(right: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(12),
          color: AppColors.shimmerBase,
        ),
        clipBehavior: Clip.antiAlias,
        child: url != null
            ? Image.network(
                url!,
                fit: BoxFit.fill,
                errorBuilder: (_, _, _) => const Icon(
                  Icons.broken_image_outlined,
                  color: AppColors.border,
                ),
              )
            : Image.file(file!, fit: BoxFit.fill),
      ),
      Positioned(
        top: 4,
        right: 14,
        child: GestureDetector(
          onTap: onRemove,
          child: Container(
            width: 22,
            height: 22,
            decoration: const BoxDecoration(
              color: AppColors.error,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.close, color: Colors.white, size: 14),
          ),
        ),
      ),
    ],
  );
}
