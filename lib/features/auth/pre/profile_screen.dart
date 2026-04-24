import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../data/image_upload_service.dart';
import '../data/profile_service.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final ProfileService _profileService = ProfileService();
  final ImageUploadService _imageUploadService = ImageUploadService();

  final TextEditingController _nameController = TextEditingController();

  Map<String, dynamic>? _user;
  bool _isLoading = true;
  bool _isSaving = false;
  bool _isUploading = false;

  String? _avatarUrl;
  File? _pickedImageFile;

  @override
  void initState() {
    super.initState();
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    final user = await _profileService.getMe();

    if (!mounted) return;

    setState(() {
      _user = user;
      _isLoading = false;
      _avatarUrl = user?['avatar'];
    });

    _nameController.text = user?['name'] ?? '';
  }

  Future<void> _pickImageFromGallery() async {
    try {
      final picker = ImagePicker();
      final XFile? picked = await picker.pickImage(
        source: ImageSource.gallery,
        imageQuality: 80,
      );

      if (picked == null) return;

      setState(() {
        _pickedImageFile = File(picked.path);
      });

      await _uploadPickedImage();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Chọn ảnh thất bại: $e')),
      );
    }
  }

  Future<void> _uploadPickedImage() async {
    if (_pickedImageFile == null) return;

    setState(() => _isUploading = true);

    final imageUrl = await _imageUploadService.uploadImage(_pickedImageFile!);

    if (!mounted) return;

    setState(() => _isUploading = false);

    if (imageUrl == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Upload ảnh thất bại')),
      );
      return;
    }

    setState(() {
      _avatarUrl = imageUrl;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Upload ảnh thành công')),
    );
  }

  Future<void> _saveProfile() async {
    final name = _nameController.text.trim();

    if (name.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tên không được để trống')),
      );
      return;
    }

    setState(() => _isSaving = true);

    final result = await _profileService.updateProfile(
      name: name,
      avatar: _avatarUrl,
    );

    if (!mounted) return;

    setState(() => _isSaving = false);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(result['message'] ?? 'Đã lưu thay đổi'),
      ),
    );

    if (result['success'] == true) {
      setState(() {
        _user = result['user'];
        _avatarUrl = result['user']?['avatar'];
      });
    }
  }

  Widget _buildAvatar() {
    if (_pickedImageFile != null) {
      return CircleAvatar(
        radius: 50,
        backgroundImage: FileImage(_pickedImageFile!),
      );
    }

    if (_avatarUrl != null && _avatarUrl!.isNotEmpty) {
      return CircleAvatar(
        radius: 50,
        backgroundImage: NetworkImage(_avatarUrl!),
      );
    }

    final name = _nameController.text.trim();
    return CircleAvatar(
      radius: 50,
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'U',
        style: const TextStyle(fontSize: 30),
      ),
    );
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profile'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Center(child: _buildAvatar()),
                const SizedBox(height: 16),
                Center(
                  child: OutlinedButton.icon(
                    onPressed: _isUploading ? null : _pickImageFromGallery,
                    icon: const Icon(Icons.image),
                    label: Text(_isUploading ? 'Đang upload...' : 'Chọn ảnh'),
                  ),
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _nameController,
                  decoration: const InputDecoration(
                    labelText: 'Tên',
                    border: OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 16),
                TextField(
                  enabled: false,
                  decoration: InputDecoration(
                    labelText: 'Email',
                    border: const OutlineInputBorder(),
                    hintText: _user?['email'] ?? '',
                  ),
                ),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: _isSaving ? null : _saveProfile,
                  child: Text(_isSaving ? 'Đang lưu...' : 'Lưu thay đổi'),
                ),
              ],
            ),
    );
  }
}