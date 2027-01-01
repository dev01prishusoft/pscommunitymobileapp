import 'dart:async';

import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:get/get.dart';
import 'package:pscommunitymobileapp/core/auth/auth_state.dart';
import 'package:pscommunitymobileapp/core/constants/app_environment.dart';
import 'package:pscommunitymobileapp/core/services/firebase_database_service.dart';
import 'package:pscommunitymobileapp/core/localization/localization_service.dart';
import 'package:pscommunitymobileapp/core/network/api_client.dart';
import 'package:pscommunitymobileapp/core/network/connectivity_service.dart';
import 'package:pscommunitymobileapp/core/services/app_setting_service.dart';
import 'package:pscommunitymobileapp/core/services/global_network_error_service.dart';
import 'package:pscommunitymobileapp/core/module_permission/module_permission.dart';
import 'package:pscommunitymobileapp/core/services/push_notification_service.dart';
import 'package:pscommunitymobileapp/core/utils/device_identity.dart';
import 'package:pscommunitymobileapp/core/utils/secure_storage_service.dart';
import 'package:pscommunitymobileapp/core/utils/token_manager.dart';
import 'package:pscommunitymobileapp/core/theme/app_theme.dart';
import 'package:pscommunitymobileapp/features/auth/repositories/auth_repository_impl.dart';
import 'package:pscommunitymobileapp/features/auth/repositories/login_usecase.dart';
import 'package:pscommunitymobileapp/features/auth/controllers/reset_password_controller.dart';
import 'package:pscommunitymobileapp/features/business/repositories/business_repository_impl.dart';
import 'package:pscommunitymobileapp/features/business/controllers/business_controller.dart';
import 'package:pscommunitymobileapp/features/committee/repositories/committee_repository_impl.dart';
import 'package:pscommunitymobileapp/features/committee/controllers/committee_controller.dart';
import 'package:pscommunitymobileapp/features/events/controllers/event_registration_controller.dart';
import 'package:pscommunitymobileapp/features/events/controllers/events_controller.dart';
import 'package:pscommunitymobileapp/features/events/controllers/my_events_controller.dart';
import 'package:pscommunitymobileapp/features/events/repositories/events_repositories.dart';
import 'package:pscommunitymobileapp/features/events/repositories/events_repository_impl.dart';
import 'package:pscommunitymobileapp/features/family/repositories/family_repository.dart';
import 'package:pscommunitymobileapp/features/family/repositories/family_repository_impl.dart';
import 'package:pscommunitymobileapp/features/family/controllers/family_controller.dart';
import 'package:pscommunitymobileapp/features/home/controllers/home_controller.dart';
import 'package:pscommunitymobileapp/features/home/controllers/share_controller.dart';
import 'package:pscommunitymobileapp/features/marriage/repositories/marriage_repository_impl.dart';
import 'package:pscommunitymobileapp/features/marriage/controllers/marriage_controller.dart';
import 'package:pscommunitymobileapp/features/member/repositories/member_repository_impl.dart';
import 'package:pscommunitymobileapp/features/member/controllers/find_member_controller.dart';
import 'package:pscommunitymobileapp/features/occupation/repositories/occupation_repository_impl.dart';
import 'package:pscommunitymobileapp/features/occupation/controllers/occupation_controller.dart';
import 'package:pscommunitymobileapp/features/payment/repositories/payment_repository_impl.dart';
import 'package:pscommunitymobileapp/features/payment/repositories/payment_repository.dart';
import 'package:pscommunitymobileapp/features/payment/controllers/payment_controller.dart';
import 'package:pscommunitymobileapp/features/samaj/repositories/samaj_repository_impl.dart';
import 'package:pscommunitymobileapp/features/samaj/controllers/bank_account_controller.dart';
import 'package:pscommunitymobileapp/features/samaj/controllers/samaj_controller.dart';
import 'package:pscommunitymobileapp/features/splash/controllers/splash_controller.dart';
import 'package:pscommunitymobileapp/features/support/controller/support_controller.dart';
import 'package:pscommunitymobileapp/features/advertisement/services/sdui_ad_repository.dart';
import 'package:pscommunitymobileapp/features/advertisement/services/sdui_ad_service.dart';

import 'package:pscommunitymobileapp/features/library/controllers/library_controller.dart';
import 'package:pscommunitymobileapp/features/library/repositories/library_repository.dart';
import 'package:pscommunitymobileapp/features/library/repositories/library_repository_impl.dart';
import 'package:pscommunitymobileapp/features/notice_board/controllers/notice_board_controller.dart';
import 'package:pscommunitymobileapp/features/notice_board/repositories/notice_board_repository.dart';
import 'package:pscommunitymobileapp/features/notice_board/repositories/notice_board_repository_impl.dart';
import 'package:pscommunitymobileapp/features/wadi_booking/controllers/wadi_booking_controller.dart';
import 'package:pscommunitymobileapp/features/wadi_booking/repositories/wadi_booking_repository.dart';
import 'package:pscommunitymobileapp/features/wadi_booking/repositories/wadi_booking_repository_impl.dart';

