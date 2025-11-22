import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';

import '../models/group.dart';
import '../services/user_directory.dart';
import 'auth_store.dart';

/// Handles group CRUD plus membership lookup.
class GroupStore extends ChangeNotifier {
  GroupStore({required AuthStore authStore, FirebaseFirestore? firestore})
    : _authStore = authStore,
      _firestore = firestore ?? FirebaseFirestore.instance {
    _authListener = () {
      final userId = _authStore.user?.uid;
      if (userId == null) {
        _groups = [];
        _membershipRoles = const <String, Role>{};
        _setCurrentGroupId(null);
        _allowNullCurrentGroupSelection = false;
        _resetMemberCache();
        _setError(null);
        notifyListeners();
      } else {
        unawaited(fetchMyGroups(userId));
      }
    };
    _authStore.addListener(_authListener);

    final initialUserId = _authStore.user?.uid;
    if (initialUserId != null) {
      unawaited(fetchMyGroups(initialUserId));
    }
  }

  final AuthStore _authStore;
  final FirebaseFirestore _firestore;
  late final VoidCallback _authListener;

  List<Group> _groups = const <Group>[];
  String? _currentGroupId;
  bool _allowNullCurrentGroupSelection = false;
  bool _isFetching = false;
  bool _isCreating = false;
  String? _errorMessage;
  final Set<String> _memberOperations = <String>{};
  Map<String, Role> _membershipRoles = const <String, Role>{};
  Map<String, List<GroupMember>>? _groupMembers;
  Set<String>? _membersFetching;
  Set<String>? _memberErrors;

  List<Group> get groups => List.unmodifiable(_groups);
  String? get currentGroupId => _currentGroupId;
  Group? get currentGroup {
    final String? id = _currentGroupId;
    if (id == null) return null;
    for (final group in _groups) {
      if (group.id == id) return group;
    }
    return null;
  }
  bool get isFetching => _isFetching;
  bool get isCreating => _isCreating;
  String? get errorMessage => _errorMessage;
  bool isAddingMember(String groupId) => _memberOperations.contains(groupId);
  Role? roleForGroup(String groupId) => _membershipRoles[groupId];
  bool canManageGroup(String groupId) {
    final Role? role = roleForGroup(groupId);
    if (role != null) {
      return role == Role.owner;
    }
    final String? currentUserId = _authStore.user?.uid;
    if (currentUserId == null) return false;
    for (final group in _groups) {
      if (group.id == groupId) {
        return group.createdBy == currentUserId;
      }
    }
    return false;
  }
  bool get canManageCurrentGroup {
    final String? id = _currentGroupId;
    if (id == null) return false;
    return canManageGroup(id);
  }
  List<GroupMember>? membersForGroup(String groupId) => _groupMembers?[groupId];
  bool isFetchingMembers(String groupId) =>
      _membersFetching?.contains(groupId) ?? false;
  bool hasMemberLoadError(String groupId) =>
      _memberErrors?.contains(groupId) ?? false;

  bool selectGroup(String groupId) {
    final bool exists = _groups.any((group) => group.id == groupId);
    if (!exists) {
      return false;
    }
    _allowNullCurrentGroupSelection = false;
    final bool didChange = _setCurrentGroupId(groupId, notify: true);
    if (didChange) {
      unawaited(fetchMembersOfGroup(groupId, forceRefresh: true));
    }
    return didChange;
  }

  void viewAllGroups() {
    _allowNullCurrentGroupSelection = true;
    _setCurrentGroupId(null, notify: true);
  }

  Future<void> fetchMyGroups([String? userId]) async {
    final uid = userId ?? _authStore.user?.uid;
    if (uid == null) {
      _groups = [];
      _membershipRoles = const <String, Role>{};
      _setCurrentGroupId(null);
      _allowNullCurrentGroupSelection = false;
      _resetMemberCache();
      _setError('로그인이 필요합니다.');
      notifyListeners();
      return;
    }

    _setError(null);
    _setIsFetching(true);
    try {
      final membershipsSnap = await _firestore
          .collection('groupMembers')
          .where('userId', isEqualTo: uid)
          .get();

      final memberships = membershipsSnap.docs.map(GroupMember.fromDocument).toList();
      final Map<String, Role> roles = {
        for (final member in memberships)
          if (member.groupId.isNotEmpty) member.groupId: member.role,
      };
      final groupIds = memberships
          .map((member) => member.groupId)
          .where((groupId) => groupId.isNotEmpty)
          .toList();

      List<Group> groups = const <Group>[];
      if (groupIds.isNotEmpty) {
        final groupDocs = await Future.wait(
          groupIds.map((id) => _firestore.collection('groups').doc(id).get()),
        );

        groups =
            groupDocs
                .where((doc) => doc.exists)
                .map((doc) => Group.fromDocument(doc))
                .toList()
              ..sort((a, b) {
                final aTime =
                    a.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                final bTime =
                    b.createdAt ?? DateTime.fromMillisecondsSinceEpoch(0);
                return bTime.compareTo(aTime);
              });
      }

      _setMembershipRoles(roles);
      _updateGroups(groups);
    } catch (error, stackTrace) {
      debugPrint('Failed to fetch groups: $error\n$stackTrace');
      _setError('그룹을 불러오지 못했습니다. 잠시 후 다시 시도해주세요.');
    } finally {
      _setIsFetching(false);
    }
  }

