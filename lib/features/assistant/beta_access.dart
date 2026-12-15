import '../../core/config/pilot_feature_access.dart';
import '../admin/account_policy.dart';
import '../admin/account_access_controller.dart';

class BetaAccess {
  static bool allows({required String? uid, required String? email}) =>
      uid != null &&
      uid.isNotEmpty &&
      (adminAccessEnabled
          ? AccountAccessController.instance.policy?.beta == true
          : email?.trim().toLowerCase() == PilotFeatureAccess.ownerEmail);
}
