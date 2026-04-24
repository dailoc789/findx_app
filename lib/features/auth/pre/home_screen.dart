import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:http/http.dart' as http;

import '../../../app/routes.dart';
import '../data/auth_service.dart';
import '../data/friend_map_model.dart';
import '../data/friend_service.dart';
import '../data/map_service.dart';
import 'friend_screen.dart';
import 'profile_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with WidgetsBindingObserver {
  final AuthService _authService = AuthService();
  final FriendService _friendService = FriendService();
  final MapService _mapService = MapService();

  final TextEditingController _searchController = TextEditingController();

  GoogleMapController? _mapController;
  Position? _myPosition;
  Map<String, dynamic>? _user;

  List<FriendMapModel> _friends = [];
  List<dynamic> _friendRequests = [];
  Set<Marker> _markers = {};

  StreamSubscription<Position>? _positionStream;
  Timer? _searchDebounce;
  Timer? _refreshTimer;

  bool _isLoading = true;
  bool _isFollowingUser = true;
  bool _isMovingToMyLocation = false;

  int _currentIndex = 0;
  int? _followedFriendId;

  final Map<int, LatLng> _friendAnimatedPositions = {};
  final Map<int, Timer> _friendAnimationTimers = {};

  static const double _fallbackLat = 10.7769;
  static const double _fallbackLng = 106.7009;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    _loadAll();

    _searchController.addListener(() {
      _searchDebounce?.cancel();
      _searchDebounce = Timer(const Duration(milliseconds: 500), () {
        _loadFriendsOnMap();
      });
    });

    _refreshTimer = Timer.periodic(const Duration(seconds: 10), (_) async {
      if (!mounted) return;
      await _loadFriendRequests();
      await _loadFriendsOnMap();
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _mapService.setOffline();
    }
  }

  Future<void> _loadAll() async {
    await _loadUser();

    if (_user != null && _user!['id'] != null) {
      _mapService.connectSocket(_user!['id']);
      _listenSocketEvents();
    }

    if (mounted) {
      setState(() => _isLoading = false);
    }

    await _getMyLocation();
    await _loadFriendRequests();
    await _loadFriendsOnMap();
    _startFollowUser();
  }

  Future<void> _loadUser() async {
    final user = await _authService.getCurrentUser();
    debugPrint('CURRENT USER IN APP = $user');

    if (!mounted) return;
    setState(() => _user = user);
  }

  void _listenSocketEvents() {
    _mapService.socket?.off('new_friend_request');
    _mapService.socket?.off('friend_request_accepted');
    _mapService.socket?.off('friend_list_updated');
    _mapService.socket?.off('friend_location_updated');
    _mapService.socket?.off('friend_offline');

    _mapService.socket?.on('new_friend_request', (_) async {
      await _loadFriendRequests();

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Bạn có lời mời kết bạn mới')),
      );
    });

    _mapService.socket?.on('friend_request_accepted', (_) async {
      await _loadFriendRequests();
      await _loadFriendsOnMap();
    });

    _mapService.socket?.on('friend_list_updated', (_) async {
      await _loadFriendRequests();
      await _loadFriendsOnMap();
    });

    _mapService.socket?.on('friend_location_updated', (data) async {
      try {
        final friendId = int.tryParse(data['userId'].toString());
        final lat = double.tryParse(data['latitude'].toString());
        final lng = double.tryParse(data['longitude'].toString());

        if (friendId == null || lat == null || lng == null) return;

        final index = _friends.indexWhere((f) => f.id == friendId);
        if (index == -1) {
          await _loadFriendsOnMap();
          return;
        }

        final oldFriend = _friends[index];
        final newFriend = oldFriend.copyWith(
          latitude: lat,
          longitude: lng,
          isOnline: 1,
          updatedAt:
              data['updated_at']?.toString() ?? DateTime.now().toIso8601String(),
          lastSeen:
              data['last_seen']?.toString() ?? DateTime.now().toIso8601String(),
        );

        setState(() {
          _friends[index] = newFriend;
        });

        await _animateFriendMarker(oldFriend, newFriend);
      } catch (e) {
        debugPrint('friend_location_updated error: $e');
      }
    });

    _mapService.socket?.on('friend_offline', (data) async {
      try {
        final friendId = int.tryParse(data['userId'].toString());
        if (friendId == null) return;

        final index = _friends.indexWhere((f) => f.id == friendId);
        if (index == -1) {
          await _loadFriendsOnMap();
          return;
        }

        final updated = _friends[index].copyWith(
          isOnline: 0,
          lastSeen:
              data['last_seen']?.toString() ?? DateTime.now().toIso8601String(),
        );

        setState(() {
          _friends[index] = updated;
        });

        await _buildMarkers();
      } catch (e) {
        debugPrint('friend_offline error: $e');
      }
    });
  }

  Future<void> _getMyLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();

      if (!serviceEnabled) {
        _setFallbackLocation();
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        _setFallbackLocation();
        return;
      }

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() => _myPosition = pos);

      await _mapService.updateLocation(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );

      await _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(
          LatLng(pos.latitude, pos.longitude),
          16,
        ),
      );

      await _buildMarkers();
    } catch (e) {
      debugPrint('_getMyLocation error: $e');
      _setFallbackLocation();
    }
  }

  void _startFollowUser() {
    _positionStream?.cancel();

    _positionStream = Geolocator.getPositionStream(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
        distanceFilter: 5,
      ),
    ).listen((Position pos) async {
      if (!mounted) return;

      setState(() => _myPosition = pos);

      if (_isFollowingUser && !_isMovingToMyLocation) {
        _mapController?.animateCamera(
          CameraUpdate.newLatLng(
            LatLng(pos.latitude, pos.longitude),
          ),
        );
      }

      await _mapService.updateLocation(
        latitude: pos.latitude,
        longitude: pos.longitude,
      );
    });
  }

  void _setFallbackLocation() {
    final fake = Position(
      latitude: _fallbackLat,
      longitude: _fallbackLng,
      timestamp: DateTime.now(),
      accuracy: 1,
      altitude: 0,
      altitudeAccuracy: 1,
      heading: 0,
      headingAccuracy: 1,
      speed: 0,
      speedAccuracy: 1,
    );

    if (!mounted) return;
    setState(() => _myPosition = fake);
  }

  Future<void> _loadFriendRequests() async {
    try {
      final data = await _friendService.getRequests();

      if (!mounted) return;
      setState(() => _friendRequests = data);
    } catch (e) {
      debugPrint('_loadFriendRequests error: $e');
    }
  }

  Future<void> _loadFriendsOnMap() async {
    try {
      final keyword = _searchController.text.trim();

      final friends = keyword.isEmpty
          ? await _mapService.getFriendsMap()
          : await _mapService.searchFriends(keyword);

      if (!mounted) return;

      setState(() => _friends = friends);

      for (final f in _friends) {
        if (f.latitude != null && f.longitude != null) {
          _friendAnimatedPositions[f.id] = LatLng(f.latitude!, f.longitude!);
        }
      }

      await _buildMarkers();
    } catch (e) {
      debugPrint('_loadFriendsOnMap error: $e');
    }
  }

  Future<void> _goToMyLocation() async {
    try {
      _isMovingToMyLocation = true;

      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );

      if (!mounted) return;

      setState(() {
        _myPosition = pos;
        _isFollowingUser = true;
        _followedFriendId = null;
      });

      await _mapController?.animateCamera(
        CameraUpdate.newCameraPosition(
          CameraPosition(
            target: LatLng(pos.latitude, pos.longitude),
            zoom: 18,
          ),
        ),
      );
    } catch (e) {
      debugPrint('_goToMyLocation error: $e');
    } finally {
      _isMovingToMyLocation = false;
    }
  }

  Future<void> _focusFriend(FriendMapModel friend) async {
    if (friend.latitude == null || friend.longitude == null) return;

    setState(() {
      _followedFriendId = friend.id;
      _isFollowingUser = false;
    });

    await _mapController?.animateCamera(
      CameraUpdate.newLatLngZoom(
        LatLng(friend.latitude!, friend.longitude!),
        17,
      ),
    );
  }

  String _formatLastSeen(FriendMapModel f) {
    if (f.isOnline == 1) return 'Đang online';

    final rawTime = f.lastSeen ?? f.updatedAt;

    if (rawTime == null || rawTime.isEmpty) return 'Offline';

    final time = DateTime.tryParse(rawTime);

    if (time == null) return 'Offline';

    final diff = DateTime.now().difference(time);

    if (diff.inSeconds < 30) return 'Vừa xong';
    if (diff.inMinutes < 1) return 'Vài giây trước';
    if (diff.inMinutes < 60) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} giờ trước';

    return '${diff.inDays} ngày trước';
  }

  String _distanceFromMe(FriendMapModel f) {
    final latLng = _friendAnimatedPositions[f.id];

    if (_myPosition == null || latLng == null) return 'Không rõ khoảng cách';

    final meter = Geolocator.distanceBetween(
      _myPosition!.latitude,
      _myPosition!.longitude,
      latLng.latitude,
      latLng.longitude,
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

  Future<Uint8List?> _downloadImageBytes(String imageUrl) async {
    try {
      final response = await http.get(Uri.parse(imageUrl));

      if (response.statusCode == 200) {
        return response.bodyBytes;
      }

      return null;
    } catch (_) {
      return null;
    }
  }

  Future<BitmapDescriptor> _createAvatarMarker(FriendMapModel friend) async {
    const double size = 90;
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder);

    const center = Offset(size / 2, size / 2);
    const radius = 30.0;

    bool hasRealImage = false;

    if (friend.avatar != null && friend.avatar!.trim().isNotEmpty) {
      final imageBytes = await _downloadImageBytes(friend.avatar!.trim());

      if (imageBytes != null) {
        try {
          final codec = await ui.instantiateImageCodec(
            imageBytes,
            targetWidth: size.toInt(),
            targetHeight: size.toInt(),
          );

          final frame = await codec.getNextFrame();

          final path = Path()
            ..addOval(
              Rect.fromCircle(
                center: center,
                radius: radius,
              ),
            );

          canvas.save();
          canvas.clipPath(path);

          paintImage(
            canvas: canvas,
            rect: Rect.fromCircle(
              center: center,
              radius: radius,
            ),
            image: frame.image,
            fit: BoxFit.cover,
          );

          canvas.restore();

          hasRealImage = true;
        } catch (_) {
          hasRealImage = false;
        }
      }
    }

    if (!hasRealImage) {
      final paint = Paint()..color = _friendColorById(friend.id);
      canvas.drawCircle(center, radius, paint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: friend.name.isNotEmpty ? friend.name[0].toUpperCase() : 'U',
          style: const TextStyle(
            color: Colors.white,
            fontSize: 22,
            fontWeight: FontWeight.bold,
          ),
        ),
        textDirection: TextDirection.ltr,
      );

      textPainter.layout();

      textPainter.paint(
        canvas,
        Offset(
          center.dx - textPainter.width / 2,
          center.dy - textPainter.height / 2,
        ),
      );
    }

    final borderPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5;

    canvas.drawCircle(center, radius, borderPaint);

    final onlinePaint = Paint()
      ..color = friend.isOnline == 1 ? Colors.green : Colors.grey;

    final onlineBorder = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;

    canvas.drawCircle(const Offset(66, 66), 8, onlinePaint);
    canvas.drawCircle(const Offset(66, 66), 8, onlineBorder);

    final image =
        await recorder.endRecording().toImage(size.toInt(), size.toInt());

    final data = await image.toByteData(format: ui.ImageByteFormat.png);

    return BitmapDescriptor.bytes(data!.buffer.asUint8List());
  }

  Future<void> _animateFriendMarker(
    FriendMapModel oldFriend,
    FriendMapModel newFriend,
  ) async {
    if (newFriend.latitude == null || newFriend.longitude == null) {
      await _buildMarkers();
      return;
    }

    final start = _friendAnimatedPositions[newFriend.id] ??
        (oldFriend.latitude != null && oldFriend.longitude != null
            ? LatLng(oldFriend.latitude!, oldFriend.longitude!)
            : LatLng(newFriend.latitude!, newFriend.longitude!));

    final end = LatLng(
      newFriend.latitude!,
      newFriend.longitude!,
    );

    _friendAnimationTimers[newFriend.id]?.cancel();

    const totalSteps = 12;
    var currentStep = 0;

    final timer =
        Timer.periodic(const Duration(milliseconds: 80), (timer) async {
      currentStep++;

      final t = currentStep / totalSteps;

      final lat = start.latitude + (end.latitude - start.latitude) * t;
      final lng = start.longitude + (end.longitude - start.longitude) * t;

      _friendAnimatedPositions[newFriend.id] = LatLng(lat, lng);

      if (mounted) {
        await _buildMarkers();
      }

      if (_followedFriendId == newFriend.id) {
        await _mapController?.animateCamera(
          CameraUpdate.newLatLng(
            LatLng(lat, lng),
          ),
        );
      }

      if (currentStep >= totalSteps) {
        _friendAnimatedPositions[newFriend.id] = end;
        timer.cancel();
      }
    });

    _friendAnimationTimers[newFriend.id] = timer;
  }

  Future<void> _buildMarkers() async {
    final Set<Marker> newMarkers = {};

    for (final f in _friends) {
      LatLng? latLng = _friendAnimatedPositions[f.id];

      if (latLng == null && f.latitude != null && f.longitude != null) {
        latLng = LatLng(f.latitude!, f.longitude!);
        _friendAnimatedPositions[f.id] = latLng;
      }

      if (latLng != null) {
        final icon = await _createAvatarMarker(f);

        newMarkers.add(
          Marker(
            markerId: MarkerId('f_${f.id}'),
            position: latLng,
            icon: icon,
            infoWindow: InfoWindow(
              title: f.name,
              snippet: '${_formatLastSeen(f)} • ${_distanceFromMe(f)}',
            ),
            onTap: () => _focusFriend(f),
          ),
        );
      }
    }

    if (!mounted) return;

    setState(() => _markers = newMarkers);
  }

  void _openFriendScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FriendScreen(
          myLatitude: _myPosition?.latitude,
          myLongitude: _myPosition?.longitude,
        ),
      ),
    ).then((_) async {
      await _loadFriendRequests();
      await _loadFriendsOnMap();
    });
  }

  void _openProfileScreen() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => const ProfileScreen(),
      ),
    ).then((_) async {
      await _loadFriendsOnMap();
    });
  }

  Future<void> _logout() async {
    try {
      await _mapService.setOffline();
    } catch (_) {}

    _mapService.disconnectSocket();

    await _authService.logout();

    if (!mounted) return;

    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.login,
      (route) => false,
    );
  }

  Widget _buildFloatingNavBar() {
    return Container(
      height: 82,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(30),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.18),
            blurRadius: 24,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _navItem(
            index: 0,
            icon: Icons.map_rounded,
            label: 'Map',
          ),
          _navItem(
            index: 1,
            icon: Icons.people_alt_rounded,
            label: 'Bạn bè',
            badgeCount: _friendRequests.length,
          ),
          _navItem(
            index: 2,
            icon: Icons.person_rounded,
            label: 'Profile',
          ),
        ],
      ),
    );
  }

  Widget _navItem({
    required int index,
    required IconData icon,
    required String label,
    int badgeCount = 0,
  }) {
    final bool active = _currentIndex == index;

    return GestureDetector(
      onTap: () async {
        if (index == 1) {
          _openFriendScreen();
          return;
        }

        if (index == 2) {
          _openProfileScreen();
          return;
        }

        setState(() => _currentIndex = index);

        if (index == 0) {
          await _loadFriendsOnMap();
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        padding: EdgeInsets.symmetric(
          horizontal: active ? 18 : 10,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: active ? Colors.deepPurple.withOpacity(0.10) : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                AnimatedScale(
                  scale: active ? 1.18 : 1.0,
                  duration: const Duration(milliseconds: 260),
                  child: Icon(
                    icon,
                    color: active ? Colors.deepPurple : Colors.grey.shade600,
                    size: 26,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: active ? FontWeight.bold : FontWeight.w500,
                    color: active ? Colors.deepPurple : Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 3),
                AnimatedContainer(
                  duration: const Duration(milliseconds: 260),
                  width: active ? 18 : 0,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Colors.deepPurple,
                    borderRadius: BorderRadius.circular(20),
                  ),
                ),
              ],
            ),
            if (badgeCount > 0)
              Positioned(
                right: -6,
                top: -4,
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                  constraints: const BoxConstraints(
                    minWidth: 18,
                    minHeight: 18,
                  ),
                  child: Text(
                    badgeCount > 9 ? '9+' : badgeCount.toString(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Row(
        children: [
          Icon(
            Icons.search_rounded,
            color: Colors.grey.shade600,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'Tìm bạn trên map...',
                border: InputBorder.none,
              ),
            ),
          ),
          IconButton(
            onPressed: _openFriendScreen,
            icon: Icon(
              Icons.people_alt_rounded,
              color: Colors.grey.shade700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMapActions() {
    return Positioned(
      bottom: 128,
      right: 16,
      child: Column(
        children: [
          if (_followedFriendId != null)
            Container(
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.12),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: IconButton(
                onPressed: () {
                  setState(() {
                    _followedFriendId = null;
                  });
                },
                icon: const Icon(Icons.close_rounded),
              ),
            ),
          FloatingActionButton(
            heroTag: 'btn_my_location',
            mini: true,
            backgroundColor: Colors.white,
            elevation: 4,
            onPressed: _goToMyLocation,
            child: const Icon(
              Icons.my_location_rounded,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          FloatingActionButton(
            heroTag: 'btn_logout',
            mini: true,
            backgroundColor: const Color(0xFFEDE7F6),
            elevation: 4,
            onPressed: _logout,
            child: const Icon(
              Icons.logout_rounded,
              color: Colors.deepPurple,
            ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);

    _positionStream?.cancel();
    _searchDebounce?.cancel();
    _refreshTimer?.cancel();
    _searchController.dispose();

    for (final timer in _friendAnimationTimers.values) {
      timer.cancel();
    }

    _friendAnimationTimers.clear();
    _mapService.disconnectSocket();

    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final camera = CameraPosition(
      target: LatLng(
        _myPosition?.latitude ?? _fallbackLat,
        _myPosition?.longitude ?? _fallbackLng,
      ),
      zoom: 15,
    );

    return Scaffold(
      extendBody: true,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
              children: [
                GoogleMap(
                  initialCameraPosition: camera,
                  myLocationEnabled: true,
                  myLocationButtonEnabled: false,
                  zoomControlsEnabled: false,
                  markers: _markers,
                  onMapCreated: (c) => _mapController = c,
                  onCameraMoveStarted: () {
                    if (_isMovingToMyLocation) return;

                    _isFollowingUser = false;
                    _followedFriendId = null;
                  },
                ),
                Positioned(
                  top: 42,
                  left: 16,
                  right: 16,
                  child: _buildSearchBar(),
                ),
                _buildMapActions(),
                Positioned(
                  left: 18,
                  right: 18,
                  bottom: 18,
                  child: SafeArea(
                    top: false,
                    child: _buildFloatingNavBar(),
                  ),
                ),
              ],
            ),
    );
  }
}