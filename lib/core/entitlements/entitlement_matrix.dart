import '../../services/auth_service.dart';

enum AccountTier {
  trial(0, 'Trial'),
  pro(1, 'Pro'),
  business(2, 'Business');

  final int rank;
  final String label;

  const AccountTier(this.rank, this.label);

  bool operator >=(AccountTier other) => rank >= other.rank;
}

enum AppCapability {
  customSocialIdentity,
  publishWorldRecipe,
  proBaristaLabSettings,
  posKiosk,
  sellerStore,
  radarPriority,
  waiterCall,
  roasteryStudio,
}

class EntitlementMatrix {
  EntitlementMatrix._();

  static AccountTier parseTier({
    required String rawTier,
    String role = 'user',
    DateTime? subscriptionExpiresAt,
    DateTime? now,
  }) {
    final normalizedRole = role.trim().toLowerCase();
    if (normalizedRole == 'admin' || normalizedRole == 'superadmin') {
      return AccountTier.business;
    }
    final normalizedTier = rawTier.trim().toLowerCase();
    AccountTier parsed;
    if (normalizedTier == 'business' ||
        normalizedTier == 'enterprise' ||
        normalizedTier == 'admin') {
      parsed = AccountTier.business;
    } else if (normalizedTier == 'pro') {
      parsed = AccountTier.pro;
    } else {
      parsed = AccountTier.trial;
    }
    if (parsed == AccountTier.trial) return AccountTier.trial;
    final clock = now ?? DateTime.now().toUtc();
    if (subscriptionExpiresAt != null && !subscriptionExpiresAt.isAfter(clock)) {
      return AccountTier.trial;
    }
    return parsed;
  }

  static AccountTier fromAuthUser(AuthUser? user, {bool localSubActive = false}) {
    if (user != null) {
      if (user.isBusiness || user.isAdmin) return AccountTier.business;
      if (user.isPro) return AccountTier.pro;
    }
    return localSubActive ? AccountTier.pro : AccountTier.trial;
  }

  static bool hasCapability(AccountTier tier, AppCapability cap) {
    switch (cap) {
      case AppCapability.customSocialIdentity:
      case AppCapability.publishWorldRecipe:
      case AppCapability.proBaristaLabSettings:
        return tier >= AccountTier.pro;
      case AppCapability.posKiosk:
      case AppCapability.sellerStore:
      case AppCapability.radarPriority:
      case AppCapability.waiterCall:
      case AppCapability.roasteryStudio:
        return tier == AccountTier.business;
    }
  }
}
