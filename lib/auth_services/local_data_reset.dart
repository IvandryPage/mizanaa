import '../database_management/shared_preferences_services.dart';
import '../database_management/sqflite_services.dart';
import '../services/recurring_transaction_service.dart';

class LocalDataReset {
  static Future<void> clearForSignOut(String uid) async {
    await categoryRepository.flush();
    await RecurringTransactionService.instance.cancelAllNotifications();
    await DB.clearLocalUserData();
    categoryRepository.resetToDefaults(dirty: false);
    await categoryRepository.flush();
    await DB.markDefaultCategoriesClean();
    await sharedPrefs.clearSettingsDirty();
    await sharedPrefs.clearLastPullUpdatedAt(uid);
  }
}
