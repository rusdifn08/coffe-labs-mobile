enum SubscriptionTier {
  trial,
  pro,
  business,
}

class SubscriptionPlan {
  final SubscriptionTier tier;
  final String id;
  final String title;
  final String subtitle;
  final String priceLabel;
  final int priceAmount;
  final String billingPeriod;
  final String badgeLabel;
  final List<String> features;
  final bool isRecommended;

  const SubscriptionPlan({
    required this.tier,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.priceLabel,
    required this.priceAmount,
    required this.billingPeriod,
    required this.badgeLabel,
    required this.features,
    this.isRecommended = false,
  });

  static const SubscriptionPlan trial = SubscriptionPlan(
    tier: SubscriptionTier.trial,
    id: 'plan_trial',
    title: 'Caffee Labs Free (Offline)',
    subtitle: 'Resep Lengkap & Alat Seduh 100% Offline',
    priceLabel: 'Gratis',
    priceAmount: 0,
    billingPeriod: 'Selamanya • Tanpa Beban Server',
    badgeLabel: 'FREE OFFLINE',
    features: [
      'Akses penuh 478+ resep manual brew & profil barista langsung di APK',
      'Seduh tanpa batas (Unlimited Offline Brews) & timer presisi',
      'Toolkit offline: Smart Brew Dial-In, Matriks Grinder, 4:6, TDS & Kimia Air',
      'Game Brew Studio 3D, Brew Doctor, Jurnal Brew & Favorit lokal',
    ],
  );

  static const SubscriptionPlan pro = SubscriptionPlan(
    tier: SubscriptionTier.pro,
    id: 'plan_coffe_labs_pro',
    title: 'Caffee Labs Pro',
    subtitle: 'Akses Penuh Cloud Database, AI & Komunitas Realtime',
    priceLabel: 'Rp 99.000',
    priceAmount: 99000,
    billingPeriod: 'Sekali Bayar • Akses Penuh Selamanya',
    badgeLabel: 'CAFFEE LABS PRO',
    isRecommended: true,
    features: [
      'Semua fitur offline gratis (478+ resep, timer & kalkulator presisi)',
      'Social Coffee Hub, Grup Komunitas, Chat Realtime & Publish World Recipes',
      'Beans Radar & Cafe Radar (peta interaktif + rute & pencarian database)',
      'AI Bean Scanner, Voice Recipe AI & Studio AI Vision',
      'Cloud Sync lintas perangkat, Gamification Server & Push Notifications',
      'Marketplace Kopi, Pustaka E-Book DRM & Akademi Barista LMS Video HD',
    ],
  );

  static const SubscriptionPlan business = SubscriptionPlan(
    tier: SubscriptionTier.business,
    id: 'plan_coffe_labs_business',
    title: 'Caffee Labs Business',
    subtitle: 'Ekosistem POS, Kiosk AMOLED & Manajemen Kafe',
    priceLabel: 'Rp 249.000',
    priceAmount: 249000,
    billingPeriod: 'Sekali Bayar • Lisensi Komersial Bisnis',
    badgeLabel: 'BUSINESS CAFE & ROASTER',
    features: [
      'Seluruh Fitur Caffee Labs Pro (500+ Resep, Seduh Tanpa Batas & Toolkit Barista)',
      'Dashboard Kafe & POS Kasir Lengkap (Cash, QRIS, Kartu, Diskon & Rekap Tutup Shift)',
      'Business Roastery Studio: 1 Profil Roastery Resmi & Katalog Lineup Kopi Publik (+ AI Scan)',
      'Display Kiosk Pelanggan OLED/AMOLED Always-On + Anti Burn-In & Kunci PIN Kiosk',
      'Stok Opname & Audit Bahan Bar + Estimasi Kapasitas Cup & Peringatan Stok Rendah',
      'Cetak Struk Thermal Bluetooth Tanpa Batas (58mm/80mm) + QR Live Brew Pelanggan',
      'Kustomisasi Profil & Logo Emblem Kafe, Kelola Menu & Multi-Barista Sync (5 Akun)',
    ],
  );

  static List<SubscriptionPlan> get paidPlans => [pro, business];

  static SubscriptionPlan fromTier(SubscriptionTier tier) {
    switch (tier) {
      case SubscriptionTier.pro:
        return pro;
      case SubscriptionTier.business:
        return business;
      case SubscriptionTier.trial:
        return trial;
    }
  }

  static SubscriptionPlan fromString(String? key) {
    if (key == null || key.isEmpty) return trial;
    final normalized = key.toLowerCase().trim();
    if (normalized == 'business' ||
        normalized == 'plan_business' ||
        normalized == 'plan_coffe_labs_business') {
      return business;
    }
    if (normalized == 'pro' ||
        normalized == 'plan_pro' ||
        normalized == 'plan_coffe_labs_pro') {
      return pro;
    }
    return trial;
  }
}
