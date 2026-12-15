import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../models/art_material_model.dart';
import '../../services/cloudinary_service.dart';
import '../../services/firestore_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';

class ManageArtMaterialsScreen extends StatefulWidget {
  const ManageArtMaterialsScreen({super.key});
  @override
  State<ManageArtMaterialsScreen> createState() =>
      _ManageArtMaterialsScreenState();
}

class _ManageArtMaterialsScreenState extends State<ManageArtMaterialsScreen> {
  String _search = '';
  String? _category;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('Art Materials'),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showForm(context, null),
        child: const Icon(Icons.add),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    decoration: const InputDecoration(
                      hintText: 'Search materials...',
                      prefixIcon: Icon(Icons.search),
                      isDense: true,
                    ),
                    onChanged: (v) => setState(() => _search = v.toLowerCase()),
                  ),
                ),
                const SizedBox(width: 10),
                DropdownButton<String?>(
                  value: _category,
                  hint: const Text('Filter', style: TextStyle(fontSize: 12)),
                  isDense: true,
                  items: [
                    const DropdownMenuItem(value: null, child: Text('All')),
                    ...AppConstants.materialCategories.map(
                      (c) => DropdownMenuItem(
                        value: c,
                        child: Text(c, overflow: TextOverflow.ellipsis),
                      ),
                    ),
                  ],
                  onChanged: (v) => setState(() => _category = v),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<List<ArtMaterialModel>>(
              stream: FirestoreService.instance.streamAllMaterials(),
              builder: (ctx, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                var list = snap.data ?? [];
                if (_search.isNotEmpty) {
                  list = list
                      .where(
                        (m) =>
                            m.name.toLowerCase().contains(_search) ||
                            m.brand.toLowerCase().contains(_search),
                      )
                      .toList();
                }
                if (_category != null) {
                  list = list.where((m) => m.category == _category).toList();
                }
                if (list.isEmpty) {
                  return const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.category_outlined,
                          size: 64,
                          color: AppColors.border,
                        ),
                        SizedBox(height: 12),
                        Text(
                          'No materials found',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        SizedBox(height: 8),
                        Text(
                          'Tap + to add a material',
                          style: TextStyle(color: AppColors.textHint),
                        ),
                      ],
                    ),
                  );
                }
                return GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: list.length,
                  itemBuilder: (_, i) => _MaterialGridCard(
                    material: list[i],
                    onEdit: () => _showForm(context, list[i]),
                    onDelete: () => _deleteMaterial(context, list[i]),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _showForm(BuildContext context, ArtMaterialModel? m) =>
      showModalBottomSheet(
        context: context,
        isScrollControlled: true,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        builder: (_) => _MaterialFormSheet(material: m),
      );

  Future<void> _deleteMaterial(BuildContext context, ArtMaterialModel m) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Material'),
        content: Text('Delete "${m.name}"? This cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.error),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (ok == true) {
      await FirestoreService.instance.deleteMaterial(m.id);
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Material deleted'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    }
  }
}