  Future<void> fetchMembersOfGroup(
    String groupId, {
    bool forceRefresh = false,
  }) async {
    if (groupId.isEmpty) return;
    final Map<String, List<GroupMember>> cache = _ensureMemberCache();
    final bool hadExistingMembers = cache.containsKey(groupId);
    if (!forceRefresh && hadExistingMembers) {
      return;
    }
    final Set<String> fetchingSet = _ensureMembersFetching();
    final bool didAdd = fetchingSet.add(groupId);
    if (!didAdd) {
      return;
    }
    _ensureMemberErrors().remove(groupId);
    notifyListeners();
    try {
      final membersSnap = await _firestore
          .collection('groupMembers')
          .where('groupId', isEqualTo: groupId)
          .get();
      final members = membersSnap.docs.map(GroupMember.fromDocument).toList()
        ..sort((a, b) {
          if (a.role == b.role) {
            return a.userId.compareTo(b.userId);
          }
          return a.role == Role.owner ? -1 : 1;
        });
      final List<GroupMember> enriched = <GroupMember>[];
      for (final member in members) {
        final profile = await UserDirectory.fetchByUid(member.userId);
        enriched.add(member.copyWith(handle: profile?.handle));
      }
      _groupMembers = {
        ...cache,
        groupId: enriched,
      };
    } catch (error, stackTrace) {
      debugPrint('Failed to fetch members for group $groupId: $error\n$stackTrace');
      if (!hadExistingMembers) {
        _groupMembers = {
          ...cache,
          groupId: const <GroupMember>[],
        };
      }
      _ensureMemberErrors().add(groupId);
    } finally {
      fetchingSet.remove(groupId);
      notifyListeners();
    }
  }

  Future<String?> createGroup(String name) async {
    final uid = _authStore.user?.uid;
    if (uid == null) {
      _setError('로그인 후 그룹을 만들 수 있습니다.');
      return null;
    }

    final trimmedName = name.trim();
    if (trimmedName.isEmpty) {
      _setError('그룹 이름을 입력해주세요.');
      return null;
    }

    _setError(null);
    _setIsCreating(true);
    try {
      final groupRef = await _firestore.collection('groups').add({
        'name': trimmedName,
        'createdBy': uid,
        'createdAt': FieldValue.serverTimestamp(),
      });

      await groupRef.set({'id': groupRef.id}, SetOptions(merge: true));

      final memberId = GroupMember.compositeId(groupRef.id, uid);
      await _firestore.collection('groupMembers').doc(memberId).set({
        'groupId': groupRef.id,
        'userId': uid,
        'role': roleToString(Role.owner),
      });

      await fetchMyGroups(uid);
      selectGroup(groupRef.id);
      return groupRef.id;
    } catch (error, stackTrace) {
      debugPrint('Failed to create group: $error\n$stackTrace');
      _setError('그룹 생성에 실패했습니다. 잠시 후 다시 시도해주세요.');
      return null;
    } finally {
      _setIsCreating(false);
    }
  }

