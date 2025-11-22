class Friend {
  const Friend({
    required this.userId,
    required this.displayName,
    required this.handle,
    this.photoUrl,
  });

  final String userId;
  final String displayName;
  final String handle;
  final String? photoUrl;

  Friend copyWith({String? displayName, String? handle, String? photoUrl}) {
    return Friend(
      userId: userId,
      displayName: displayName ?? this.displayName,
      handle: handle ?? this.handle,
      photoUrl: photoUrl ?? this.photoUrl,
    );
  }
}
