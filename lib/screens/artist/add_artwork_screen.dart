import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'dart:io';
import '../../models/artwork_model.dart';
import '../../models/notification_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/firestore_service.dart';
import '../../services/cloudinary_service.dart';
import '../../utils/app_colors.dart';
import '../../utils/constants.dart';
import '../../widgets/app_drawer.dart';
import '../../widgets/cart_icon_button.dart';

class AddArtworkScreen extends StatefulWidget {
  final ArtworkModel? artwork; // non-null when editing
  const AddArtworkScreen({super.key, this.artwork});

  @override
  State<AddArtworkScreen> createState() => _AddArtworkScreenState();
}

class _AddArtworkScreenState extends State<AddArtworkScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _title, _desc, _price, _dims, _year;
  String _category = AppConstants.artCategories.first;
  String _medium = AppConstants.artMediums.first;
  List<File> _newImages = [];
  List<String> _existingUrls = [];
  bool _busy = false;
  bool _isAuction = false;
  DateTime? _auctionEndsAt;

  bool get _isEdit => widget.artwork != null;

  @override
  void initState() {
    super.initState();
    final a = widget.artwork;
    _title = TextEditingController(text: a?.title);
    _desc = TextEditingController(text: a?.description);
    _price = TextEditingController(text: a?.price.toString());
    _dims = TextEditingController(text: a?.dimensions);
    _year = TextEditingController(text: a?.yearCreated?.toString());
    _category = a?.category ?? AppConstants.artCategories.first;
    _medium = a?.medium ?? AppConstants.artMediums.first;
    _existingUrls = a?.imageUrls ?? [];
    _isAuction = a?.isAuction ?? false;
    _auctionEndsAt = a?.auctionEndAt;
  }

  @override
  void dispose() {
    _title.dispose();
    _desc.dispose();
    _price.dispose();
    _dims.dispose();
    _year.dispose();
    super.dispose();
  }

  Future<void> _pickImages() async {
    final picked = await ImagePicker().pickMultiImage(imageQuality: 85);
    if (picked.isNotEmpty) {
      setState(() => _newImages = picked.map((x) => File(x.path)).toList());
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_newImages.isEmpty && _existingUrls.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please add at least one image'),
          backgroundColor: AppColors.warning,
        ),
      );
      return;
    }

    setState(() => _busy = true);
    final user = context.read<AuthProvider>().userModel!;

    try {
      List<String> urls = [..._existingUrls];
      if (_newImages.isNotEmpty) {
        final uploaded = await CloudinaryService.instance.uploadArtworkImages(
          _newImages,
          user.uid,
        );
        urls = [...urls, ...uploaded];
      }

      if (_isEdit) {
        final updates = {
          'title': _title.text.trim(),
          'description': _desc.text.trim(),
          'category': _category,
          'medium': _medium,
          'price': double.parse(_price.text),
          'imageUrls': urls,
          'dimensions': _dims.text.isEmpty ? null : _dims.text.trim(),
          'yearCreated': _year.text.isEmpty ? null : int.parse(_year.text),
          'isAuction': _isAuction,
          'auctionEndAt': _auctionEndsAt != null
              ? Timestamp.fromDate(_auctionEndsAt!)
              : null,
        };

        if (!_isEdit ||
            _isAuction ||
            widget.artwork!.status != AppConstants.artworkApproved) {
          updates['status'] = AppConstants.artworkPending;
          updates['adminNote'] = null;
        }

        await FirestoreService.instance.updateArtwork(
          widget.artwork!.id,
          updates,
        );
        await FirestoreService.instance.addNotification(
          NotificationModel(
            id: '',
            userId: user.uid,
            title: 'Artwork updated',
            message: 'Your artwork "${_title.text.trim()}" has been updated.',
            type: 'artworks',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      } else {
        final artwork = ArtworkModel(
          id: '',
          artistId: user.uid,
          artistName: user.fullName,
          artistPhotoUrl: user.photoUrl,
          title: _title.text.trim(),
          description: _desc.text.trim(),
          category: _category,
          medium: _medium,
          price: double.parse(_price.text),
          imageUrls: urls,
          createdAt: DateTime.now(),
          isAuction: _isAuction,
          auctionEndAt: _auctionEndsAt,
          dimensions: _dims.text.isEmpty ? null : _dims.text.trim(),
          yearCreated: _year.text.isEmpty ? null : int.parse(_year.text),
        );
        await FirestoreService.instance.addArtwork(artwork);
        await FirestoreService.instance.addNotification(
          NotificationModel(
            id: '',
            userId: user.uid,
            title: 'Artwork submitted',
            message:
                'Your artwork "${_title.text.trim()}" has been submitted for admin review.',
            type: 'artworks',
            isRead: false,
            createdAt: DateTime.now(),
          ),
        );
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              _isEdit ? 'Artwork updated!' : 'Artwork submitted for review!',
            ),
            backgroundColor: AppColors.success,
          ),
        );
        if (_isEdit) {
          Navigator.pop(context);
        } else {
          Navigator.of(
            context,
          ).pushNamedAndRemoveUntil('/artist/artworks', (route) => false);
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: AppColors.error,
          ),
        );
        setState(() => _busy = false);
      }
    }
  }

  Future<void> _delete() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete Artwork'),
        content: const Text('This cannot be undone.'),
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
      await FirestoreService.instance.deleteArtwork(widget.artwork!.id);
      if (mounted) Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: Text(_isEdit ? 'Edit Artwork' : 'Add Artwork'),
        actions: [
          IconButton(
            icon: const Icon(Icons.favorite_border_outlined),
            onPressed: () => Navigator.pushNamed(context, '/favorites'),
          ),
          CartIconButton(
            onPressed: () => Navigator.pushNamed(context, '/cart'),
          ),
          if (_isEdit)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.white),
              onPressed: _delete,
            ),
        ],
      ),
      body: SafeArea(
        bottom: true,
        child: SingleChildScrollView(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 20,
            bottom: 20 + MediaQuery.of(context).viewPadding.bottom,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Image upload area
                GestureDetector(
                  onTap: _pickImages,
                  child: Container(
                    height: 180,
                    decoration: BoxDecoration(
                      color: const Color.fromARGB(255, 211, 194, 238),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.purple.withValues(alpha: 77),
                        style: BorderStyle.solid,
                      ),
                    ),
                    child: _newImages.isEmpty && _existingUrls.isEmpty
                        ? const Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.add_photo_alternate_outlined,
                                size: 30,
                                color: AppColors.purpleLight,
                              ),
                              SizedBox(height: 8),
                              Text(
                                'Tap to add artwork images',
                                style: TextStyle(
                                  color: AppColors.purple,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              Text(
                                'JPG, PNG — High quality recommended',
                                style: TextStyle(
                                  color: AppColors.textHint,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          )
                        : ListView.separated(
                            scrollDirection: Axis.horizontal,
                            padding: const EdgeInsets.all(12),
                            itemCount: _newImages.length + _existingUrls.length,
                            separatorBuilder: (_, _) =>
                                const SizedBox(width: 8),
                            itemBuilder: (_, i) {
                              if (i < _existingUrls.length) {
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: Image.network(
                                    _existingUrls[i],
                                    width: 100,
                                    height: 100,
                                    fit: BoxFit.fill,
                                  ),
                                );
                              }
                              return ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  _newImages[i - _existingUrls.length],
                                  width: 100,
                                  height: 100,
                                  fit: BoxFit.fill,
                                ),
                              );
                            },
                          ),
                  ),
                ),
                if (_newImages.isNotEmpty || _existingUrls.isNotEmpty)
                  TextButton.icon(
                    onPressed: _pickImages,
                    icon: const Icon(Icons.add_photo_alternate_outlined),
                    label: const Text('Add More Images'),
                  ),
                const SizedBox(height: 20),

                TextFormField(
                  controller: _title,
                  textCapitalization: TextCapitalization.words,
                  decoration: const InputDecoration(
                    labelText: 'Title *',
                    prefixIcon: Icon(Icons.title),
                  ),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _desc,
                  maxLines: 4,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Description *',
                    prefixIcon: Icon(Icons.description_outlined),
                    alignLabelWithHint: true,
                  ),
                  validator: (v) => v!.isEmpty ? 'Required' : null,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _category,
                  decoration: const InputDecoration(
                    labelText: 'Category *',
                    prefixIcon: Icon(Icons.category_outlined),
                  ),
                  items: AppConstants.artCategories
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setState(() => _category = v!),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _medium,
                  decoration: const InputDecoration(
                    labelText: 'Medium *',
                    prefixIcon: Icon(Icons.brush_outlined),
                  ),
                  items: AppConstants.artMediums
                      .map((m) => DropdownMenuItem(value: m, child: Text(m)))
                      .toList(),
                  onChanged: (v) => setState(() => _medium = v!),
                ),
                const SizedBox(height: 14),
                SwitchListTile.adaptive(
                  title: const Text('Auction listing'),
                  value: _isAuction,
                  onChanged: (value) => setState(() => _isAuction = value),
                  secondary: const Icon(Icons.gavel_outlined),
                ),
                if (_isAuction) ...[
                  const SizedBox(height: 10),
                  InkWell(
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate:
                            _auctionEndsAt ??
                            DateTime.now().add(const Duration(days: 3)),
                        firstDate: DateTime.now().add(const Duration(days: 1)),
                        lastDate: DateTime.now().add(const Duration(days: 90)),
                      );
                      if (picked != null) {
                        setState(() => _auctionEndsAt = picked);
                      }
                    },
                    child: InputDecorator(
                      decoration: const InputDecoration(
                        labelText: 'Auction end date',
                        prefixIcon: Icon(Icons.event),
                      ),
                      child: Text(
                        _auctionEndsAt != null
                            ? DateFormat.yMMMMd().format(_auctionEndsAt!)
                            : 'Select end date',
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 89),
                      ),
                    ),
                    child: const Text(
                      'Auction listings require admin approval before they go live. Your artwork will remain pending until approved.',
                      style: TextStyle(
                        color: AppColors.khakiDark,
                        fontSize: 13,
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                ],
                TextFormField(
                  controller: _price,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  decoration: const InputDecoration(
                    labelText: 'Price (₱) *',
                    prefixText: '₱',
                    prefixIcon: Icon(Icons.payments_outlined),
                  ),
                  validator: (v) {
                    if (v!.isEmpty) return 'Required';
                    if (double.tryParse(v) == null) return 'Invalid price';
                    return null;
                  },
                ),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        controller: _dims,
                        decoration: const InputDecoration(
                          labelText: 'Dimensions (optional)',
                          hintText: 'e.g. 24×36 inches',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        controller: _year,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Year Created',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 28),

                // Pending notice
                if (!_isEdit)
                  Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: AppColors.warningLight,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: AppColors.warning.withValues(alpha: 102),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: AppColors.warning,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Your artwork will be reviewed by an admin before it appears in the marketplace.',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.khakiDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                const SizedBox(height: 16),

                SizedBox(
                  height: 52,
                  child: ElevatedButton(
                    onPressed: _busy ? null : _submit,
                    child: _busy
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              color: Colors.white,
                            ),
                          )
                        : Text(
                            _isEdit ? 'Update Artwork' : 'Submit for Review',
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