class _MaterialGridCard extends StatelessWidget {
  final ArtMaterialModel material;
  final VoidCallback onEdit, onDelete;
  const _MaterialGridCard({
    required this.material,
    required this.onEdit,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) => Card(
    elevation: 1,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
    clipBehavior: Clip.antiAlias,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              CachedNetworkImage(
                imageUrl: material.imageUrls.isNotEmpty
                    ? material.imageUrls.first
                    : '',
                width: double.infinity,
                fit: BoxFit.fill,
                placeholder: (_, _) => Container(color: AppColors.shimmerBase),
                errorWidget: (_, _, _) => Container(
                  color: AppColors.surface,
                  child: const Icon(
                    Icons.image_outlined,
                    color: AppColors.border,
                    size: 40,
                  ),
                ),
              ),
              if (!material.isAvailable)
                Container(
                  color: Colors.black54,
                  child: const Center(
                    child: Text(
                      'OUT OF STOCK',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                  ),
                ),
              Positioned(
                top: 6,
                right: 6,
                child: Row(
                  children: [
                    _ActionIcon(Icons.edit_outlined, AppColors.purple, onEdit),
                    const SizedBox(width: 4),
                    _ActionIcon(
                      Icons.delete_outline,
                      AppColors.error,
                      onDelete,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.all(10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                material.name,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              Text(
                material.brand,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    '₱${material.price.toStringAsFixed(2)}',
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: AppColors.khakiDark,
                      fontSize: 13,
                    ),
                  ),
                  Text(
                    'Qty: ${material.stockQuantity}',
                    style: TextStyle(
                      fontSize: 11,
                      color: material.stockQuantity <= 5
                          ? AppColors.warning
                          : AppColors.textHint,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _ActionIcon extends StatelessWidget {
  final IconData icon;
  final Color color;
  final VoidCallback onTap;
  const _ActionIcon(this.icon, this.color, this.onTap);
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap,
    child: Container(
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: Colors.black45,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(icon, color: color, size: 16),
    ),
  );
}

// ── Material Form Sheet ───────────────────────────────────────────────────────
class _MaterialFormSheet extends StatefulWidget {
  final ArtMaterialModel? material;
  const _MaterialFormSheet({this.material});
  @override
  State<_MaterialFormSheet> createState() => _MaterialFormSheetState();
}

class _MaterialFormSheetState extends State<_MaterialFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name, _brand, _price, _stock, _desc;
  String _category = AppConstants.materialCategories.first;
  List<File> _newImages = [];
  List<String> _existingUrls = [];
  bool _available = true;
  bool _saving = false;

  bool get _isEdit => widget.material != null;

  @override
  void initState() {
    super.initState();
    final m = widget.material;
    _name = TextEditingController(text: m?.name);
    _brand = TextEditingController(text: m?.brand);
    _price = TextEditingController(text: m?.price.toString());
    _stock = TextEditingController(text: m?.stockQuantity.toString());
    _desc = TextEditingController(text: m?.description);
    _category = m?.category ?? AppConstants.materialCategories.first;
    _existingUrls = m?.imageUrls ?? [];
    _available = m?.isAvailable ?? true;
  }

  @override
  void dispose() {
    _name.dispose();
    _brand.dispose();
    _price.dispose();
    _stock.dispose();
    _desc.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 80);
    if (picked.isNotEmpty) {
      setState(() => _newImages = picked.map((x) => File(x.path)).toList());
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      List<String> urls = [..._existingUrls];
      if (_newImages.isNotEmpty) {
        final uploaded = await CloudinaryService.instance.uploadMaterialImages(
          _newImages,
        );
        urls = [...urls, ...uploaded];
      }
      final data = {
        'name': _name.text.trim(),
        'brand': _brand.text.trim(),
        'price': double.parse(_price.text),
        'stockQuantity': int.parse(_stock.text),
        'description': _desc.text.trim(),
        'category': _category,
        'imageUrls': urls,
        'isAvailable': _available && int.parse(_stock.text) > 0,
      };
      if (_isEdit) {
        await FirestoreService.instance.updateMaterial(
          widget.material!.id,
          data,
        );
      } else {
        final newM = ArtMaterialModel(
          id: '',
          name: _name.text.trim(),
          brand: _brand.text.trim(),
          price: double.parse(_price.text),
          stockQuantity: int.parse(_stock.text),
          description: _desc.text.trim(),
          category: _category,
          imageUrls: urls,
          isAvailable: _available,
          createdAt: DateTime.now(),
        );
        await FirestoreService.instance.addMaterial(newM);
      }
      if (mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(_isEdit ? 'Material updated' : 'Material added'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(
      20,
      20,
      20,
      MediaQuery.of(context).viewInsets.bottom + 20,
    ),
    child: SingleChildScrollView(
      child: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Text(
              _isEdit ? 'Edit Material' : 'Add Material',
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: _pickImages,
              child: Container(
                height: 120,
                decoration: BoxDecoration(
                  color: AppColors.purpleSurface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.purple.withValues(alpha: 0.3)),
                ),
                child: _newImages.isEmpty && _existingUrls.isEmpty
                    ? const Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.add_photo_alternate_outlined,
                            color: AppColors.purpleLight,
                            size: 36,
                          ),
                          SizedBox(height: 6),
                          Text(
                            'Tap to add images',
                            style: TextStyle(
                              color: AppColors.purple,
                              fontSize: 13,
                            ),
                          ),
                        ],
                      )
                    : ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.all(8),
                        itemCount: _newImages.length + _existingUrls.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 6),
                        itemBuilder: (_, i) {
                          if (i < _existingUrls.length) {
                            return ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: Image.network(
                                _existingUrls[i],
                                width: 104,
                                height: 104,
                                fit: BoxFit.fill,
                              ),
                            );
                          }
                          return ClipRRect(
                            borderRadius: BorderRadius.circular(8),
                            child: Image.file(
                              _newImages[i - _existingUrls.length],
                              width: 104,
                              height: 104,
                              fit: BoxFit.fill,
                            ),
                          );
                        },
                      ),
              ),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _name,
              decoration: const InputDecoration(labelText: 'Material Name *'),
              validator: (v) => v!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _brand,
              decoration: const InputDecoration(labelText: 'Brand *'),
              validator: (v) => v!.isEmpty ? 'Required' : null,
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              initialValue: _category,
              decoration: const InputDecoration(labelText: 'Category *'),
              items: AppConstants.materialCategories
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: _price,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Price (₱) *'),
                    validator: (v) {
                      if (v!.isEmpty) return 'Required';
                      if (double.tryParse(v) == null) return 'Invalid';
                      return null;
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: TextFormField(
                    controller: _stock,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Stock *'),
                    validator: (v) {
                      if (v!.isEmpty) return 'Required';
                      if (int.tryParse(v) == null) return 'Invalid';
                      return null;
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextFormField(
              controller: _desc,
              maxLines: 2,
              decoration: const InputDecoration(labelText: 'Description'),
            ),
            const SizedBox(height: 10),
            SwitchListTile(
              value: _available,
              onChanged: (v) => setState(() => _available = v),
              title: const Text('Available for purchase'),
              contentPadding: EdgeInsets.zero,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _saving ? null : _save,
                child: _saving
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.5,
                          color: Colors.white,
                        ),
                      )
                    : Text(_isEdit ? 'Update Material' : 'Add Material'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
