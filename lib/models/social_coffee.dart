import 'dart:convert';

class BusinessPostMeta {
  final bool isBusinessVerified;
  final String verifiedBadgeTier;
  final String customBadgeLabel;
  final String postCardTheme;
  final String storeName;
  final String storeTagline;
  final String ctaType;

  const BusinessPostMeta({
    this.isBusinessVerified = true,
    this.verifiedBadgeTier = 'official_cafe',
    this.customBadgeLabel = 'Official Cafe',
    this.postCardTheme = 'warm_gold',
    this.storeName = '',
    this.storeTagline = '',
    this.ctaType = 'cafe_profile',
  });

  String get effectiveBadgeLabel {
    final trimmed = customBadgeLabel.trim();
    if (trimmed.isNotEmpty) return trimmed;
    switch (verifiedBadgeTier) {
      case 'certified_roastery':
        return 'Verified Roastery';
      case 'slow_bar_partner':
        return 'Slow Bar Partner';
      case 'caffee_labs_verified':
      case 'coffee_labs_verified':
        return 'Caffee Labs Verified';
      case 'official_cafe':
      default:
        return 'Official Cafe';
    }
  }

  Map<String, dynamic> toJson() => {
        'is_business_verified': isBusinessVerified,
        'verified_badge_tier': verifiedBadgeTier,
        'custom_badge_label': customBadgeLabel,
        'post_card_theme': postCardTheme,
        'store_name': storeName,
        'store_tagline': storeTagline,
        'cta_type': ctaType,
      };

  static BusinessPostMeta? tryParse(dynamic raw) {
    if (raw == null) return null;
    Map<String, dynamic>? map;
    if (raw is Map) {
      map = Map<String, dynamic>.from(raw);
    } else if (raw is String && raw.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map) {
          map = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }
    if (map == null || map.isEmpty) return null;
    return BusinessPostMeta(
      isBusinessVerified: map['is_business_verified'] != false,
      verifiedBadgeTier:
          (map['verified_badge_tier'] ?? 'official_cafe').toString(),
      customBadgeLabel:
          (map['custom_badge_label'] ?? 'Official Cafe').toString(),
      postCardTheme: (map['post_card_theme'] ?? 'warm_gold').toString(),
      storeName: (map['store_name'] ?? '').toString(),
      storeTagline: (map['store_tagline'] ?? '').toString(),
      ctaType: (map['cta_type'] ?? 'cafe_profile').toString(),
    );
  }
}

class SocialPost {
  final String id;
  final String? userId;
  final String authorName;
  final String authorAvatar;
  final String authorRole;
  final String authorTier;
  final String? customBaristaTitle;
  final String customTitleIcon;
  final String profileTheme;
  final BusinessPostMeta? businessMeta;
  String content;
  final int? recipeId;
  Map<String, dynamic>? recipeSnapshot;
  int likesCount;
  int commentsCount;
  int copiesCount;
  int repostsCount;
  List<String> tags;
  bool isLikedByMe;
  bool isRepostedByMe;
  bool isSavedByMe;
  bool isEdited;
  final DateTime createdAt;
  DateTime? updatedAt;

  SocialPost({
    required this.id,
    this.userId,
    required this.authorName,
    required this.authorAvatar,
    required this.authorRole,
    this.authorTier = 'Trial',
    this.customBaristaTitle,
    this.customTitleIcon = 'sparkles',
    this.profileTheme = 'STANDARD_CREAM',
    this.businessMeta,
    required this.content,
    this.recipeId,
    this.recipeSnapshot,
    required this.likesCount,
    required this.commentsCount,
    required this.copiesCount,
    this.repostsCount = 0,
    required this.tags,
    required this.isLikedByMe,
    this.isRepostedByMe = false,
    this.isSavedByMe = false,
    this.isEdited = false,
    required this.createdAt,
    this.updatedAt,
  });

