import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_profile.dart';

class UserProfileService {
  UserProfileService._();

  static final CollectionReference<Map<String, dynamic>> _collection =
      FirebaseFirestore.instance.collection('userProfiles');

  static Future<UserProfile> ensureProfile({
    required String uid,
    String? displayName,
    String? photoUrl,
  }) async {
    final docRef = _collection.doc(uid);
    final snapshot = await docRef.get();
    final String sanitizedName = _sanitizeUserId(displayName);
    if (snapshot.exists) {
      final data = snapshot.data();
      if (data == null) {
        final String fallbackTag = await _generateUniqueTag(sanitizedName);
        final profile = UserProfile(
          uid: uid,
          userId: sanitizedName,
          tag: fallbackTag,
          displayName: displayName ?? '사용자',
          photoUrl: photoUrl,
        );
        await docRef.set(profile.toMap());
        return profile;
      }
      final dynamic rawTag = data['tag'];
      final bool missingHandle = data['handle'] == null;
      final bool invalidTag = rawTag is! String || rawTag.length != 5;
      final UserProfile profile = UserProfile.fromDocument(snapshot);
      final bool nameChanged = profile.userId != sanitizedName;
      final bool displayChanged =
          profile.displayName != (displayName ?? profile.displayName);
      final bool photoChanged =
          photoUrl != null && profile.photoUrl != photoUrl;
      if (missingHandle || invalidTag || nameChanged || displayChanged || photoChanged) {
        final String tag = (missingHandle || invalidTag || nameChanged)
            ? await _generateUniqueTag(sanitizedName)
            : profile.tag;
        final updated = UserProfile(
          uid: uid,
          userId: sanitizedName,
          tag: tag,
          displayName: displayName ?? profile.displayName,
          photoUrl: photoUrl ?? profile.photoUrl,
        );
        await docRef.set(updated.toMap(), SetOptions(merge: true));
        return updated;
      }
      return profile;
    }

    final String tag = await _generateUniqueTag(sanitizedName);
    final profile = UserProfile(
      uid: uid,
      userId: sanitizedName,
      tag: tag,
      displayName: displayName ?? '사용자',
      photoUrl: photoUrl,
    );
    await docRef.set(profile.toMap());
    return profile;
  }

  static Future<UserProfile?> fetchByUid(String uid) async {
    final doc = await _collection.doc(uid).get();
    if (!doc.exists) return null;
    return UserProfile.fromDocument(doc);
  }

  static Future<UserProfile?> fetchByHandle(String rawHandle) async {
    final normalized = _normalizeHandle(rawHandle);
    if (normalized == null) return null;
    final query = await _collection
        .where('userId', isEqualTo: normalized.userId)
        .where('tag', isEqualTo: normalized.tag)
        .limit(1)
        .get();
    if (query.docs.isEmpty) return null;
    return UserProfile.fromDocument(query.docs.first);
  }

  static String _sanitizeUserId(String? displayName) {
    final String base = (displayName ?? 'user').trim();
    final String normalized =
        base.isEmpty ? 'user' : base.replaceAll(RegExp(r'\s+'), '').toLowerCase();
    return normalized.length > 20 ? normalized.substring(0, 20) : normalized;
  }

  static Future<String> _generateUniqueTag(String userId) async {
    final random = Random();
    for (int i = 0; i < 10; i++) {
      final tag = (random.nextInt(90000) + 10000).toString();
      final exists = await _collection
          .where('userId', isEqualTo: userId)
          .where('tag', isEqualTo: tag)
          .limit(1)
          .get();
      if (exists.docs.isEmpty) {
        return tag;
      }
    }
    return (random.nextInt(90000) + 10000).toString();
  }

  static _ParsedHandle? _normalizeHandle(String handle) {
    final parts = handle.trim().split('#');
    if (parts.length != 2) return null;
    final userId = parts[0].trim().toLowerCase();
    final tag = parts[1].trim();
    if (userId.isEmpty || tag.length != 5) return null;
    return _ParsedHandle(userId: userId, tag: tag);
  }

  static Future<UserProfile> updateNickname({
    required String uid,
    required String newNickname,
    String? photoUrl,
  }) async {
    final docRef = _collection.doc(uid);
    final snapshot = await docRef.get();
    final String sanitizedName = _sanitizeUserId(newNickname);
    final String tag = await _generateUniqueTag(sanitizedName);
    String? resolvedPhoto = photoUrl;
    if (resolvedPhoto == null && snapshot.exists) {
      resolvedPhoto = snapshot.data()?['photoUrl'] as String?;
    }
    final profile = UserProfile(
      uid: uid,
      userId: sanitizedName,
      tag: tag,
      displayName: newNickname.trim().isEmpty ? '사용자' : newNickname.trim(),
      photoUrl: resolvedPhoto,
    );
    await docRef.set(profile.toMap(), SetOptions(merge: true));
    return profile;
  }
}

class _ParsedHandle {
  const _ParsedHandle({required this.userId, required this.tag});
  final String userId;
  final String tag;
}
