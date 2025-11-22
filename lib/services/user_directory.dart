import '../models/user_profile.dart';
import '../state/auth_store.dart';
import 'user_profile_service.dart';

class UserDirectory {
  UserDirectory._();

  static final Map<String, UserProfile> _cache = <String, UserProfile>{};

  static void cacheProfile(UserProfile profile) {
    _cache[profile.uid] = profile;
  }

  static UserProfile? profileForUid(String uid) => _cache[uid];

  static String? handleForUid(String uid) => _cache[uid]?.handle;

  static Future<UserProfile?> fetchByUid(String uid) async {
    final cached = _cache[uid];
    if (cached != null) return cached;
    final profile = await UserProfileService.fetchByUid(uid);
    if (profile != null) {
      cacheProfile(profile);
    }
    return profile;
  }

  static Future<UserProfile?> fetchByHandle(String handle) async {
    final profile = await UserProfileService.fetchByHandle(handle);
    if (profile != null) {
      cacheProfile(profile);
    }
    return profile;
  }

  static Future<UserProfile> ensureFor(AppUser user) async {
    final profile = await UserProfileService.ensureProfile(
      uid: user.uid,
      displayName: user.displayName,
      photoUrl: user.photoUrl,
    );
    cacheProfile(profile);
    return profile;
  }
}
