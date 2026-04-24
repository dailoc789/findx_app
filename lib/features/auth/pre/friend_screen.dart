
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../data/friend_service.dart';

class FriendScreen extends StatefulWidget {
  final double? myLatitude;
  final double? myLongitude;

  const FriendScreen({
    super.key,
    this.myLatitude,
    this.myLongitude,
  });

  @override
  State<FriendScreen> createState() => _FriendScreenState();
}

class _FriendScreenState extends State<FriendScreen> {
  final FriendService _friendService = FriendService();
  final TextEditingController _searchController = TextEditingController();

  List<dynamic> _friendRequests = [];
  List<dynamic> _myFriends = [];
  List<dynamic> _searchUsers = [];

  bool _isLoading = true;
  bool _isSearchingUsers = false;

  Timer? _debounce;
  Timer? _autoRefreshTimer;

  @override
  void initState() {
    super.initState();
    _loadAll();

    _searchController.addListener(() {
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 500), () {
        _searchUsersToAdd();
      });
    });

    _autoRefreshTimer = Timer.periodic(const Duration(seconds: 8), (_) async {
      if (!mounted) return;
      await _loadAll();
    });
  }

  Future<void> _loadAll() async {
    try {
      if (mounted) {
        setState(() => _isLoading = true);
      }

      final requests = await _friendService.getRequests();
      final friends = await _friendService.getMyFriends();

      if (!mounted) return;

      setState(() {
        _friendRequests = requests;
        _myFriends = friends;
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('FriendScreen loadAll error: $e');
      if (!mounted) return;
      setState(() => _isLoading = false);
    }
  }

  Future<void> _searchUsersToAdd() async {
    final keyword = _searchController.text.trim();

    if (keyword.isEmpty) {
      if (!mounted) return;
      setState(() => _searchUsers = []);
      return;
    }

    try {
      setState(() => _isSearchingUsers = true);

      final users = await _friendService.searchUsers(keyword);

      if (!mounted) return;
      setState(() => _searchUsers = users);
    } catch (e) {
      debugPrint('searchUsers error: $e');
    } finally {
      if (mounted) {
        setState(() => _isSearchingUsers = false);
      }
    }
  }

  Future<void> _sendFriendRequest(int receiverId) async {
    final result = await _friendService.sendRequest(receiverId);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result['message'] ?? 'Đã gửi lời mời')),
    );

    await _searchUsersToAdd();
    await _loadAll();
  }

  Future<void> _acceptFriendRequest(int requestId) async {
    final result = await _friendService.acceptRequest(requestId);

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(result['message'] ?? 'Đã chấp nhận lời mời')),
    );

    await _loadAll();

    if (_searchController.text.trim().isNotEmpty) {
      await _searchUsersToAdd();
    }
  }

  String _formatTimeText(dynamic raw, dynamic isOnline) {
    if (isOnline == 1) return 'Đang hoạt động';
    if (raw == null) return 'Chưa có hoạt động';

    final time = DateTime.tryParse(raw.toString());
    if (time == null) return 'Chưa có hoạt động';

    final diff = DateTime.now().difference(time);

    if (diff.inSeconds < 30) return 'Vừa xong';
    if (diff.inMinutes < 1) return 'Vài giây trước';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';
    return '${diff.inDays} ngày trước';
  }

  String _distanceText(dynamic lat, dynamic lng) {
    if (widget.myLatitude == null ||
        widget.myLongitude == null ||
        lat == null ||
        lng == null) {
      return 'Không rõ khoảng cách';
    }

    final friendLat = double.tryParse(lat.toString());
    final friendLng = double.tryParse(lng.toString());

    if (friendLat == null || friendLng == null) {
      return 'Không rõ khoảng cách';
    }

    final meter = Geolocator.distanceBetween(
      widget.myLatitude!,
      widget.myLongitude!,
      friendLat,
      friendLng,
    );

    if (meter < 50) return 'Gần bạn';
    if (meter < 1000) return '${meter.toStringAsFixed(0)} m';
    return '${(meter / 1000).toStringAsFixed(2)} km';
  }

  Color _friendColorById(int id) {
    final colors = [
      Colors.blue,
      Colors.red,
      Colors.green,
      Colors.orange,
      Colors.purple,
      Colors.teal,
      Colors.pink,
      Colors.indigo,
    ];
    return colors[id % colors.length];
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 4),
      child: Text(
        title,
        style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
      ),
    );
  }

  Widget _buildFriendRequestItem(dynamic request) {
    final String name = request['name'] ?? 'Người dùng';
    final String email = request['email'] ?? '';
    final int requestId = int.tryParse(request['id'].toString()) ?? 0;
    final int id = int.tryParse((request['sender_id'] ?? 0).toString()) ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.orange.shade100),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: _friendColorById(id),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (email.isNotEmpty)
                  Text(email,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed:
                requestId == 0 ? null : () => _acceptFriendRequest(requestId),
            child: const Text('Chấp nhận'),
          ),
        ],
      ),
    );
  }

  Widget _buildMyFriendItem(dynamic friend) {
    final String name = friend['name'] ?? 'Người dùng';
    final String email = friend['email'] ?? '';
    final int id = int.tryParse(friend['id'].toString()) ?? 0;

    final bool isOnline = friend['is_online'] == 1;
    final String timeText = _formatTimeText(
      friend['last_seen'] ?? friend['updated_at'],
      friend['is_online'],
    );
    final String distanceText =
        _distanceText(friend['latitude'], friend['longitude']);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            backgroundColor: _friendColorById(id),
            child: Text(
              name.isNotEmpty ? name[0].toUpperCase() : 'U',
              style: const TextStyle(color: Colors.white),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                if (email.isNotEmpty)
                  Text(email,
                      style:
                          const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 4),
                Text(
                  timeText,
                  style: TextStyle(
                    fontSize: 12,
                    color: isOnline ? Colors.green : Colors.grey,
                  ),
                ),
                Text(
                  distanceText,
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          ),
          Icon(
            Icons.people,
            color: isOnline ? Colors.green : Colors.grey,
          ),
        ],
      ),
    );
  }

  Widget _buildSearchUserItem(dynamic user) {
    final String name = user['name'] ?? 'Người dùng';
    final String email = user['email'] ?? '';
    final int userId = int.tryParse(user['id'].toString()) ?? 0;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.blue.shade50,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 24,
            child: Text(name.isNotEmpty ? name[0].toUpperCase() : 'U'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.w600)),
                Text(email,
                    style:
                        const TextStyle(fontSize: 12, color: Colors.grey)),
              ],
            ),
          ),
          ElevatedButton(
            onPressed: userId == 0 ? null : () => _sendFriendRequest(userId),
            child: const Text('Thêm'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _autoRefreshTimer?.cancel();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bạn bè'),
        centerTitle: true,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _loadAll,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.person_search),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _searchController,
                            decoration: const InputDecoration(
                              hintText: 'Nhập email hoặc tên để thêm bạn',
                              border: InputBorder.none,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (_isSearchingUsers)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (_searchUsers.isNotEmpty) ...[
                    _buildSectionTitle('Kết quả tìm kiếm'),
                    ..._searchUsers.map(_buildSearchUserItem),
                    const SizedBox(height: 12),
                  ],
                  _buildSectionTitle('Lời mời kết bạn'),
                  if (_friendRequests.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text('Chưa có lời mời kết bạn'),
                    )
                  else
                    ..._friendRequests.map(_buildFriendRequestItem),
                  const SizedBox(height: 8),
                  _buildSectionTitle('Bạn bè của tôi'),
                  if (_myFriends.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Text('Chưa có bạn bè'),
                    )
                  else
                    ..._myFriends.map(_buildMyFriendItem),
                ],
              ),
            ),
    );
  }
}