  Future<bool> addMemberToGroup({
    required Group group,
    required String memberUserId,
    Role role = Role.member,
  }) async {
    final currentUserId = _authStore.user?.uid;
    if (currentUserId == null) {
      _setError('로그인 후 멤버를 추가할 수 있습니다.');
      return false;
    }
    if (!_hasOwnerPermission(group, currentUserId)) {
      _setError('그룹 owner만 멤버를 추가할 수 있습니다.');
      return false;
    }

    final trimmedId = memberUserId.trim();
    if (trimmedId.isEmpty) {
      _setError('추가할 사용자 정보를 확인할 수 없습니다.');
      return false;
    }
    if (trimmedId == currentUserId) {
      _setError('본인은 이미 그룹 멤버입니다.');
      return false;
    }

    final memberDocId = GroupMember.compositeId(group.id, trimmedId);
    _setError(null);
    _setMemberOperation(group.id, true);
    try {
      final memberDoc = await _firestore
          .collection('groupMembers')
          .doc(memberDocId)
          .get();
      if (memberDoc.exists) {
        _setError('이미 해당 그룹에 속한 사용자입니다.');
        return false;
      }

      await _firestore.collection('groupMembers').doc(memberDocId).set({
        'groupId': group.id,
        'userId': trimmedId,
        'role': roleToString(role),
      });
      return true;
    } catch (error, stackTrace) {
      debugPrint('Failed to add group member: $error\n$stackTrace');
      _setError('멤버 추가에 실패했습니다. 잠시 후 다시 시도해주세요.');
      return false;
    } finally {
      _setMemberOperation(group.id, false);
    }
  }

  void clear() {
    if (_groups.isEmpty && _currentGroupId == null) return;
    _groups = [];
    _membershipRoles = const <String, Role>{};
    _setCurrentGroupId(null);
    _allowNullCurrentGroupSelection = false;
    _resetMemberCache();
    notifyListeners();
  }

  void _setError(String? value) {
    if (_errorMessage == value) return;
    _errorMessage = value;
    notifyListeners();
  }

  void _setIsFetching(bool value) {
    if (_isFetching == value) return;
    _isFetching = value;
    notifyListeners();
  }

  void _setIsCreating(bool value) {
    if (_isCreating == value) return;
    _isCreating = value;
    notifyListeners();
  }

  void _setMemberOperation(String groupId, bool isLoading) {
    final bool changed = isLoading
        ? _memberOperations.add(groupId)
        : _memberOperations.remove(groupId);
    if (changed) {
      notifyListeners();
    }
  }

  bool _setCurrentGroupId(String? groupId, {bool notify = false}) {
    if (_currentGroupId == groupId) return false;
    _currentGroupId = groupId;
    if (notify) {
      notifyListeners();
    }
    return true;
  }

  void _updateGroups(List<Group> groups) {
    _groups = groups;
    final Set<String> validIds = groups.map((group) => group.id).toSet();
    final Map<String, List<GroupMember>>? cache = _groupMembers;
    if (cache != null) {
      _groupMembers = {
        for (final entry in cache.entries)
          if (validIds.contains(entry.key)) entry.key: entry.value,
      };
    }
    final Set<String>? errorSet = _memberErrors;
    if (errorSet != null) {
      errorSet.removeWhere((groupId) => !validIds.contains(groupId));
    }
    final Set<String>? fetchingSet = _membersFetching;
    if (fetchingSet != null) {
      fetchingSet.removeWhere((groupId) => !validIds.contains(groupId));
    }
    _reconcileCurrentGroupSelection();
    notifyListeners();
  }

  void _setMembershipRoles(Map<String, Role> roles) {
    _membershipRoles = Map.unmodifiable(roles);
  }

  void _resetMemberCache() {
    _groupMembers = null;
    _membersFetching = null;
    _memberErrors = null;
  }

  Map<String, List<GroupMember>> _ensureMemberCache() =>
      _groupMembers ??= <String, List<GroupMember>>{};
  Set<String> _ensureMembersFetching() =>
      _membersFetching ??= <String>{};
  Set<String> _ensureMemberErrors() =>
      _memberErrors ??= <String>{};

  bool _hasOwnerPermission(Group group, String currentUserId) {
    final Role? role = roleForGroup(group.id);
    if (role != null) {
      return role == Role.owner;
    }
    // Fallback for legacy data without membership info.
    return group.createdBy == currentUserId;
  }

  void _reconcileCurrentGroupSelection() {
    if (_groups.isEmpty) {
      _setCurrentGroupId(null);
      return;
    }
    final String? currentId = _currentGroupId;
    final bool isStillValid =
        currentId != null && _groups.any((group) => group.id == currentId);
    if (isStillValid) return;
    if (_allowNullCurrentGroupSelection) {
      _setCurrentGroupId(null);
      return;
    }
    _setCurrentGroupId(_groups.first.id);
  }

  @override
  void dispose() {
    _authStore.removeListener(_authListener);
    super.dispose();
  }
}
