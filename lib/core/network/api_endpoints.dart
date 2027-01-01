class ApiEndpoints {
  static String login = '/api/v1/auth/login';
  static String refreshToken = '/api/v1/auth/refresh-token';
  static String forgotPassword = '/api/v1/auth/forgot-password';
  static String resetPassword = '/api/v1/auth/reset-password';
  static String memberLogin = '/api/v1/auth/member-login';
  static String memberUpdatePassword = '/api/v1/auth/member-update-password';
  static String memberRefreshToken = '/api/v1/auth/member-refresh-token';
  static String memberRevokeToken = '/api/v1/auth/member-revoke-token';
  static String myModules = '/api/v1/samaj-module/my-modules';
  static String members = '/api/v1/member/list';
  static String memberSearch = '/api/v1/member/MemberSearch';
  static String memberUsingOccupation = '/api/v1/member/MemberUsingOccupation';
  static String familyAreas = '/api/v2/family/GetFamilyAreaForSamaj';
  static String getFamiliesByArea = '/api/v1/family/GetFamilyByArea';
  static String families = '/api/v1/Area/list';
  static String committees = '/api/v1/committee/list';
  static String committeeDetail = '/api/v1/committee';
  static String committeeRoleDropdown = '/api/v1/CommitteeRole/dropdown';
  static String payments = '/api/v1/PaymentMode/list';
  static String occupations = '/api/v2/Occupation/list-by-samaj';
  static String occupationDetail = '/api/v1/Occupation';
  static String business = '/api/v1/AddressType/list';
  static String marriage = '/api/v1/marriage/list';
  static String unmarriedCount = '/api/v1/metrimonial/UnMarriedCount';
  static String languageDropdown = '/api/v1/member/language-dropdown';
  static String languageResources(String languageCode) =>
      '/api/v1/language-resource/get-resources/$languageCode';
  static String memberDetail = '/api/v1/member/mobile/member';
  static String memberAddress = '/api/v1/member-address/mobile/member';
  static String samajDetail = '/api/v1/samaj/mobile/samaj';
  static String paymentDashboard = '/api/v1/Payment/dashboard';
  static String paymentModes = '/api/v1/PaymentMode/dropdown';
  static String paymentTypes = '/api/v1/payment-type/dropdown';
  static String paymentCategories = '/api/v1/payment-category/dropdown';
  static String createOrder = '/api/v1/payment/create-order';
  static String verifyPayment = '/api/v1/payment/verify';
  static String verifySubscription = '/api/v1/Payment/verify-subscription';
  static String paymentHistory = '/api/v1/payment/history';
  static String paymentReceipt = '/api/v1/payment/receipt';
  static String stateDropdown = '/api/v1/state/dropdown';
  static String districtDropdown = '/api/v1/district/dropdown';
  static String talukaDropdown = '/api/v1/taluka/dropdown';
  static String occupationDropdown = '/api/v1/occupation-type/mobile/dropdown';
  static String areaDropdown = '/api/v1/Area/dropdown';
  static String bankDetailsBySamaj =
      '/api/v1/samaj-bank-account/mobile/getbanklistbysamaj';
  static String customerSupport = '/api/v1/SamajSupportTeam/m_GetBySamaj';
  static String appLinks = '/api/v1/application-link/getapplink';
  static String appSetting = '/api/v1/AppSetting';
  static String memberRegistrationSetting = '/api/v1/MemberRegistrationSetting';
  static String samajSansthaList = '/api/v1/samaj-sanstha/mobile/list';
  static String notifications = '/api/v1/daily-notification/member/list';
  static String markNotificationRead(int id) =>
      '/api/v1/daily-notification/member/$id/read';
  static String currenAppVersion(String appVersion) =>
      '/api/v1/application-link/latest-version?currentversion=$appVersion';
  static String deleteNotification = '/api/v1/daily-notification/member';
  static String eventList = '/api/v1/Event/mobile/member/list';
  static String eventDetails(int id) =>
      '/api/v1/Event/mobile/member/detail/$id';
  static String applyCoupon = '/api/v1/EventRegistration/apply-coupon';
  static String EventRegistrationValdiate =
      "/api/v1/EventRegistration/validate";
  static String genderDropdown = '/api/v1/gender/dropdown';
  static String eventFreeRegister = "/api/v1/EventRegistration/register";
  static String eventCreateOrder = "/api/v1/EventRegistration/create-order";
  static String eventVerifyPayment = "/api/v1/EventRegistration/verify-payment";
  static String myRegisteredEvents = "/api/v1/EventRegistration/list";
  static String myRegisteredEventDetail(String registrationId) =>
      "/api/v1/EventRegistration/$registrationId";
  static String cancelRegistration = "/api/v1/EventRegistration/cancel";
  static String familyTree(int memberId) =>
      "/api/v1/family-tree/member/$memberId";

  // Advertisement Endpoints
  static String advertisementsByPlacement(String placement, {int? limit}) =>
      '/api/v2/member/advertisements?placement=$placement${limit != null ? '&limit=$limit' : ''}';
  static String advertisementDetail(int id) =>
      '/api/v1/member/advertisements/$id';
  static String advertisementList = '/api/v1/member/advertisements/list';
  static String advertisementScreenConfig =
      '/api/v1/member/advertisements/screen-config';
  static String advertisementBatchEvents =
      '/api/v1/member/advertisements/events/batch';
  static String categoriesList = "/api/v1/Library/mobile/categories";
  static String nativePlaceDropdown = '/api/v1/NativePlace/dropdown';
  static String categoryItems = "/api/v1/Library/mobile/items";
  static String itemDetails(id) => "/api/v1/Library/mobile/item/$id";
  static String GetFamilyByNativeplace =
      "/api/v1/family/GetFamilyByNativeplace";
  static String TabManagement = "/api/v1/TabManagement";

  // Community Notice Board Endpoints
  static String notificationTypeDropdown = '/api/v1/NotificationType/dropdown';
  static String notificationGroupDropdown =
      '/api/v1/NotificationGroup/dropdown';
  static String pageSourcesDropdown =
      '/api/v1/daily-notification/dropdown/page-sources';
  static String communityNoticeList = '/api/v1/community-notice/list';
  static String communityNoticeMobileList =
      '/api/v1/community-notice/mobile/list';
  static String communityNoticeDetail(int id) => '/api/v1/community-notice/$id';
  static String communityNoticeUpsert = '/api/v1/community-notice/upsert';
  static String communityNoticeSendNow(int id) =>
      '/api/v1/community-notice/$id/send-now';
  static String communityNoticeDelete(int id) => '/api/v1/community-notice/$id';
  static String communityNoticeMemberRead =
      '/api/v1/community-notice/member/read';
  static String communityNoticeMemberDelete = '/api/v1/community-notice/member';
  static String memberAddressList = '/api/v1/member-address/list';
  static String memberAddressDelete(int memberID) =>
      '/api/v1/member-address/member/$memberID';
  static String samajWadiDropdown = "/api/v1/samaj-wadi/mobile/dropdown";
  static String wadiCalendar = "/api/v1/samaj-wadi-booking/mobile/calendar";
  static String WadiMonthlyAvailability =
      "/api/v1/samaj-wadi-booking/mobile/monthly-availability";
  static String wadiBookingStatusList = "/api/v1/BookingStatus/dropdown";
}
