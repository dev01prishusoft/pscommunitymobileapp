import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/constants/app_router.dart';
import 'package:pscommunitymobileapp/core/network/api_endpoints.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/utils/crash_reporter.dart';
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
        '@mipmap/ic_launcher',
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
            useAssetFallback: false,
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
          icon: '@mipmap/ic_launcher',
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
    final pageText = (message.data['pageText'] ?? '')
        .toString()
        .trim()
        .toLowerCase();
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

    navigateByPageSource(pageText, fallbackToHome: true);
  }

  static String _normalizePageKey(String? rawPageSource) {
    return (rawPageSource ?? '')
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[\s_-]+'), '');
  }

  /// Returns the [AppRouter] route name for a given notification/notice
  /// `pageSource` / `pageText`, or `null` if it maps to a custom page or none.
  static String? resolveRouteByPageSource(String? rawPageSource) {
    switch (_normalizePageKey(rawPageSource)) {
      case 'family':
      case 'familyareas':
        return AppRouter.familyAreas;
      case 'familytree':
        return AppRouter.familyTree;
      case 'familymembers':
        return AppRouter.familyMembers;
      case 'findmember':
        return AppRouter.findMember;
      case 'committee':
      case 'committees':
        return AppRouter.committees;
      case 'payment':
      case 'payments':
        return AppRouter.payments;
      case 'paymenthistory':
        return AppRouter.paymentHistory;
      case 'makepayment':
        return AppRouter.makePayment;
      case 'occupationdirectory':
      case 'occupation':
        return AppRouter.occupationDirectory;
      case 'matrimonial':
      case 'marriage':
        return AppRouter.marriage;
      case 'shareapp':
      case 'share':
        return AppRouter.shareApp;
      case 'samaj':
      case 'samajprofile':
      case 'samajinfo':
      case 'bankdetails':
        return AppRouter.bankDetails;
      case 'support':
      case 'customersupport':
        return AppRouter.customerSupport;
      case 'event':
      case 'events':
        return AppRouter.events;
      case 'myevent':
      case 'myevents':
        return AppRouter.myEvents;
      case 'library':
      case 'librarycategories':
        return AppRouter.libraryCategories;
      case 'advertisement':
      case 'advertisements':
        return AppRouter.advertisementList;
      case 'samajsanstha':
      case 'samajsansthas':
        return AppRouter.samajSansthas;
      case 'editprofile':
      case 'profile':
        return AppRouter.editProfile;
      case 'addfamilymember':
      case 'addmember':
        return AppRouter.addFamilyMember;
      case 'addedmembers':
        return AppRouter.addedMembers;
      case 'home':
        return AppRouter.home;
      default:
        return null;
    }
  }

  static bool _isNoticeChannelSource(String? rawPageSource) {
    final key = _normalizePageKey(rawPageSource);
    return key == 'notification' ||
        key == 'notifications' ||
        key == 'notificatiion' ||
        key == 'noticechannel';
  }

  /// Whether [rawPageSource] resolves to a valid in-app navigation target.
  static bool canNavigateByPageSource(String? rawPageSource) {
    if (_isNoticeChannelSource(rawPageSource)) return true;
    return resolveRouteByPageSource(rawPageSource) != null;
  }

  /// Navigates to the screen corresponding to [rawPageSource].
  static void navigateByPageSource(
    String? rawPageSource, {
    bool fallbackToHome = false,
  }) {
    if (_isNoticeChannelSource(rawPageSource)) {
      if (fallbackToHome) {
        Get.to<void>(() => const NoticeChannelPage());
      }
      return;
    }

    final targetRoute = resolveRouteByPageSource(rawPageSource);
    if (targetRoute != null) {
      if (Get.currentRoute == targetRoute) {
        return;
      }
      Get.toNamed<void>(targetRoute);
    } else if (fallbackToHome) {
      if (Get.currentRoute != AppRouter.home) {
        Get.offAllNamed<void>(AppRouter.home);
      }
    }
  }

  /// Shows an immediate local device notification for a Notice Board item
  /// with title, description, and optional image (local file, network URL,
  /// or bundled banner fallback).
  Future<void> showNoticeNotification({
    required int id,
    required String title,
    required String body,
    String? imagePathOrUrl,
  }) async {
    try {
      if (!_isInitialized) {
        await init();
      }

      if (Platform.isAndroid) {
        await _localNotifications
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
      }

      final resolvedImage = await _resolveNotificationImage(
        id: id,
        imagePathOrUrl: imagePathOrUrl,
      );

      final androidBitmap = resolvedImage != null
          ? ByteArrayAndroidBitmap(resolvedImage.bytes)
          : null;

      final AndroidNotificationDetails androidDetails =
          AndroidNotificationDetails(
            'high_importance_channel',
            'High Importance Notifications',
            channelDescription:
                'This channel is used for important notifications.',
            icon: '@mipmap/ic_launcher',
            importance: Importance.max,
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
                : BigTextStyleInformation(body, contentTitle: title),
          );

      final DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
        attachments: resolvedImage != null
            ? [DarwinNotificationAttachment(resolvedImage.filePath)]
            : null,
      );

      // Android NotificationManager requires a 32-bit signed int ID.
      final safeId = id & 0x7FFFFFFF;

      await _localNotifications.show(
        id: safeId,
        title: title,
        body: body,
        notificationDetails: NotificationDetails(
          android: androidDetails,
          iOS: iosDetails,
        ),
        payload: jsonEncode({'pageText': 'notice_channel'}),
      );
    } catch (e, stack) {
      CrashReporter.recordError(
        e,
        stack,
        reason: 'PushNotificationService.showNoticeNotification failed',
      );
    }
  }

  Future<({Uint8List bytes, String filePath})?> _resolveNotificationImage({
    required int id,
    String? imagePathOrUrl,
    bool useAssetFallback = true,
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

    // Fallback to bundled banner asset only when explicitly requested.
    if (bytes == null || bytes.isEmpty) {
      if (!useAssetFallback) return null;
      try {
        final assetData = await rootBundle.load(
          'assets/images/banner_logo.png',
        );
        bytes = assetData.buffer.asUint8List();
      } catch (_) {
        return null;
      }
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
