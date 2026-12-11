import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';

@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  debugPrint('FCM Background message: ${message.messageId}');
}

class AppNotificationItem {
  const AppNotificationItem({
    required this.id,
    required this.title,
    required this.body,
    required this.timestamp,
    this.isRead = false,
  });

  final String id;
  final String title;
  final String body;
  final DateTime timestamp;
  final bool isRead;

  AppNotificationItem copyWith({bool? isRead}) {
    return AppNotificationItem(
      id: id,
      title: title,
      body: body,
      timestamp: timestamp,
      isRead: isRead ?? this.isRead,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'body': body,
        'timestamp': timestamp.toIso8601String(),
        'isRead': isRead,
      };

  factory AppNotificationItem.fromJson(Map<String, dynamic> json) {
    return AppNotificationItem(
      id: (json['id'] ?? '').toString(),
      title: (json['title'] ?? '').toString(),
      body: (json['body'] ?? '').toString(),
      timestamp: DateTime.tryParse((json['timestamp'] ?? '').toString()) ??
          DateTime.now(),
      isRead: json['isRead'] == true,
    );
  }
}

class NotificationService extends ChangeNotifier {
  NotificationService._();
  static final NotificationService instance = NotificationService._();

  static const String _storageKey = 'app_notifications_v1';
  static const String _channelId = 'tech_store_channel';
  static const String _channelName = 'Notificaciones de Tienda';
  static const String _channelDescription =
      'Alertas de compras, pedidos y actualizaciones de productos';

  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  StreamSubscription<String>? _tokenSub;
  StreamSubscription<RemoteMessage>? _messageSub;

  String? _fcmToken;
  AuthorizationStatus _permissionStatus = AuthorizationStatus.notDetermined;
  bool _initialized = false;
  List<AppNotificationItem> _items = [];

  String? get fcmToken => _fcmToken;
  AuthorizationStatus get permissionStatus => _permissionStatus;
  bool get isInitialized => _initialized;
  List<AppNotificationItem> get items => List.unmodifiable(_items);
  int get unreadCount => _items.where((e) => !e.isRead).length;

  Future<void> initialize() async {
    if (_initialized) return;
    await _loadSavedNotifications();

    const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinInit = DarwinInitializationSettings();
    const initSettings = InitializationSettings(
      android: androidInit,
      iOS: darwinInit,
      macOS: darwinInit,
    );

    await _localNotifications.initialize(settings: initSettings);

    if (!kIsWeb && defaultTargetPlatform == TargetPlatform.android) {
      final androidPlugin =
          _localNotifications.resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          _channelId,
          _channelName,
          description: _channelDescription,
          importance: Importance.high,
        ),
      );
      await androidPlugin?.requestNotificationsPermission();
    }

    try {
      FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
      final messaging = FirebaseMessaging.instance;
      final settings = await messaging.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      _permissionStatus = settings.authorizationStatus;

      _tokenSub?.cancel();
      _tokenSub = messaging.onRegistered.listen((token) {
        _fcmToken = token;
        notifyListeners();
      });

      await messaging.register();

      _messageSub?.cancel();
      _messageSub = FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        final title = message.notification?.title ?? 'Nueva notificación';
        final body = message.notification?.body ??
            (message.data['body']?.toString() ?? 'Tienes una actualización.');
        showLocalNotification(title: title, body: body);
      });
    } catch (e) {
      debugPrint('Error inicializando FCM: $e');
    }

    _initialized = true;
    notifyListeners();
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    final id = DateTime.now().millisecondsSinceEpoch.remainder(100000);

    const androidDetails = AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
    );
    const darwinDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: darwinDetails,
      macOS: darwinDetails,
    );

    try {
      await _localNotifications.show(
        id: id,
        title: title,
        body: body,
        notificationDetails: details,
        payload: payload,
      );
    } catch (e) {
      debugPrint('Error mostrando notificación local: $e');
    }

    final item = AppNotificationItem(
      id: '${DateTime.now().microsecondsSinceEpoch}',
      title: title,
      body: body,
      timestamp: DateTime.now(),
    );
    _items = [item, ..._items].take(30).toList();
    await _persistNotifications();
    notifyListeners();
  }

  Future<void> markAllAsRead() async {
    _items = _items.map((e) => e.copyWith(isRead: true)).toList();
    await _persistNotifications();
    notifyListeners();
  }

  Future<void> clearAll() async {
    _items = [];
    await _persistNotifications();
    notifyListeners();
  }

  Future<void> _loadSavedNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _items = list
          .whereType<Map<String, dynamic>>()
          .map(AppNotificationItem.fromJson)
          .toList();
    } catch (_) {
      _items = [];
    }
  }

  Future<void> _persistNotifications() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_items.map((e) => e.toJson()).toList());
    await prefs.setString(_storageKey, encoded);
  }

  @override
  void dispose() {
    _tokenSub?.cancel();
    _messageSub?.cancel();
    super.dispose();
  }
}