class DI {
  static Future<void> bootstrap() async {
    try {
      await Future(() async {
        final firebaseDatabaseService = FirebaseDatabaseService();
        Get.put(firebaseDatabaseService, permanent: true);
        final secureStorage = SecureStorageService();
        Get.put(secureStorage, permanent: true);
        await AppEnvironment.init(
          firebaseService: firebaseDatabaseService,
          secureStorage: secureStorage,
        );
        final tokenManager = TokenManager(secureStorage);
        await tokenManager.bootstrap();

        AppColors.updateColors(
          tokenManager.authState.value.primaryColor,
          tokenManager.authState.value.secondaryColor,
        );

        Get.put(tokenManager, permanent: true);

        final modulePermissionStorage = ModulePermissionStorage(secureStorage);
        Get.put(modulePermissionStorage, permanent: true);
        final modulePermissionService = ModulePermissionService(
          storage: modulePermissionStorage,
        );
        await modulePermissionService.bootstrap();
        Get.put(modulePermissionService, permanent: true);

        final connectivityPlugin = Connectivity();
        final connectivity = ConnectivityService(
          connectivity: connectivityPlugin,
        );
        Get.put(connectivity, permanent: true);

        final globalNetworkErrorService = GlobalNetworkErrorService(connectivity);
        Get.put(globalNetworkErrorService, permanent: true);

        final authState = AuthState(tokenManager);
        Get.put(authState, permanent: true);
        
        final deviceIdentity = DeviceIdentity(secureStorage);
        Get.put(deviceIdentity, permanent: true);

        final apiClient = ApiClient(
          tokenManager: tokenManager,
          connectivity: connectivity,
          onAuthFailure: authState.logoutAndRedirect,
          deviceIdentity: deviceIdentity,
        );
        Get.put(apiClient, permanent: true);

        modulePermissionService.attachApiClient(apiClient);

        final appSettingService = AppSettingService(apiClient);
        Get.put(appSettingService, permanent: true);

        final localization = LocalizationService(secureStorage);
        await localization.bootstrap();
        Get.put(localization, permanent: true);
        final authRepository = AuthRepositoryImpl(
          apiClient,
          tokenManager,
          modulePermissionService,
        );
        final loginUseCase = LoginUseCase(authRepository);
        Get.put(loginUseCase, permanent: true);
        Get.lazyPut(() => ResetPasswordController(authRepository), fenix: true);
        Get.lazyPut(() => SplashController(), fenix: true);
        final memberRepository = MemberRepositoryImpl(apiClient);
        final familyRepository = FamilyRepositoryImpl(apiClient);
        Get.put<FamilyRepository>(familyRepository, permanent: true);
        Get.lazyPut(() => FamilyController(familyRepository), fenix: true);
        Get.lazyPut(
          () => FindMemberController(memberRepository, familyRepository),
          fenix: true,
        );
        final marriageRepository = MarriageRepositoryImpl(apiClient);
        Get.lazyPut(
          () => MarriageController(
            marriageRepository,
            memberRepository,
            familyRepository,
          ),
          fenix: true,
        );
        final committeeRepository = CommitteeRepositoryImpl(apiClient);
        Get.lazyPut(
          () => CommitteeController(committeeRepository),
          fenix: true,
        );
        final occupationRepository = OccupationRepositoryImpl(apiClient);
        Get.lazyPut(
          () => OccupationController(occupationRepository, familyRepository),
          fenix: true,
        );
        final PaymentRepository paymentRepository = PaymentRepositoryImpl(
          apiClient,
        );
        Get.lazyPut(() => PaymentController(paymentRepository), fenix: true);
        final businessRepository = BusinessRepositoryImpl(apiClient);
        Get.lazyPut(() => BusinessController(businessRepository), fenix: true);
        final samajRepository = SamajRepositoryImpl(apiClient);
        final samajController = Get.put(
          SamajController(samajRepository),
          permanent: true,
        );

        Get.lazyPut(() => BankAccountController(samajRepository), fenix: true);
        Get.lazyPut(() => SupportController(apiClient), fenix: true);
        Get.lazyPut(() => HomeController(), fenix: true);
        Get.lazyPut(() => ShareController(apiClient), fenix: true);
        final eventsRepository = EventsRepositoryImpl(apiClient);
        Get.lazyPut<EventsRepositories>(() => eventsRepository, fenix: true);
        Get.lazyPut(() => EventsController(eventsRepository), fenix: true);
        Get.lazyPut(
          () => EventRegistrationController(repository: eventsRepository),
          fenix: true,
        );
        Get.lazyPut(() => MyEventsController(eventsRepository), fenix: true);

        final pushNotificationService = PushNotificationService(apiClient);
        await pushNotificationService.init();
        Get.put(pushNotificationService, permanent: true);

        final sduiAdRepository = SduiAdRepository(apiClient);
        Get.put<SduiAdRepository>(sduiAdRepository, permanent: true);

        final sduiAdService = SduiAdService(sduiAdRepository);
        await sduiAdService.init();
        Get.put<SduiAdService>(sduiAdService, permanent: true);

        final libraryRepository = LibraryRepositoryImpl(apiClient);
        Get.lazyPut<LibraryRepository>(() => libraryRepository, fenix: true);
        Get.lazyPut(() => LibraryController(libraryRepository), fenix: true);

        final noticeBoardRepository = NoticeBoardRepositoryImpl(apiClient);
        Get.lazyPut<NoticeBoardRepository>(
          () => noticeBoardRepository,
          fenix: true,
        );
        Get.lazyPut(() => NoticeBoardController(noticeBoardRepository), fenix: true);

        final wadiBookingRepository = WadiBookingRepositoryImpl(apiClient);
        Get.lazyPut<WadiBookingRepository>(
          () => wadiBookingRepository,
          fenix: true,
        );
        Get.lazyPut(
          () => WadiBookingController(wadiBookingRepository),
          fenix: true,
        );

        if (authState.isAuthenticated.value) {
          unawaited(samajController.fetchAll());
          unawaited(appSettingService.getGoogleApiKey());
          unawaited(sduiAdService.refreshScreenConfigs());
        }
      });
    } catch (e) {
      rethrow;
    }
  }
}
