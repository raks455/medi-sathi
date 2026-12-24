class ApiConstants {
  ApiConstants._();

  static const baseUrl = 'https://medisathi-c41p.onrender.com';
 // static const baseUrl = 'http://192.168.1.70:8000';
  static const _api = '/api/v1';

  // Auth
  static const register = '$_api/auth/register';
  static const login = '$_api/auth/login';
  static const refresh = '$_api/auth/refresh';
  static const logout = '$_api/auth/logout';

  /// Exchanges a Firebase ID token for MediSathi tokens.
  /// NOT in the current Swagger: the backend must add this endpoint
  /// (POST {"id_token": "..."} -> TokenResponse). Change the path if yours differs.
  static const googleLogin = '$_api/auth/google';

  /// Emails a 6-digit reset code (POST {"email"}).
  static const forgotPassword = '$_api/auth/forgot-password';
  /// Checks the code before the new password is asked (POST {"email", "code"}).
  static const verifyResetCode = '$_api/auth/verify-reset-code';
  /// Sets a new password with that code (POST {"email", "code", "new_password"}).
  static const resetPassword = '$_api/auth/reset-password';
  /// Signed in: POST {"current_password", "new_password"} -> new tokens.
  static const changePassword = '$_api/auth/change-password';

  // Dashboard (needs Bearer token)
  static const dashboard = '$_api/dashboard';

  // Misc
  static const health = '/health';

  // medication
  static const getMedicationTypes="$_api/medications/options";
  static const listMedicines="$_api/medications";
  static const addMedicine="$_api/medications";
  static const getOneMedicine="$_api/medications/{medication_id}";
  static const updateOneMedicine="$_api/medications/{medication_id}";
  static const deleteOneMedicine="$_api/medications/{medication_id}";

  /// Path of one medicine (GET / PATCH / DELETE).
  static String medication(String id) => '$_api/medications/$id';
  /// The user's photo of a medicine (PUT multipart `file`, DELETE).
  static String medicationPhoto(String id) => '$_api/medications/$id/photo';
  static String stopMedication(String id) => '$_api/medications/$id/stop';
  static String resumeMedication(String id) => '$_api/medications/$id/resume';

  // reminders
static const todaysRemindersWithStatus="$_api/reminders/today";
static const getRemindersSchedule="$_api/reminders/schedule";
static const markADose="$_api/reminders/doses";

//notifications
static const registerDeviceForNotifications="$_api/notifications/devices";
static const unregisterDeviceForNotifications="$_api/notifications/devices";
static const testNotification="$_api/notifications/test";

  /// The in-app notification list (GET, with `limit` and `offset`).
  static const notifications = '$_api/notifications';
  static const markAllNotificationsRead = '$_api/notifications/read-all';
  static String markNotificationRead(String id) =>
      '$_api/notifications/$id/read';

  // Health records (two folders: prescriptions, health_records)
  static const healthRecords = '$_api/health-records';
  static const healthRecordsSummary = '$_api/health-records/summary';
  static String healthRecord(String id) => '$_api/health-records/$id';
  static String healthRecordFile(String id) => '$_api/health-records/$id/file';

  // Vitals and mood
  static const vitals = '$_api/vitals';
  static const vitalsSummary = '$_api/vitals/summary';
  static String vital(String id) => '$_api/vitals/$id';
  static const moods = '$_api/moods';
  static String mood(String id) => '$_api/moods/$id';

  // Period and pregnancy trackers
  static const cycleOverview = '$_api/cycles/overview';
  static const cyclePeriods = '$_api/cycles/periods';
  static const cycleSettings = '$_api/cycles/settings';
  static String cyclePeriod(String id) => '$_api/cycles/periods/$id';
  static const pregnancy = '$_api/pregnancy';

  static const feedback = '$_api/feedback';

  /// Medicine assistant: answers from trusted documents (POST).
  static const assistantAsk = '$_api/assistant/ask';

  /// My name and health details (GET / PUT).
  static const profile = '$_api/profile';
  static const profileLanguage = '$_api/profile/language';
}