  factory SocialPost.fromJson(Map<String, dynamic> json) {
    Map<String, dynamic>? recipeSnap;
    if (json['recipe_snapshot'] != null) {
      if (json['recipe_snapshot'] is Map) {
        recipeSnap = Map<String, dynamic>.from(json['recipe_snapshot'] as Map);
      } else if (json['recipe_snapshot'] is String) {
        try {
          recipeSnap = Map<String, dynamic>.from(jsonDecode(json['recipe_snapshot']) as Map);
        } catch (_) {}
      }
    }

    List<String> tagsList = [];
    if (json['tags'] is List) {
      tagsList = (json['tags'] as List).map((t) => t.toString()).toList();
    }

    DateTime created;
    try {
      created = DateTime.parse(json['created_at']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      created = DateTime.now();
    }

    DateTime? updated;
    if (json['updated_at'] != null) {
      try {
        updated = DateTime.parse(json['updated_at'].toString());
      } catch (_) {}
    }

    return SocialPost(
      id: json['id']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      authorName: json['author_name']?.toString() ?? 'Barista',
      authorAvatar: json['author_avatar']?.toString() ?? 'assets/images/characters/avatar_1.png',
      authorRole: json['author_role']?.toString() ?? 'Barista',
      authorTier: (json['author_tier'] ?? json['tier'] ?? 'Trial').toString(),
      customBaristaTitle: json['custom_barista_title']?.toString(),
      customTitleIcon: (json['custom_title_icon'] ?? 'sparkles').toString(),
      profileTheme: (json['profile_theme'] ?? 'STANDARD_CREAM').toString(),
      businessMeta: BusinessPostMeta.tryParse(json['business_meta']),
      content: json['content']?.toString() ?? '',
      recipeId: json['recipe_id'] as int?,
      recipeSnapshot: recipeSnap,
      likesCount: (json['likes_count'] as num?)?.toInt() ?? 0,
      commentsCount: (json['comments_count'] as num?)?.toInt() ?? 0,
      copiesCount: (json['copies_count'] as num?)?.toInt() ?? 0,
      repostsCount: (json['reposts_count'] as num?)?.toInt() ?? 0,
      tags: tagsList,
      isLikedByMe: json['is_liked_by_me'] == true,
      isRepostedByMe: json['is_reposted_by_me'] == true,
      isSavedByMe: json['is_saved_by_me'] == true,
      isEdited: json['is_edited'] == true,
      createdAt: created,
      updatedAt: updated,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'user_id': userId,
      'author_name': authorName,
      'author_avatar': authorAvatar,
      'author_role': authorRole,
      'author_tier': authorTier,
      if (customBaristaTitle != null) 'custom_barista_title': customBaristaTitle,
      'custom_title_icon': customTitleIcon,
      'profile_theme': profileTheme,
      if (businessMeta != null) 'business_meta': businessMeta!.toJson(),
      'content': content,
      'recipe_id': recipeId,
      'recipe_snapshot': recipeSnapshot,
      'likes_count': likesCount,
      'comments_count': commentsCount,
      'copies_count': copiesCount,
      'reposts_count': repostsCount,
      'tags': tags,
      'is_liked_by_me': isLikedByMe,
      'is_reposted_by_me': isRepostedByMe,
      'is_saved_by_me': isSavedByMe,
      'is_edited': isEdited,
      'created_at': createdAt.toIso8601String(),
      if (updatedAt != null) 'updated_at': updatedAt!.toIso8601String(),
    };
  }
}

class SocialComment {
  final String id;
  final String postId;
  final String? userId;
  final String authorName;
  final String authorAvatar;
  final String content;
  final DateTime createdAt;

  SocialComment({
    required this.id,
    required this.postId,
    this.userId,
    required this.authorName,
    required this.authorAvatar,
    required this.content,
    required this.createdAt,
  });

  factory SocialComment.fromJson(Map<String, dynamic> json) {
    DateTime created;
    try {
      created = DateTime.parse(json['created_at']?.toString() ?? DateTime.now().toIso8601String());
    } catch (_) {
      created = DateTime.now();
    }

    return SocialComment(
      id: json['id']?.toString() ?? '',
      postId: json['post_id']?.toString() ?? '',
      userId: json['user_id']?.toString(),
      authorName: json['author_name']?.toString() ?? 'Barista',
      authorAvatar: json['author_avatar']?.toString() ?? 'assets/images/characters/avatar_1.png',
      content: json['content']?.toString() ?? '',
      createdAt: created,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'post_id': postId,
      'user_id': userId,
      'author_name': authorName,
      'author_avatar': authorAvatar,
      'content': content,
      'created_at': createdAt.toIso8601String(),
    };
  }
}
