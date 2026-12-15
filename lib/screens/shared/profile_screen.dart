import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import '../../models/user_model.dart';
import '../../providers/auth_provider.dart';
import '../../services/cloudinary_service.dart';
import '../../utils/app_colors.dart';
import '../../widgets/app_drawer.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _name, _phone, _address, _bio, _artistStatement;
  List<String> _artStyles = [];
  bool _editing = false;
  bool _saving = false;
  bool _uploadingPhoto = false;
  File? _pickedImage;

  @override
  void initState() {
    super.initState();
    _initControllers();
  }

  void _initControllers() {
    final u = context.read<AuthProvider>().userModel!;
    _name = TextEditingController(text: u.fullName);
    _phone = TextEditingController(text: u.phone ?? '');
    _address = TextEditingController(text: u.address ?? '');
    _bio = TextEditingController(text: u.bio ?? '');
    _artistStatement = TextEditingController(text: u.artistStatement ?? '');
    _artStyles = List<String>.from(u.artStyles);
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _bio.dispose();
    _artistStatement.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(ImageSource source) async {
    final picked = await ImagePicker().pickImage(
      source: source,
      imageQuality: 85,
    );
    if (picked == null) return;
    if (!mounted) return;
    final file = File(picked.path);
    setState(() {
      _pickedImage = file;
      _uploadingPhoto = true;
    });
    try {
      final user = context.read<AuthProvider>().userModel!;
      final url = await CloudinaryService.instance.uploadProfilePhoto(
        file,
        user.uid,
      );
      if (!mounted) return;
      await context.read<AuthProvider>().updateProfile({'photoUrl': url});
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile photo updated!'),
            backgroundColor: AppColors.success,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Upload failed: $e'),
            backgroundColor: AppColors.error,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _uploadingPhoto = false);
    }
  }

  void _showPhotoOptions() {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              margin: const EdgeInsets.only(top: 8, bottom: 16),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            ListTile(
              leading: const Icon(
                Icons.camera_alt_outlined,
                color: AppColors.purple,
              ),
              title: const Text('Take a Photo'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(
                Icons.photo_library_outlined,
                color: AppColors.purple,
              ),
              title: const Text('Choose from Gallery'),
              onTap: () {
                Navigator.pop(context);
                _pickPhoto(ImageSource.gallery);
              },
            ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    try {
      final data = <String, dynamic>{
        'fullName': _name.text.trim(),
        'phone': _phone.text.trim(),
        'address': _address.text.trim(),
        'bio': _bio.text.trim(),
      };
      final user = context.read<AuthProvider>().userModel!;
      if (user.role == 'artist') {
        data['artistStatement'] = _artistStatement.text.trim();
        data['artStyles'] = _artStyles;
      }
      await context.read<AuthProvider>().updateProfile(data);
      if (mounted) {
        setState(() => _editing = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated!'),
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

  void _cancelEdit() {
    setState(() => _editing = false);
    _initControllers();
  }

  void _addArtStyle() async {
    final ctrl = TextEditingController();
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Add Art Style'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          decoration: const InputDecoration(
            hintText: 'e.g. Impressionism, Realism',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Add'),
          ),
        ],
      ),
    );
    if (result != null && result.isNotEmpty && !_artStyles.contains(result)) {
      setState(() => _artStyles.add(result));
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthProvider>().userModel;
    if (user == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(
        leading: const BackToLandingLeading(),
        title: const Text('My Profile'),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit_outlined, color: Colors.white),
              tooltip: 'Edit Profile',
              onPressed: () => setState(() => _editing = true),
            )
          else ...[
            TextButton(
              onPressed: _cancelEdit,
              child: const Text(
                'Cancel',
                style: TextStyle(color: Colors.white70),
              ),
            ),
            TextButton(
              onPressed: _saving ? null : _save,
              child: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Text(
                      'Save',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ],
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Avatar ───────────────────────────────────────────────
              Center(
                child: Stack(
                  alignment: Alignment.bottomRight,
                  children: [
                    Container(
                      width: 110,
                      height: 110,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.purple, width: 3),
                        color: AppColors.purpleSurface,
                      ),
                      child: ClipOval(
                        child: _uploadingPhoto
                            ? const Center(child: CircularProgressIndicator())
                            : _pickedImage != null
                            ? Image.file(_pickedImage!, fit: BoxFit.cover)
                            : user.photoUrl != null
                            ? Image.network(
                                user.photoUrl!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, _, _) =>
                                    _InitialAvatar(user),
                              )
                            : _InitialAvatar(user),
                      ),
                    ),
                    GestureDetector(
                      onTap: _showPhotoOptions,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.purple,
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                        ),
                        child: const Icon(
                          Icons.camera_alt_outlined,
                          color: Colors.white,
                          size: 17,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Center(
                child: Text(
                  user.fullName,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Center(
                child: Text(
                  user.email,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 13,
                  ),
                ),
              ),
              Center(
                child: Container(
                  margin: const EdgeInsets.only(top: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.purpleSurface,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    user.role.toUpperCase(),
                    style: const TextStyle(
                      color: AppColors.purple,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ── Personal info ──────────────────────────────────────
              _SectionHeader('Personal Information'),
              const SizedBox(height: 12),
              _ProfileField(
                controller: _name,
                label: 'Full Name',
                icon: Icons.person_outline,
                enabled: _editing,
                validator: (v) => v!.isEmpty ? 'Required' : null,
              ),
              const SizedBox(height: 12),
              _ProfileField(
                controller: TextEditingController(text: user.email),
                label: 'Email',
                icon: Icons.email_outlined,
                enabled: false,
              ),
              const SizedBox(height: 12),
              _ProfileField(
                controller: _phone,
                label: 'Phone Number',
                icon: Icons.phone_outlined,
                enabled: _editing,
                keyboardType: TextInputType.phone,
              ),
              const SizedBox(height: 12),
              _ProfileField(
                controller: _address,
                label: 'Address',
                icon: Icons.location_on_outlined,
                enabled: _editing,
                maxLines: 2,
              ),
              const SizedBox(height: 12),
              _ProfileField(
                controller: _bio,
                label: 'Bio',
                icon: Icons.info_outline,
                enabled: _editing,
                maxLines: 3,
                hint: 'Tell us about yourself...',
              ),
              const SizedBox(height: 24),

              // ── Artist-specific section ────────────────────────────
              if (user.role == 'artist') ...[
                _SectionHeader('Artist Profile'),
                const SizedBox(height: 12),
                _ProfileField(
                  controller: _artistStatement,
                  label: 'Artist Statement',
                  icon: Icons.format_quote_outlined,
                  enabled: _editing,
                  maxLines: 4,
                  hint: 'Describe your art philosophy...',
                ),
                const SizedBox(height: 12),
                Text(
                  'Art Styles',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    ..._artStyles.map(
                      (s) => Chip(
                        label: Text(s),
                        backgroundColor: AppColors.purpleSurface,
                        labelStyle: const TextStyle(
                          color: AppColors.purple,
                          fontSize: 12,
                        ),
                        deleteIcon: _editing
                            ? const Icon(Icons.close, size: 14)
                            : null,
                        onDeleted: _editing
                            ? () => setState(() => _artStyles.remove(s))
                            : null,
                      ),
                    ),
                    if (_editing)
                      ActionChip(
                        label: const Text('+ Add Style'),
                        backgroundColor: AppColors.surface,
                        labelStyle: const TextStyle(color: AppColors.purple),
                        onPressed: _addArtStyle,
                      ),
                  ],
                ),
                const SizedBox(height: 24),
              ],

              // ── Stats (read-only) ──────────────────────────────────
              _SectionHeader('Account Info'),
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    _InfoRow(
                      Icons.badge_outlined,
                      'User ID',
                      '${user.uid.substring(0, 12)}...',
                    ),
                    const Divider(height: 14),
                    _InfoRow(
                      Icons.calendar_today_outlined,
                      'Member Since',
                      '${user.createdAt.day}/${user.createdAt.month}/${user.createdAt.year}',
                    ),
                    if (user.role == 'artist') ...[
                      const Divider(height: 14),
                      _InfoRow(
                        Icons.trending_up_outlined,
                        'Total Sales',
                        '₱${user.totalSales.toStringAsFixed(2)}',
                      ),
                    ],
                    const Divider(height: 14),
                    _InfoRow(
                      user.isActive
                          ? Icons.check_circle_outline
                          : Icons.cancel_outlined,
                      'Account Status',
                      user.isActive ? 'Active' : 'Inactive',
                      valueColor: user.isActive
                          ? AppColors.success
                          : AppColors.error,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── Save button (when editing) ─────────────────────────
              if (_editing)
                SizedBox(
                  width: double.infinity,
                  height: 52,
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
                        : const Text('Save Changes'),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }

}

class _InitialAvatar extends StatelessWidget {
  final UserModel user;
  const _InitialAvatar(this.user);
  @override
  Widget build(BuildContext context) => Container(
    color: AppColors.purpleSurface,
    alignment: Alignment.center,
    child: Text(
      user.fullName.isNotEmpty ? user.fullName[0].toUpperCase() : '?',
      style: const TextStyle(
        fontSize: 40,
        fontWeight: FontWeight.bold,
        color: AppColors.purple,
      ),
    ),
  );
}

class _SectionHeader extends StatelessWidget {
  final String title;
  const _SectionHeader(this.title);
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Container(
        width: 4,
        height: 18,
        decoration: BoxDecoration(
          color: AppColors.purple,
          borderRadius: BorderRadius.circular(2),
        ),
      ),
      const SizedBox(width: 8),
      Text(
        title,
        style: Theme.of(
          context,
        ).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.bold),
      ),
    ],
  );
}

class _ProfileField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final bool enabled;
  final int maxLines;
  final String? hint;
  final TextInputType? keyboardType;
  final String? Function(String?)? validator;

  const _ProfileField({
    required this.controller,
    required this.label,
    required this.icon,
    this.enabled = true,
    this.maxLines = 1,
    this.hint,
    this.keyboardType,
    this.validator,
  });

  @override
  Widget build(BuildContext context) => TextFormField(
    controller: controller,
    enabled: enabled,
    maxLines: maxLines,
    keyboardType: keyboardType,
    validator: validator,
    decoration: InputDecoration(
      labelText: label,
      hintText: hint,
      prefixIcon: Icon(icon),
      alignLabelWithHint: maxLines > 1,
      filled: !enabled,
      fillColor: !enabled ? AppColors.surface : null,
    ),
  );
}

class _InfoRow extends StatelessWidget {
  final IconData icon;
  final String label, value;
  final Color? valueColor;
  const _InfoRow(this.icon, this.label, this.value, {this.valueColor});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      Icon(icon, size: 18, color: AppColors.purple),
      const SizedBox(width: 10),
      Text(
        label,
        style: const TextStyle(color: AppColors.textSecondary, fontSize: 13),
      ),
      const Spacer(),
      Text(
        value,
        style: TextStyle(
          fontWeight: FontWeight.w500,
          fontSize: 13,
          color: valueColor,
        ),
      ),
    ],
  );
}
