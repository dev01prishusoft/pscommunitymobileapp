import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
import 'package:pscommunitymobileapp/features/home/controllers/home_controller.dart';
import 'package:pscommunitymobileapp/features/notice_board/controllers/notice_board_controller.dart';
import 'package:pscommunitymobileapp/features/notice_board/pages/notice_channel_page.dart';

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class PushNotificationService {
  PushNotificationService(this._apiClient);

  final ApiClient _apiClient;
  final FirebaseMessaging _firebaseMessaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _localNotifications =
      FlutterLocalNotificationsPlugin();

  bool _isInitialized = false;
  RemoteMessage? _initialMessageToHandle;

  bool get hasInitialMessage => _initialMessageToHandle != null;

  void handleInitialMessage() {
    if (_initialMessageToHandle != null) {
      _handleMessageTap(_initialMessageToHandle!);
      _initialMessageToHandle = null;
    }
  }

  Future<void> init() async {
    if (_isInitialized) return;

    try {
      FirebaseMessaging.onBackgroundMessage(
        _firebaseMessagingBackgroundHandler,
      );

      const androidInitSettings = AndroidInitializationSettings(
        '@drawable/ic_notification',
      );
      const iosInitSettings = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const initSettings = InitializationSettings(
        android: androidInitSettings,
        iOS: iosInitSettings,
      );

      await _localNotifications.initialize(
        settings: initSettings,
        onDidReceiveNotificationResponse: _onNotificationTapped,
      );

      const AndroidNotificationChannel channel = AndroidNotificationChannel(
        'high_importance_channel',
        'High Importance Notifications',
        description: 'This channel is used for important notifications.',
        importance: Importance.high,
      );

      await _localNotifications
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >()
          ?.createNotificationChannel(channel);
      await _firebaseMessaging.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );
      FirebaseMessaging.onMessage.listen((RemoteMessage message) {
        if (Get.isRegistered<NoticeBoardController>()) {
          final noticeCtrl = Get.find<NoticeBoardController>();
          if (noticeCtrl.isChannelScreenOpen) {
            unawaited(noticeCtrl.fetchChannelNotices(refresh: true));
          }
          if (noticeCtrl.isBoardScreenOpen || noticeCtrl.notices.isNotEmpty) {
            unawaited(noticeCtrl.fetchNotices(refresh: true));
          }
        }
        if (Get.isRegistered<HomeController>()) {
          unawaited(Get.find<HomeController>().fetchUnreadNotificationCount());
        }
        // Show local foreground notification on Android only.
        // On iOS, setForegroundNotificationPresentationOptions already presents the banner natively.
        if (Platform.isAndroid) {
          unawaited(_showLocalNotification(message, channel));
        }
      });
      FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
        // If the Navigator is ready (app was active/in foreground), handle immediately.
        // If splash screen is still showing (app was in background), store it
        // so SplashController can consume it after the splash animation finishes.
        if (Get.currentRoute == AppRouter.postLoginSplash ||
            Get.currentRoute == AppRouter.login) {
          _initialMessageToHandle = message;
        } else {
          _handleMessageTap(message);
        }
      });
      final initialMessage = await _firebaseMessaging.getInitialMessage();
      if (initialMessage != null) {
        _initialMessageToHandle = initialMessage;
      } else {
        // When the app is terminated, FCM data-only messages are shown as LOCAL
        // notifications via flutter_local_notifications. When the user taps such
        // a local notification, the app cold-starts but getInitialMessage() is null.
        // We must check getNotificationAppLaunchDetails() instead.
        final launchDetails = await _localNotifications
            .getNotificationAppLaunchDetails();
        if (launchDetails?.didNotificationLaunchApp ?? false) {
          final payload = launchDetails?.notificationResponse?.payload;
          if (payload != null) {
            try {
              final data = jsonDecode(payload) as Map<String, dynamic>;
              _initialMessageToHandle = RemoteMessage(data: data);
            } catch (e, stack) {
              CrashReporter.recordError(
                e,
                stack,
                reason:
                    'PushNotificationService: failed to decode launch payload',
              );
            }
          }
        }
      }

      _isInitialized = true;
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'PushNotificationService.init failed',
      );
    }
  }

  Future<void> _showLocalNotification(
    RemoteMessage message,
    AndroidNotificationChannel channel,
  ) async {
    final notification = message.notification;
    final title =
        notification?.title ?? message.data['title']?.toString().trim();
    final body =
        notification?.body ??
        message.data['body']?.toString().trim() ??
        message.data['message']?.toString().trim();

    if ((title == null || title.isEmpty) && (body == null || body.isEmpty)) {
      return;
    }

    final imageUrl =
        (message.notification?.android?.imageUrl ??
                message.notification?.apple?.imageUrl ??
                message.data['imageUrl'] ??
                '')
            .toString()
            .trim();

    final notifId = (notification?.hashCode ?? message.hashCode) & 0x7FFFFFFF;
    final resolvedImage = imageUrl.isNotEmpty
        ? await _resolveNotificationImage(
            id: notifId,
            imagePathOrUrl: imageUrl,
          )
        : null;

    final androidBitmap = resolvedImage != null
        ? FilePathAndroidBitmap(resolvedImage.filePath)
        : null;

    await _localNotifications.show(
      id: notifId,
      title: title,
      body: body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          channel.id,
          channel.name,
          channelDescription: channel.description,
          icon: '@drawable/ic_notification',
          importance: Importance.high,
          priority: Priority.high,
          largeIcon: androidBitmap,
          styleInformation: androidBitmap != null
              ? BigPictureStyleInformation(
                  androidBitmap,
                  largeIcon: androidBitmap,
                  hideExpandedLargeIcon: true,
                  contentTitle: title,
                  summaryText: body,
                )
              : BigTextStyleInformation(body ?? '', contentTitle: title,
                ),
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
          attachments: resolvedImage != null
              ? [DarwinNotificationAttachment(resolvedImage.filePath)]
              : null,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  void _onNotificationTapped(NotificationResponse response) {
    if (response.payload != null) {
      try {
        final data = jsonDecode(response.payload!) as Map<String, dynamic>;
        final message = RemoteMessage(data: data);
        _handleMessageTap(message);
      } catch (e, stack) {
        CrashReporter.recordError(
          e,
          stack,
          reason:
              'PushNotificationService: failed to decode tapped notification payload',
        );
      }
    }
  }

  void _handleMessageTap(RemoteMessage message) async {
    final String memberNotificationId =
        message.data['memberNotificationId']?.toString() ?? '';

    if (memberNotificationId.isNotEmpty && memberNotificationId != 'null') {
      final id = int.tryParse(memberNotificationId);
      if (id != null) {
        // Fire and forget — we don't block navigation on marking a notification read
        Future(() async {
          try {
            await _apiClient.post(
              ApiEndpoints.markNotificationRead(id),
              cancelToken: CancelToken(),
            );
          } catch (e, stack) {
            CrashReporter.recordError(
              e,
              stack,
              reason:
                  'PushNotificationService: failed to mark notification read ($id)',
            );
          }
        });
      }
    }

    if (Get.currentRoute != '/NoticeChannelPage') {
      Get.to<void>(() => const NoticeChannelPage());
    }
  }

  Future<({Uint8List bytes, String filePath})?> _resolveNotificationImage({
    required int id,
    String? imagePathOrUrl,
  }) async {
    Uint8List? bytes;
    final src = (imagePathOrUrl ?? '').trim();

    if (src.isNotEmpty) {
      if (!src.startsWith('http://') && !src.startsWith('https://')) {
        final file = File(src);
        if (file.existsSync()) {
          bytes = await file.readAsBytes();
          if (bytes.isNotEmpty) {
            return (bytes: bytes, filePath: file.path);
          }
        }
      } else {
        try {
          final dio = Dio(
            BaseOptions(
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 12),
              followRedirects: true,
            ),
          );
          final response = await dio.get<List<int>>(
            src,
            options: Options(responseType: ResponseType.bytes),
          );
          final data = response.data;
          if (data != null && data.isNotEmpty) {
            bytes = Uint8List.fromList(data);
          }
        } catch (_) {}
      }
    }

    if (bytes == null || bytes.isEmpty) {
      return null;
    }

    try {
      final safeId = id & 0x7FFFFFFF;
      final outFile = File(
        '${Directory.systemTemp.path}/notice_notif_$safeId.png',
      );
      await outFile.writeAsBytes(bytes, flush: true);
      return (bytes: bytes, filePath: outFile.path);
    } catch (_) {
      return null;
    }
  }

  Future<void> requestNotificationPermissions() async {
    try {
      await _firebaseMessaging.requestPermission(
        alert: true,
        announcement: false,
        badge: true,
        carPlay: false,
        criticalAlert: false,
        provisional: false,
        sound: true,
      );
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'PushNotificationService.requestNotificationPermissions failed',
      );
    }
  }
}
