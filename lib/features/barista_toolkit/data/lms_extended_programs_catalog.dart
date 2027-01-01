import '../domain/barista_toolkit_models.dart';

/// Katalog lengkap 4 program LMS lanjutan (sebelumnya berstatus "COMING SOON"):
/// 1. `espresso_milk_science` — Espresso Engineering & Milk Science (4 Bab • 8 Sub-Bab)
/// 2. `sensory_cupping_qgrader` — Sensory Cupping & Q-Grader Calibration (4 Bab • 8 Sub-Bab)
/// 3. `roasting_physics_profile` — Coffee Roasting Physics & Profile Design (4 Bab • 8 Sub-Bab)
/// 4. `post_harvest_cafe_business` — Green Coffee Processing & Cafe Business (4 Bab • 8 Sub-Bab)
class LmsExtendedProgramsCatalog {
  const LmsExtendedProgramsCatalog._();

  static List<LmsCourseModel> coursesForTrack(String trackId) {
    switch (trackId) {
      case 'espresso_milk_science':
        return espressoMilkCourses();
      case 'sensory_cupping_qgrader':
        return sensoryCuppingCourses();
      case 'roasting_physics_profile':
        return roastingPhysicsCourses();
      case 'post_harvest_cafe_business':
        return postHarvestBusinessCourses();
      default:
        return const [];
    }
  }

  static List<LmsCourseModel> allExtendedCourses() => [
        ...espressoMilkCourses(),
        ...sensoryCuppingCourses(),
        ...roastingPhysicsCourses(),
        ...postHarvestBusinessCourses(),
      ];

  // ===========================================================================
  // TRACK 1: ESPRESSO ENGINEERING & MILK SCIENCE
  // ===========================================================================
  static List<LmsCourseModel> espressoMilkCourses() => [
        const LmsCourseModel(
          id: 'esp-01',
          slug: 'espresso-hydraulics-pressure',
          title: 'Bab 1: Hidraulika Mesin & Kurva Tekanan',
          subtitle: 'Pre-infusion, 9-Bar profil klasik, hingga Turbo Shot modern',
          instructorName: 'Caffee Labs Espresso Faculty',
          difficulty: 'ARTISAN',
          requiredTier: 'Trial',
          isUnlocked: true,
          competencyLevel: 'Artisan Barista',
          focusSummary: 'Memahami dinamika tekanan pompa, resistensi puck, dan peran pre-infusion.',
          interactiveEngineType: 'PRESSURE_CURVE_LAB',
          totalDurationSec: 720,
          xpRewardOnComplete: 260,
          lessons: [
            LmsLessonModel(
              id: 'esp-01-l1',
              courseId: 'esp-01',
              moduleNumber: 1,
              lessonNumber: 1,
              subchapterCode: 'E1.1',
              title: 'Pre-Infusion & Kompresi Puck 2–9 Bar',
              description:
                  'Mengapa pembasahan awal bertekanan rendah memangkas channeling dan menjaga ekstraksi seragam.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 360,
              xpReward: 90,
              keyTakeawaysMarkdown:
                  '- **Pre-infusion (2–3 bar, 5–8 detik)** menjenuhkan celah udara pada puck sebelum tekanan penuh 9 bar diterapkan.\n'
                  '- Tekanan > 9 bar pada kopi *medium-light* berisiko memadatkan lapisan bawah (*puck compression*) dan memicu *channeling*.\n'
                  '- Pantau tetesan pertama (*first drip*): idealnya muncul 6–9 detik setelah pompa aktif.',
              formulasLatex: [
                {'label': 'Hukum Darcy (Puck)', 'latex': r'Q = \frac{k \cdot A \cdot \Delta P}{\mu \cdot L}'},
                {'label': 'Rasio Brew (BR)', 'latex': r'BR = \frac{m_{\text{beverage}}}{m_{\text{dose}}}'},
              ],
              storyboardScenes: [
                {'title': 'Pembasahan Awal', 'detail': 'Air 2.5 bar masuk merata tanpa merusak struktur partikel halus.'},
                {'title': 'Puncak Ekstraksi', 'detail': 'Tekanan naik mulus ke 9 bar lalu turun perlahan (declining profile).'},
              ],
              simulationConfig: {
                'lab_kind': 'ESPRESSO_PRESSURE_LAB',
                'title': 'Simulasi Profil Tekanan Espresso',
                'defaults': {
                  'pre_infusion_bar': 2.5,
                  'pre_infusion_sec': 6.0,
                  'peak_pressure_bar': 8.5,
                  'dose_g': 18.0,
                  'target_yield_g': 36.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Tujuan utama fase pre-infusion bertekanan 2–3 bar adalah?',
                  options: [
                    'Menaikkan suhu air mendidih di portafilter',
                    'Menjenuhkan puck secara merata untuk mengurangi risiko channeling',
                    'Mempercepat waktu shot menjadi di bawah 10 detik',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Apa akibat paling umum jika tekanan pompa terlalu tinggi pada gilingan super halus?',
                  options: [
                    'Kompresi puck yang memicu jalur air bocor (channeling)',
                    'Kenaikan sweetness tanpa rasa pahit',
                    'Kadar TDS turun di bawah 1%',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'esp-01-l2',
              courseId: 'esp-01',
              moduleNumber: 1,
              lessonNumber: 2,
              subchapterCode: 'E1.2',
              title: 'Flow Profiling & Modern Turbo Shot (6 Bar)',
              description:
                  'Strategi shot cepat 15–18 detik bertekanan 6 bar dengan gilingan lebih kasar untuk clarity tinggi.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 360,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- **Turbo Shot** menggunakan tekanan 6 bar, rasio `1:2.5` hingga `1:3`, dan durasi 15–19 detik.\n'
                  '- Riset menunjukkan ekstraksi justru naik stabil (21–23% EY) karena migrasi fines lebih rendah dibanding 9 bar.',
              formulasLatex: [
                {'label': 'Extraction Yield', 'latex': r'EY\% = \frac{m_{\text{yield}} \times TDS\%}{m_{\text{dose}}}'},
              ],
              storyboardScenes: [
                {'title': 'Gilingan Lebih Kasar', 'detail': 'Pori puck terbuka sehingga aliran laminar tinggi tanpa clogging.'},
                {'title': 'Hasil Cangkir', 'detail': 'Kejernihan aroma buah meningkat drastis dengan aftertaste bersih.'},
              ],
              simulationConfig: {
                'lab_kind': 'TURBO_SHOT_LAB',
                'title': 'Lab Perbandingan 9-Bar vs Turbo Shot',
                'defaults': {
                  'pressure_bar': 6.0,
                  'flow_ml_s': 2.6,
                  'shot_time_sec': 17.0,
                  'ratio_multiplier': 2.5,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Rentang tekanan dan durasi khas untuk Modern Turbo Shot adalah?',
                  options: [
                    '12 bar • 45 detik',
                    '6 bar • 15–19 detik',
                    '3 bar • 60 detik',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Mengapa Turbo Shot sering menghasilkan EY% tinggi yang konsisten?',
                  options: [
                    'Karena migrasi fines & clogging berkurang sehingga kontak air lebih merata',
                    'Karena suhu boiler naik ke 115°C',
                    'Karena dosis kopi dikurangi hingga 2 gram',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'esp-02',
          slug: 'puck-prep-wdt-burr',
          title: 'Bab 2: Burr Geometry & Presisi Puck Prep',
          subtitle: 'Flat vs Conical burr, WDT 0.3 mm, dan tamping dinamometrik',
          instructorName: 'Caffee Labs Espresso Faculty',
          difficulty: 'ARTISAN',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Dial-In Specialist',
          focusSummary: 'Menghilangkan clump & variasi densitas puck sebelum ekstraksi.',
          interactiveEngineType: 'PUCK_PHYSICS_LAB',
          totalDurationSec: 680,
          xpRewardOnComplete: 280,
          lessons: [
            LmsLessonModel(
              id: 'esp-02-l1',
              courseId: 'esp-02',
              moduleNumber: 2,
              lessonNumber: 1,
              subchapterCode: 'E2.1',
              title: 'Flat Burr vs Conical Burr pada Espresso',
              description:
                  'Perbedaan distribusi partikel unimodal vs bimodal terhadap tekstur body dan kejernihan rasa.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 340,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- **Flat Burr (unimodal sempit)** menonjolkan *clarity*, aroma floral, dan keasaman terstruktur.\n'
                  '- **Conical Burr (bimodal lebih banyak fines)** memberi *body* kental, crema tebal, dan rasa cokelat klasik.',
              formulasLatex: [
                {'label': 'Permeabilitas', 'latex': r'k \propto d_{32}^2 \cdot \frac{\epsilon^3}{(1-\epsilon)^2}'},
              ],
              storyboardScenes: [
                {'title': 'Grafik PSD', 'detail': 'Bandingkan puncak partikel utama vs ekor fines.'},
              ],
              simulationConfig: {
                'lab_kind': 'BURR_PSD_LAB',
                'title': 'Simulasi Profil Burr & Fines',
                'defaults': {
                  'fines_pct': 18.0,
                  'rpm': 900.0,
                  'flat_burr_mode': true,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Profil burr mana yang umumnya menghasilkan clarity dan separasi rasa lebih tinggi?',
                  options: [
                    'Flat Burr dengan distribusi partikel lebih sempit',
                    'Blade grinder dapur',
                    'Burr tumpul dengan fines > 45%',
                  ],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Mengapa burr conical sering disukai untuk espresso susu klasik?',
                  options: [
                    'Menghasilkan body sirup lebih tebal dan sweetness cokelat yang menembus susu',
                    'Tidak memerlukan listrik atau tenaga',
                    'Menghilangkan semua kafein',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'esp-02-l2',
              courseId: 'esp-02',
              moduleNumber: 2,
              lessonNumber: 2,
              subchapterCode: 'E2.2',
              title: 'WDT, Distribusi Datar & Tamping 15 kgf',
              description:
                  'Teknik jarum WDT 0.25–0.35 mm dari dasar keranjang dan tamping level tanpa celah tepi.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 340,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- Gunakan jarum WDT **≤ 0.35 mm** (jarum terlalu tebal justru mendorong bubuk meninggalkan jalur kosong).\n'
                  '- Gaya tamping di atas **~13–15 kgf** sudah mencapai kompresi maksimum; **kerataan (level)** jauh lebih penting daripada tekanan ekstrem.',
              formulasLatex: [
                {'label': 'Tekanan Tamp', 'latex': r'P = \frac{F}{A} = \frac{147\text{ N}}{\pi (0.029\text{ m})^2}'},
              ],
              storyboardScenes: [
                {'title': 'Bottom-Up Rake', 'detail': 'Aduk melingkar mulai dari dasar basket naik ke permukaan.'},
              ],
              simulationConfig: {
                'lab_kind': 'WDT_TAMP_LAB',
                'title': 'Lab Presisi WDT & Tamping',
                'defaults': {
                  'needle_mm': 0.3,
                  'wdt_passes': 8.0,
                  'tamp_kgf': 15.0,
                  'level_tilt_deg': 0.5,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Diameter jarum WDT ideal untuk memecah gumpalan tanpa merusak bed adalah?',
                  options: ['1.5 mm', '0.25–0.35 mm', '3.0 mm'],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Faktor tamping yang paling kritis untuk mencegah edge channeling adalah?',
                  options: [
                    'Menekan dengan kekuatan 50 kgf',
                    'Mengetuk portafilter setelah di-tamp',
                    'Kerataan (level) permukaan puck yang presisi',
                  ],
                  answerIdx: 2,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'esp-03',
          slug: 'dial-in-ratios-tds',
          title: 'Bab 3: Dial-In Ristretto, Normale & Lungo',
          subtitle: 'Menyeimbangkan TDS%, EY%, dan rasio seduh untuk berbagai roast',
          instructorName: 'Caffee Labs Espresso Faculty',
          difficulty: 'ALCHEMIST',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Head Barista',
          focusSummary: 'Menguasai troubleshooting asam/pahit berbasis perubahan dosis & yield terlebih dahulu.',
          interactiveEngineType: 'RATIO_TDS_LAB',
          totalDurationSec: 660,
          xpRewardOnComplete: 290,
          lessons: [
            LmsLessonModel(
              id: 'esp-03-l1',
              courseId: 'esp-03',
              moduleNumber: 3,
              lessonNumber: 1,
              subchapterCode: 'E3.1',
              title: 'Spektrum Rasio: 1:1.5 hingga 1:3',
              description:
                  'Kapan harus memilih ristretto sirup untuk dark roast dan lungo terang untuk light roast.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 330,
              xpReward: 100,
              keyTakeawaysMarkdown:
                  '- **Ristretto (1:1.2–1:1.6)**: TDS 11–14%, pekat & manis untuk roast gelap.\n'
                  '- **Normale (1:1.8–1:2.2)**: Keseimbangan klasik 8–10% TDS.\n'
                  '- **Lungo / Allongé (1:2.5–1:4)**: Ideal untuk *single origin light roast* agar rasa asam tajam melunak menjadi manis buah.',
              formulasLatex: [
                {'label': 'TDS Espresso', 'latex': r'TDS\% \approx \frac{EY\% \times m_{\text{dose}}}{m_{\text{yield}}}'},
              ],
              storyboardScenes: [
                {'title': 'Aturan Emas Dial-In', 'detail': 'Ubah yield (rasio) dulu sebelum memutar grind dial.'},
              ],
              simulationConfig: {
                'lab_kind': 'ESPRESSO_RATIO_LAB',
                'title': 'Kalkulator Rasio & TDS Espresso',
                'defaults': {
                  'dose_g': 18.0,
                  'yield_g': 38.0,
                  'ey_pct': 20.5,
                  'temp_c': 93.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Jika espresso light roast terasa terlalu asam (sour), langkah pertama paling efektif adalah?',
                  options: [
                    'Memperpanjang yield (mis. dari 1:1.8 ke 1:2.5) untuk menaikkan ekstraksi',
                    'Memperpendek yield menjadi 1:1.0',
                    'Menurunkan suhu air ke 80°C',
                  ],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Estimasi TDS espresso normale standar (18g → 36g, EY 20%) adalah?',
                  options: ['1.3%', '10.0%', '25.0%'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'esp-03-l2',
              courseId: 'esp-03',
              moduleNumber: 3,
              lessonNumber: 2,
              subchapterCode: 'E3.2',
              title: 'Salami Shot & Pemetaan Fase Ekstraksi',
              description:
                  'Memisahkan espresso menjadi 3–4 cangkir berurutan untuk merasakan urutan asam, manis, lalu pahit.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 330,
              xpReward: 100,
              keyTakeawaysMarkdown:
                  '- **10 detik pertama**: Asam organik, garam, dan aroma volatil terkonsentrasi tinggi.\n'
                  '- **10–22 detik**: Gula karamelisasi & keseimbangan *body* membangun manis inti.\n'
                  '- **> 24 detik**: Ekstraksi melambat, polifenol & rasa kering pahit mulai mendominasi.',
              formulasLatex: [
                {'label': 'Balance Window', 'latex': r't_{\text{opt}} \in [25\text{ s},\; 32\text{ s}]'},
              ],
              storyboardScenes: [
                {'title': 'Uji Salami Shot', 'detail': 'Pindah cangkir tiap 8 detik lalu cicipi satu per satu.'},
              ],
              simulationConfig: {
                'lab_kind': 'SALAMI_SHOT_LAB',
                'title': 'Simulasi Fase Salami Shot',
                'defaults': {
                  'cut_time_sec': 27.0,
                  'temp_c': 93.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Bagian awal shot espresso (0–10 detik pertama) didominasi oleh?',
                  options: [
                    'Air jernih tanpa rasa',
                    'Asam organik kuat, garam, & TDS sangat tinggi',
                    'Rasa kayu kering tanpa acidity',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Apa manfaat latihan Salami Shot untuk tim barista kafe?',
                  options: [
                    'Melatih sensitivitas kapan shot harus dihentikan tepat sebelum over-extraction',
                    'Menghemat susu segar',
                    'Membersihkan grouphead otomatis',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'esp-04',
          slug: 'milk-science-microfoam',
          title: 'Bab 4: Kimia Susu & Termodinamika Microfoam',
          subtitle: 'Protein whey/kasein, suhu manis 58–62°C, dan tekstur cat basah',
          instructorName: 'Caffee Labs Espresso Faculty',
          difficulty: 'MASTER',
          requiredTier: 'Business',
          isUnlocked: true,
          competencyLevel: 'Latte Art Master',
          focusSummary: 'Menguasai aerasi & vortexing agar microfoam tahan lama dan manis alami.',
          interactiveEngineType: 'MILK_FOAM_LAB',
          totalDurationSec: 640,
          xpRewardOnComplete: 320,
          lessons: [
            LmsLessonModel(
              id: 'esp-04-l1',
              courseId: 'esp-04',
              moduleNumber: 4,
              lessonNumber: 1,
              subchapterCode: 'E4.1',
              title: 'Stretching vs Texturing di 58–62°C',
              description:
                  'Mengontrol injeksi udara di bawah 38°C dan denaturasi protein optimal agar rasa manis maksimal.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 110,
              keyTakeawaysMarkdown:
                  '- Lakukan fase **stretching (suara tss lembut)** hanya saat suhu susu masih **< 38°C** agar gelembung mengunci halus.\n'
                  '- Hentikan steam tepat di **58–62°C** (suhu puncak manis persepsi laktosa); di atas **70°C** protein sulfur mulai berbau telur rebus.',
              formulasLatex: [
                {'label': 'Sweet Spot Susu', 'latex': r'T_{\text{milk}} \in [58^\circ\text{C},\; 62^\circ\text{C}]'},
              ],
              storyboardScenes: [
                {'title': 'Vortex Mulus', 'detail': 'Posisi ujung wand 1 cm dari dinding pitcher menciptakan pusaran.'},
              ],
              simulationConfig: {
                'lab_kind': 'MILK_STEAM_LAB',
                'title': 'Simulasi Suhu & Ekspansi Microfoam',
                'defaults': {
                  'start_temp_c': 4.0,
                  'stretch_end_temp_c': 35.0,
                  'stop_temp_c': 60.0,
                  'volume_gain_pct': 30.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Kapan waktu terbaik menghentikan fase stretching (aerasi)?',
                  options: [
                    'Saat susu sudah mencapai 68°C',
                    'Saat suhu susu masih di bawah ~38°C',
                    'Setelah espresso mendingin',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Mengapa susu yang dipanaskan di atas 72°C terasa kurang manis dan berbau tajam?',
                  options: [
                    'Denaturasi protein whey melepaskan senyawa sulfur',
                    'Laktosa berubah menjadi es',
                    'Lemak susu menguap seluruhnya',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'esp-04-l2',
              courseId: 'esp-04',
              moduleNumber: 4,
              lessonNumber: 2,
              subchapterCode: 'E4.2',
              title: 'Oat, Soy & Plant-Based Milk Foaming',
              description:
                  'Penyesuaian suhu & stabilizer agar susu nabati tidak pecah (*curdling*) saat bertemu espresso asam.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 110,
              keyTakeawaysMarkdown:
                  '- Gunakan susu nabati versi **Barista Edition** yang mengandung buffer *dipotassium phosphate* untuk menahan keasaman espresso.\n'
                  '- Steam oat/soy sedikit lebih rendah (**52–58°C**) agar elastisitas foam tetap glossy dan tidak berpasir.',
              formulasLatex: [
                {'label': 'Target Nabati', 'latex': r'T_{\text{plant}} \in [52^\circ\text{C},\; 58^\circ\text{C}]'},
              ],
              storyboardScenes: [
                {'title': 'Uji pH & Buffer', 'detail': 'Amati stabilitas protein nabati saat dicampur kopi light roast.'},
              ],
              simulationConfig: {
                'lab_kind': 'PLANT_MILK_LAB',
                'title': 'Lab Stabilitas Susu Nabati',
                'defaults': {
                  'milk_temp_c': 55.0,
                  'coffee_ph': 5.0,
                  'barista_buffer': true,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Apa fungsi dipotassium phosphate pada susu nabati Barista Edition?',
                  options: [
                    'Sebagai pewarna buatan',
                    'Menstabilkan pH agar protein tidak menggumpal (curdling) di kopi asam',
                    'Meningkatkan kandungan kafein',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Suhu steam aman untuk oat/soy milk agar foam tetap mengilap adalah?',
                  options: ['52–58°C', '75–80°C', '30°C'],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
      ];

  // ===========================================================================
  // TRACK 2: SENSORY CUPPING & Q-GRADER CALIBRATION
  // ===========================================================================
  static List<LmsCourseModel> sensoryCuppingCourses() => [
        const LmsCourseModel(
          id: 'sen-01',
          slug: 'olfactory-sca-flavor-wheel',
          title: 'Bab 1: Fisiologi Olfaktori & Roda Rasa SCA',
          subtitle: 'Orthonasal vs retronasal & kosakata rasa standar internasional',
          instructorName: 'Caffee Labs Sensory Faculty',
          difficulty: 'NOVICE',
          requiredTier: 'Trial',
          isUnlocked: true,
          competencyLevel: 'Sensory Explorer',
          focusSummary: 'Membangun peta memori aroma dari kategori umum menuju deskriptor spesifik.',
          interactiveEngineType: 'SENSORY_WHEEL_LAB',
          totalDurationSec: 600,
          xpRewardOnComplete: 220,
          lessons: [
            LmsLessonModel(
              id: 'sen-01-l1',
              courseId: 'sen-01',
              moduleNumber: 1,
              lessonNumber: 1,
              subchapterCode: 'S1.1',
              title: 'Orthonasal, Retronasal & Memori Aroma',
              description:
                  'Mengapa 80% persepsi rasa kopi berasal dari penciuman retronasal saat slurping.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 300,
              xpReward: 80,
              keyTakeawaysMarkdown:
                  '- **Orthonasal**: mencium aroma kering (*fragrance*) dan basah (*aroma*) melalui hidung depan.\n'
                  '- **Retronasal**: uap volatil kopi naik dari rongga mulut ke reseptor olfaktori saat *slurping* beroksigen.\n'
                  '- Gunakan strategi **inside-out** pada Roda Rasa SCA: mulai dari *Fruity → Berry → Blueberry*.',
              formulasLatex: [
                {'label': 'Aturan SCA Cupping', 'latex': r'R = \frac{8.25\text{ g}}{150\text{ ml}} \approx 1:18.18'},
              ],
              storyboardScenes: [
                {'title': 'Slurping Efektif', 'detail': 'Tarik udara bersama kopi agar menyebar rata ke seluruh palet.'},
              ],
              simulationConfig: {
                'lab_kind': 'CUPPING_RATIO_LAB',
                'title': 'Kalkulator Protokol Cupping SCA',
                'defaults': {
                  'cup_volume_ml': 200.0,
                  'coffee_g': 11.0,
                  'water_temp_c': 93.0,
                  'break_crust_min': 4.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Rasio standar kopi terhadap air pada protokol cupping SCA adalah?',
                  options: ['1:10', '8.25 g per 150 ml (~1:18.2)', '1:25'],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Tujuan teknik slurping saat cupping adalah?',
                  options: [
                    'Menaikkan suhu air di mulut',
                    'Menyemprotkan kopi beroksigen ke reseptor rasa & memaksimalkan aroma retronasal',
                    'Menghilangkan semua acidity',
                  ],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'sen-01-l2',
              courseId: 'sen-01',
              moduleNumber: 1,
              lessonNumber: 2,
              subchapterCode: 'S1.2',
              title: 'Pemetaan Asam Organik: Citric, Malic, Phosphoric',
              description:
                  'Membedakan karakter keasaman jeruk, apel hijau, anggur, dan soda mineral.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 300,
              xpReward: 85,
              keyTakeawaysMarkdown:
                  '- **Citric Acid**: jeruk, lemon, bergamot (cerah tajam, khas Kenya/Ethiopia washed).\n'
                  '- **Malic Acid**: apel hijau, pir (renyah & juicy).\n'
                  '- **Tartaric Acid**: anggur, *stone fruit*.\n'
                  '- **Phosphoric Acid**: rasa *sparkling* seperti kola/blackcurrant.',
              formulasLatex: [
                {'label': 'Skala Intensitas', 'latex': r'I \in [1,\; 15] \text{ (SCA / CVA)}'},
              ],
              storyboardScenes: [
                {'title': 'Kalibrasi Larutan', 'detail': 'Bandingkan rasa larutan asam organik 0.05% secara berdampingan.'},
              ],
              simulationConfig: {
                'lab_kind': 'ORGANIC_ACID_LAB',
                'title': 'Matriks Karakter Asam Organik',
                'defaults': {
                  'citric_score': 7.0,
                  'malic_score': 6.0,
                  'phosphoric_score': 5.0,
                  'tasting_temp_c': 54.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Asam organik yang identik dengan sensasi apel hijau renyah adalah?',
                  options: ['Malic acid', 'Acetic acid pekat', 'Lactic berat'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Di rentang suhu berapa persepsi manis dan kompleksitas asam paling terbuka?',
                  options: ['90°C', '48–56°C', '10°C'],
                  answerIdx: 1,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'sen-02',
          slug: 'sca-cupping-scoring',
          title: 'Bab 2: Penilaian Formulir SCA 100 Poin',
          subtitle: 'Fragrance, Flavor, Aftertaste, Acidity, Body, Balance & Defects',
          instructorName: 'Caffee Labs Sensory Faculty',
          difficulty: 'ARTISAN',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Cupping Judge',
          focusSummary: 'Mengkalibrasi angka 6.00 hingga 9.75 secara objektif lintas evaluator.',
          interactiveEngineType: 'SCA_SCORE_LAB',
          totalDurationSec: 640,
          xpRewardOnComplete: 260,
          lessons: [
            LmsLessonModel(
              id: 'sen-02-l1',
              courseId: 'sen-02',
              moduleNumber: 2,
              lessonNumber: 1,
              subchapterCode: 'S2.1',
              title: 'Atribut Utama & Ambang Specialty ≥ 80 Poin',
              description:
                  'Cara membedakan atribut kualitas (kebaikan) dari intensitas semata.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- Kopi disebut **Specialty Coffee** apabila skor total **≥ 80.00** tanpa cacat primer (*full defect*).\n'
                  '- *Defect* terbagi menjadi **Taint** (potongan 2 poin/cangkir) dan **Fault** (potongan 4 poin/cangkir).',
              formulasLatex: [
                {'label': 'Skor Akhir SCA', 'latex': r'Score = \sum_{i=1}^{10} A_i - (n_{\text{taint}}\cdot 2 + n_{\text{fault}}\cdot 4)'},
              ],
              storyboardScenes: [
                {'title': 'Break the Crust', 'detail': 'Pecah kerak tepat di menit 4:00 untuk menilai aroma basah.'},
              ],
              simulationConfig: {
                'lab_kind': 'SCA_SCORECARD_LAB',
                'title': 'Simulasi Kalkulator Skor SCA',
                'defaults': {
                  'fragrance': 8.25,
                  'flavor': 8.25,
                  'acidity': 8.0,
                  'body': 8.0,
                  'balance': 8.0,
                  'taint_cups': 0.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Berapa nilai pengurangan per cangkir untuk defect kategori Fault?',
                  options: ['1 poin', '2 poin', '4 poin'],
                  answerIdx: 2,
                ),
                LmsQuizQuestion(
                  question: 'Skor minimum agar kopi masuk klasifikasi Specialty menurut SCA adalah?',
                  options: ['70.00', '80.00', '92.00'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'sen-02-l2',
              courseId: 'sen-02',
              moduleNumber: 2,
              lessonNumber: 2,
              subchapterCode: 'S2.2',
              title: 'Mengenali Defect Sensori: Phenol, Potato & Baggy',
              description:
                  'Mengidentifikasi cacat pascapanen, penyimpanan tua, dan fermentasi liar sejak seruputan pertama.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- **Phenol / Medicinal**: bau obat/yodium akibat kontaminasi jamur pada penyimpanan lembap.\n'
                  '- **Baggy / Papery**: rasa goni/kardus akibat green bean berumur tua atau oksidasi.',
              formulasLatex: [
                {'label': 'Clean Cup Base', 'latex': r'Clean = 2 \times n_{\text{clean cups}}\;(\text{maks } 10)'},
              ],
              storyboardScenes: [
                {'title': 'Isolasi Cangkir', 'detail': 'Jika 1 dari 5 mangkuk berbau obat, tandai taint/fault spesifik.'},
              ],
              simulationConfig: {
                'lab_kind': 'DEFECT_AUDIT_LAB',
                'title': 'Lab Audit Clean Cup & Uniformity',
                'defaults': {
                  'clean_cups': 5.0,
                  'uniform_cups': 5.0,
                  'moisture_pct': 10.8,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Aroma kardus/karung goni pada kopi umumnya menandakan?',
                  options: [
                    'Biji terlalu muda',
                    'Green bean tua / teroksidasi (baggy/faded)',
                    'Kadar gula sangat tinggi',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Jika 1 mangkuk dari 5 tidak bersih (taint), skor Clean Cup adalah?',
                  options: ['10', '8', '5'],
                  answerIdx: 1,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'sen-03',
          slug: 'triangulation-calibration',
          title: 'Bab 3: Blind Triangulation & Kalibrasi Tim',
          subtitle: 'Metode segitiga 3 mangkuk & penghapusan bias label origin',
          instructorName: 'Caffee Labs Sensory Faculty',
          difficulty: 'ALCHEMIST',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Q-Calibrated',
          focusSummary: 'Melatih akurasi deteksi perbedaan halus tanpa dipengaruhi nama origin/harga.',
          interactiveEngineType: 'TRIANGULATION_LAB',
          totalDurationSec: 540,
          xpRewardOnComplete: 270,
          lessons: [
            LmsLessonModel(
              id: 'sen-03-l1',
              courseId: 'sen-03',
              moduleNumber: 3,
              lessonNumber: 1,
              subchapterCode: 'S3.1',
              title: 'Strategi Eliminasi 3 Mangkuk (Odd Cup)',
              description:
                  'Cara membandingkan aroma kering, panas, hangat, lalu dingin secara sistematis.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- Selalu uji **A → B → C** lalu ulangi **sebaliknya (C → B → A)** untuk mencegah *palate fatigue*.\n'
                  '- Jika bingung di suhu panas, tunggu 5–8 menit hingga **48–55°C** — perbedaan sweetness dan aftertaste muncul tajam.',
              formulasLatex: [
                {'label': 'Peluang Tebak Acak', 'latex': r'P(\text{benar acak 5 ronde}) = \left(\frac{1}{3}\right)^5 \approx 0.41\%'},
              ],
              storyboardScenes: [
                {'title': 'Uji di Q-Grader Arena', 'detail': 'Latih kemampuan di menu Game Brew → Q-Grader Triangulation Arena.'},
              ],
              simulationConfig: {
                'lab_kind': 'TRIANGULATION_PROB_LAB',
                'title': 'Simulasi Kepercayaan Statistik Triangulasi',
                'defaults': {
                  'rounds_played': 5.0,
                  'rounds_correct': 4.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Apa strategi terbaik saat perbedaan 3 mangkuk tidak jelas pada suhu panas?',
                  options: [
                    'Menebak secepat mungkin',
                    'Menunggu suhu turun ke 48–55°C dan evaluasi ulang manis serta aftertaste',
                    'Menambahkan gula ke salah satu mangkuk',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Berapa peluang menebak acak 1 mangkuk berbeda dalam 1 ronde?',
                  options: ['50%', '33.3%', '10%'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'sen-03-l2',
              courseId: 'sen-03',
              moduleNumber: 3,
              lessonNumber: 2,
              subchapterCode: 'S3.2',
              title: 'Menjaga Ketajaman Palet & Menghindari Bias',
              description:
                  'Protokol jeda air hangat, pembersihan sendok, dan kalibrasi antar barista.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- Gunakan air mineral hangat pH netral di antara set cupping dan hindari makanan pedas/parfum 2 jam sebelumnya.\n'
                  '- Tulis catatan **diam-diam** sebelum diskusi terbuka untuk mencegah *anchoring bias*.',
              formulasLatex: [
                {'label': 'Deviasi Kalibrasi', 'latex': r'|\Delta S| \le 0.50\text{ poin}'},
              ],
              storyboardScenes: [
                {'title': 'Silent Scoring', 'detail': 'Selalu kunci skor pribadi sebelum melihat lembar rekan.'},
              ],
              simulationConfig: {
                'lab_kind': 'CALIBRATION_LAB',
                'title': 'Audit Selisih Skor Antar Juri',
                'defaults': {
                  'judge_a_score': 84.5,
                  'judge_b_score': 84.25,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Mengapa skor harus ditulis tanpa berdiskusi lebih dulu?',
                  options: [
                    'Menghemat waktu kertas',
                    'Mencegah anchoring bias dari opinievaluator paling senior',
                    'Supaya nilai selalu di atas 90',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Batas deviasi wajar antar evaluator terkalibrasi pada satu atribut adalah?',
                  options: ['≤ 0.25–0.50 poin', '3.0 poin', '5.0 poin'],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'sen-04',
          slug: 'cva-modern-assessment',
          title: 'Bab 4: Coffee Value Assessment (CVA) Modern',
          subtitle: 'Memisahkan penilaian deskriptif (objektif) & afektif (preferensi)',
          instructorName: 'Caffee Labs Sensory Faculty',
          difficulty: 'MASTER',
          requiredTier: 'Business',
          isUnlocked: true,
          competencyLevel: 'CVA Practitioner',
          focusSummary: 'Mengadopsi standar evaluasi terbaru SCA untuk transparansi nilai kopi.',
          interactiveEngineType: 'CVA_MATRIX_LAB',
          totalDurationSec: 560,
          xpRewardOnComplete: 300,
          lessons: [
            LmsLessonModel(
              id: 'sen-04-l1',
              courseId: 'sen-04',
              moduleNumber: 4,
              lessonNumber: 1,
              subchapterCode: 'S4.1',
              title: 'Deskripsi CATA & Intensitas Tanpa Menghakimi',
              description:
                  'Mengisi formulir deskriptif berbasis *Check-All-That-Apply* (CATA) untuk profil akurat.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 280,
              xpReward: 105,
              keyTakeawaysMarkdown:
                  '- **Descriptive Assessment** hanya mencatat *apa yang ada* dan *seberapa kuat* tanpa memberi skor suka/tidak suka.\n'
                  '- Membantu petani, roaster, dan pembeli berkomunikasi dengan bahasa objektif.',
              formulasLatex: [
                {'label': 'CVA Dua Pilar', 'latex': r'CVA = \text{Descriptive} \oplus \text{Affective} \oplus \text{Extrinsic}'},
              ],
              storyboardScenes: [
                {'title': 'Separasi Data', 'detail': 'Pisahkan data rasa objektif dari selera pasar tertentu.'},
              ],
              simulationConfig: {
                'lab_kind': 'CVA_DESC_LAB',
                'title': 'Lab CATA Deskriptif CVA',
                'defaults': {
                  'aroma_intensity': 11.0,
                  'acidity_intensity': 10.0,
                  'sweetness_intensity': 12.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Apa keunggulan utama memisahkan evaluasi deskriptif dan afektif di CVA?',
                  options: [
                    'Menurunkan harga kopi secara otomatis',
                    'Menghasilkan data profil objektif terpisah dari preferensi subjektif pasar',
                    'Menghapus kebutuhan proses roasting',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Singkatan CATA dalam formulir deskriptif CVA adalah?',
                  options: [
                    'Check-All-That-Apply',
                    'Coffee Acid Testing Apparatus',
                    'Cupping Aroma Time Analysis',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'sen-04-l2',
              courseId: 'sen-04',
              moduleNumber: 4,
              lessonNumber: 2,
              subchapterCode: 'S4.2',
              title: 'Extrinsic Value & Storytelling Origin',
              description:
                  'Mengukur nilai tambah keberlanjutan, varietas langka, dan dampak sosial petani.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 280,
              xpReward: 105,
              keyTakeawaysMarkdown:
                  '- **Extrinsic Attributes** mencakup sertifikasi, transparansi harga kebun, varietas langka (*Geisha, Pink Bourbon*), dan metode pascapanen.',
              formulasLatex: [
                {'label': 'Nilai Total Kopi', 'latex': r'V_{\text{total}} = V_{\text{intrinsic}} + V_{\text{extrinsic}}'},
              ],
              storyboardScenes: [
                {'title': 'Narasi Transparan', 'detail': 'Hubungkan skor sensori dengan cerita terverifikasi origin.'},
              ],
              simulationConfig: {
                'lab_kind': 'EXTRINSIC_VAL_LAB',
                'title': 'Simulasi Nilai Kopi Specialty',
                'defaults': {
                  'cup_score': 86.5,
                  'direct_trade': true,
                  'rare_varietal': false,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Contoh atribut ekstrinsik dalam sistem CVA adalah?',
                  options: [
                    'Intensitas keasaman lemon',
                    'Transparansi direct trade, asal kebun, dan sertifikasi keberlanjutan',
                    'Suhu air saat seduh',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Mengapa atribut ekstrinsik penting bagi kafe specialty?',
                  options: [
                    'Meningkatkan nilai jual dan kepercayaan pelanggan secara etis',
                    'Mengganti kebutuhan gilingan kopi',
                    'Menghilangkan kebutuhan kalibrasi rasa',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
      ];

  // ===========================================================================
  // TRACK 3: COFFEE ROASTING PHYSICS & PROFILE DESIGN
  // ===========================================================================
  static List<LmsCourseModel> roastingPhysicsCourses() => [
        const LmsCourseModel(
          id: 'rst-01',
          slug: 'roast-thermodynamics-drum',
          title: 'Bab 1: Termodinamika Drum & Perpindahan Panas',
          subtitle: 'Konduksi, konveksi, radiasi, dan penentuan Charge Temp',
          instructorName: 'Caffee Labs Roastery Faculty',
          difficulty: 'ARTISAN',
          requiredTier: 'Trial',
          isUnlocked: true,
          competencyLevel: 'Apprentice Roaster',
          focusSummary: 'Menguasai keseimbangan energi drum saat loading green bean.',
          interactiveEngineType: 'ROAST_THERMAL_LAB',
          totalDurationSec: 680,
          xpRewardOnComplete: 260,
          lessons: [
            LmsLessonModel(
              id: 'rst-01-l1',
              courseId: 'rst-01',
              moduleNumber: 1,
              lessonNumber: 1,
              subchapterCode: 'R1.1',
              title: 'Konduksi, Konveksi & Charge Temperature',
              description:
                  'Mengatur rasio energi drum terhadap batch size agar terhindar dari *scorching* maupun *tipping*.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 340,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- **Konduksi** dominan saat biji menyentuh dinding besi drum panas; berlebih memicu *scorching*.\n'
                  '- **Konveksi** mengalirkan panas merata lewat udara panas (*airflow*).\n'
                  '- Biji padat (*high-density washed*) biasanya menerima *charge temp* lebih tinggi dibanding natural berdensitas rendah.',
              formulasLatex: [
                {'label': 'Laju Kenaikan (RoR)', 'latex': r'RoR = \frac{\Delta T_{\text{bean}}}{\Delta t}\;([^\circ\text{C/menit}])'},
              ],
              storyboardScenes: [
                {'title': 'Turning Point', 'detail': 'Titik terendah BT sekitar 1:15–1:45 pasca charge.'},
              ],
              simulationConfig: {
                'lab_kind': 'CHARGE_TEMP_LAB',
                'title': 'Simulasi Charge Temp & Batch Size',
                'defaults': {
                  'charge_temp_c': 195.0,
                  'batch_fill_pct': 75.0,
                  'bean_density': 0.72,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Cacat gosong bercak gelap pada permukaan biji akibat dinding drum terlalu panas disebut?',
                  options: ['Scorching', 'Under-development', 'Baking'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Perpindahan panas utama yang diatur melalui perubahan airflow di drum roaster adalah?',
                  options: ['Konveksi', 'Osmosis', 'Refraksi'],
                  answerIdx: 0,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'rst-01-l2',
              courseId: 'rst-01',
              moduleNumber: 1,
              lessonNumber: 2,
              subchapterCode: 'R1.2',
              title: 'Fase Drying, Yellowing & Penguapan Air',
              description:
                  'Mengontrol penguapan 10–12% air dari dalam biji menuju suhu 150°C secara stabil.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 340,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- Target fase **Drying (Charge → ~150°C)** umumnya **40–45%** dari total waktu sangrai.\n'
                  '- Jika terlalu cepat, inti biji (*core*) masih lembap saat bagian luar sudah kecokelatan (*under-developed*).',
              formulasLatex: [
                {'label': 'Persen Fase Drying', 'latex': r'\%\text{Drying} = \frac{t_{\text{yellow}}}{t_{\text{drop}}} \times 100\%'},
              ],
              storyboardScenes: [
                {'title': 'Perubahan Aroma', 'detail': 'Bau rumput basah berubah menjadi roti panggang hangat.'},
              ],
              simulationConfig: {
                'lab_kind': 'DRYING_PHASE_LAB',
                'title': 'Lab Proporsi Fase Drying',
                'defaults': {
                  'drying_sec': 240.0,
                  'total_roast_sec': 570.0,
                  'moisture_pct': 11.2,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Kisaran proporsi ideal fase Drying pada sangrai modern adalah?',
                  options: ['10–15%', '40–45%', '80–90%'],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Perubahan warna kunci penanda berakhirnya fase drying adalah?',
                  options: [
                    'Hijau berubah menjadi kuning hangat (Yellowing ~150°C)',
                    'Cokelat menjadi hitam berminyak',
                    'Menjadi biru tua',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'rst-02',
          slug: 'maillard-first-crack-dtr',
          title: 'Bab 2: Reaksi Maillard, First Crack & DTR',
          subtitle: 'Menciptakan kompleksitas gula & rasio pengembangan 16–22%',
          instructorName: 'Caffee Labs Roastery Faculty',
          difficulty: 'ARTISAN',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Production Roaster',
          focusSummary: 'Mengendalikan transisi endotermik ke eksotermik saat First Crack.',
          interactiveEngineType: 'DTR_CURVE_LAB',
          totalDurationSec: 640,
          xpRewardOnComplete: 280,
          lessons: [
            LmsLessonModel(
              id: 'rst-02-l1',
              courseId: 'rst-02',
              moduleNumber: 2,
              lessonNumber: 1,
              subchapterCode: 'R2.1',
              title: 'Reaksi Maillard & Pembentukan Senyawa Aroma',
              description:
                  'Mengatur durasi fase cokelat (150–196°C) untuk merancang karakter body dan sweetness.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 100,
              keyTakeawaysMarkdown:
                  '- Reaksi **Maillard** mempertemukan asam amino & gula pereduksi membentuk ratusan senyawa aroma (*pyrazine, furan*) dan warna cokelat.\n'
                  '- Maillard lebih panjang memberi **body & rasa kacang/cokelat**, sedangkan lebih ringkas menjaga **aroma bunga & asam segar**.',
              formulasLatex: [
                {'label': 'Development Time Ratio', 'latex': r'DTR = \frac{t_{\text{drop}} - t_{\text{FC}}}{t_{\text{drop}}} \times 100\%'},
              ],
              storyboardScenes: [
                {'title': 'Transisi First Crack', 'detail': 'Kurangi gas bertahap ~30–60s sebelum retakan pertama (~196°C).'},
              ],
              simulationConfig: {
                'lab_kind': 'MAILLARD_DTR_LAB',
                'title': 'Kalkulator DTR & Karakter Sangrai',
                'defaults': {
                  'first_crack_sec': 465.0,
                  'drop_sec': 570.0,
                  'gas_step_down_pct': 30.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Reaksi kimia yang mempertemukan gula dan asam amino mulai ~150°C disebut?',
                  options: ['Reaksi Maillard', 'Elektrolisis', 'Hidrolisis dingin'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Jika First Crack di 480s dan Drop di 600s, berapa nilai DTR?',
                  options: ['12%', '20%', '35%'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'rst-02-l2',
              courseId: 'rst-02',
              moduleNumber: 2,
              lessonNumber: 2,
              subchapterCode: 'R2.2',
              title: 'Manajemen RoR Halus & Mencegah Crash/Flick',
              description:
                  'Mengapa RoR ideal menurun konsisten tanpa terjun bebas (*crash*) atau melonjak liar (*flick*).',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 100,
              keyTakeawaysMarkdown:
                  '- **Crash**: RoR jatuh tajam tepat saat First Crack akibat energi tidak cukup → rasa datar/*baked*.\n'
                  '- **Flick**: RoR naik kembali setelah First Crack akibat pelepasan eksotermik berlebih → rasa hangus/*roasty*.',
              formulasLatex: [
                {'label': 'Aturan Scott Rao', 'latex': r'\frac{d(RoR)}{dt} < 0 \quad (\text{menurun mulus})'},
              ],
              storyboardScenes: [
                {'title': 'Latih Langsung', 'detail': 'Praktikkan langsung di Game Brew → Roasting Profile Master Lab.'},
              ],
              simulationConfig: {
                'lab_kind': 'ROR_STABILITY_LAB',
                'title': 'Simulasi Crash & Flick RoR',
                'defaults': {
                  'ror_before_fc': 9.5,
                  'ror_at_drop': 4.8,
                  'airflow_pct': 65.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Lonjakan tajam RoR tepat setelah First Crack disebut?',
                  options: ['Flick', 'Yellowing', 'Degassing'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Rasa khas kopi yang mengalami roast defect Baking adalah?',
                  options: [
                    'Manis floral tajam',
                    'Datar, hambar, berasa sereal/roti tawar',
                    'Sangat pahit gosong',
                  ],
                  answerIdx: 1,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'rst-03',
          slug: 'filter-vs-espresso-roast-design',
          title: 'Bab 3: Desain Profil Filter vs Espresso Omni',
          subtitle: 'Menentukan target warna Agtron & waktu degassing pasca sangrai',
          instructorName: 'Caffee Labs Roastery Faculty',
          difficulty: 'ALCHEMIST',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Profile Architect',
          focusSummary: 'Menyelaraskan drop temperature dan DTR untuk metode seduh target.',
          interactiveEngineType: 'AGTRON_LAB',
          totalDurationSec: 580,
          xpRewardOnComplete: 290,
          lessons: [
            LmsLessonModel(
              id: 'rst-03-l1',
              courseId: 'rst-03',
              moduleNumber: 3,
              lessonNumber: 1,
              subchapterCode: 'R3.1',
              title: 'Agtron Whole vs Ground (Delta Color)',
              description:
                  'Mengukur keseragaman kematangan dalam dan luar biji untuk QC produksi.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 290,
              xpReward: 100,
              keyTakeawaysMarkdown:
                  '- **Delta Agtron (Ground − Whole)** sekitar **10–15 poin** menandakan bagian dalam dan luar matang seimbang.\n'
                  '- Jika *Delta > 20*, bagian dalam masih jauh lebih terang (risiko *grassy/under-developed*).',
              formulasLatex: [
                {'label': 'Delta Agtron', 'latex': r'\Delta A = A_{\text{ground}} - A_{\text{whole}}'},
              ],
              storyboardScenes: [
                {'title': 'Standar QC', 'detail': 'Catat nilai Agtron setiap batch produksi sebelum dikemas.'},
              ],
              simulationConfig: {
                'lab_kind': 'AGTRON_DELTA_LAB',
                'title': 'Lab Evaluasi Delta Agtron',
                'defaults': {
                  'agtron_whole': 68.0,
                  'agtron_ground': 80.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Apa arti selisih Delta Agtron (Ground − Whole) yang terlalu besar (> 20 poin)?',
                  options: [
                    'Bagian luar jauh lebih gelap daripada inti dalam biji',
                    'Kopi sudah bebas CO2',
                    'Kopi ideal untuk cold brew',
                  ],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Biji filter light roast umumnya berada di kisaran Agtron Gourmet?',
                  options: ['35–45', '65–75', '95–100'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'rst-03-l2',
              courseId: 'rst-03',
              moduleNumber: 3,
              lessonNumber: 2,
              subchapterCode: 'R3.2',
              title: 'Resting, Katup Degassing & Pengemasan Nitrogen',
              description:
                  'Mengapa kopi *espresso light roast* butuh istirahat 10–14 hari sebelum mencapai rasa puncak.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 290,
              xpReward: 100,
              keyTakeawaysMarkdown:
                  '- **Light roast padat** menahan CO₂ lebih lama → puncak rasa espresso umumnya hari ke-10–18.\n'
                  '- **One-way valve** melepaskan CO₂ tanpa mengizinkan oksigen masuk merusak aroma.',
              formulasLatex: [
                {'label': 'Oksidasi Lipid', 'latex': r'\text{Umur Simpan} \propto \frac{1}{[O_2] \cdot T}'},
              ],
              storyboardScenes: [
                {'title': 'Flushing N2', 'detail': 'Sisa oksigen < 1% memperpanjang kesegaran hingga berbulan-bulan.'},
              ],
              simulationConfig: {
                'lab_kind': 'RESTING_DAY_LAB',
                'title': 'Panduan Resting Pascasangrai',
                'defaults': {
                  'days_off_roast': 10.0,
                  'nitrogen_flushed': true,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Fungsi katup satu arah (one-way valve) pada kemasan biji kopi adalah?',
                  options: [
                    'Memasukkan udara segar',
                    'Mengeluarkan CO₂ hasil degassing sambil mencegah O₂ masuk',
                    'Menjaga kelembapan di atas 80%',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Mengapa espresso dari biji light roast berumur 1 hari sering terasa kurang manis & crema terlalu berbuih?',
                  options: [
                    'Kelebihan gas CO₂ yang menolak air ekstraksi',
                    'Kafein telah habis',
                    'Tidak ada gula tersisa',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'rst-04',
          slug: 'roast-blending-qc',
          title: 'Bab 4: Desain Blend & Kontrol Kualitas Roastery',
          subtitle: 'Pre-roast vs post-roast blend dan konsistensi antar batch',
          instructorName: 'Caffee Labs Roastery Faculty',
          difficulty: 'MASTER',
          requiredTier: 'Business',
          isUnlocked: true,
          competencyLevel: 'Master Roaster',
          focusSummary: 'Meracik house blend konsisten yang tahan fluktuasi panen musiman.',
          interactiveEngineType: 'BLEND_LAB',
          totalDurationSec: 540,
          xpRewardOnComplete: 320,
          lessons: [
            LmsLessonModel(
              id: 'rst-04-l1',
              courseId: 'rst-04',
              moduleNumber: 4,
              lessonNumber: 1,
              subchapterCode: 'R4.1',
              title: 'Pre-Roast vs Post-Roast Blending',
              description:
                  'Kapan menggabungkan biji sebelum sangrai dan kapan harus memisahkannya demi presisi panas.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 110,
              keyTakeawaysMarkdown:
                  '- **Post-roast blending**: menyangrai tiap origin sesuai densitasnya lalu mencampur → kualitas & konsistensi maksimal.\n'
                  '- **Pre-roast blending**: hemat biaya & waktu produksi, hanya cocok untuk biji berdensitas dan kadar air serupa.',
              formulasLatex: [
                {'label': 'HPP Blend', 'latex': r'HPP = \frac{\sum w_i \cdot C_i}{(1 - w_{\text{loss}}) \sum w_i}'},
              ],
              storyboardScenes: [
                {'title': 'Kompensasi Susut', 'detail': 'Perhitungkan 13–17% penyusutan berat saat roasting.'},
              ],
              simulationConfig: {
                'lab_kind': 'BLEND_COST_LAB',
                'title': 'Kalkulator Rasio & Susut Blend',
                'defaults': {
                  'origin_a_pct': 60.0,
                  'origin_b_pct': 40.0,
                  'weight_loss_pct': 15.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Kelebihan utama post-roast blending adalah?',
                  options: [
                    'Setiap origin disangrai pada profil panas optimal sesuai densitasnya',
                    'Tidak ada penyusutan berat sama sekali',
                    'Menghemat 90% gas elpiji',
                  ],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Kisaran penyusutan berat (weight loss) umum selama roasting filter–espresso adalah?',
                  options: ['1–3%', '13–18%', '50–60%'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'rst-04-l2',
              courseId: 'rst-04',
              moduleNumber: 4,
              lessonNumber: 2,
              subchapterCode: 'R4.2',
              title: 'Sample Roasting & Cupping Produksi Mingguan',
              description:
                  'Protokol QC rutin untuk mendeteksi *drift* warna, suhu lingkungan, dan aroma lebih awal.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 110,
              keyTakeawaysMarkdown:
                  '- Selalu lakukan *between-batch protocol* (waktu & suhu *reset* drum identik) agar kurva batch 1 dan batch 10 konsisten.\n'
                  '- Simpan catatan suhu ruang & kelembapan karena memengaruhi laju pengeringan biji.',
              formulasLatex: [
                {'label': 'Toleransi Drop', 'latex': r'|\Delta t_{\text{drop}}| \le 8\text{ detik}'},
              ],
              storyboardScenes: [
                {'title': 'Blind QC Table', 'detail': 'Bandingkan batch hari ini dengan batch referensi bulan lalu.'},
              ],
              simulationConfig: {
                'lab_kind': 'QC_DRIFT_LAB',
                'title': 'Audit Drift Antar Batch',
                'defaults': {
                  'ref_drop_sec': 570.0,
                  'batch_drop_sec': 575.0,
                  'ambient_temp_c': 28.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Tujuan Between-Batch Protocol di roastery adalah?',
                  options: [
                    'Memastikan kondisi termal drum identik sebelum batch berikutnya masuk',
                    'Mematikan mesin tiap 5 menit',
                    'Menambahkan air ke dalam drum',
                  ],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Batas toleransi selisih waktu drop antar batch produksi konsisten biasanya?',
                  options: ['≤ 8 detik', '± 3 menit', 'Tidak terbatas'],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
      ];

  // ===========================================================================
  // TRACK 4: GREEN COFFEE PROCESSING & CAFE BUSINESS
  // ===========================================================================
  static List<LmsCourseModel> postHarvestBusinessCourses() => [
        const LmsCourseModel(
          id: 'phb-01',
          slug: 'post-harvest-fermentation',
          title: 'Bab 1: Biokimia Fermentasi Pascapanen',
          subtitle: 'Washed, Honey, Natural, Anaerobic & Koji Fermentation',
          instructorName: 'Caffee Labs Origin & Business Faculty',
          difficulty: 'NOVICE',
          requiredTier: 'Trial',
          isUnlocked: true,
          competencyLevel: 'Origin Specialist',
          focusSummary: 'Memahami bagaimana mikroba & oksigen membentuk profil rasa di kebun.',
          interactiveEngineType: 'FERMENTATION_LAB',
          totalDurationSec: 640,
          xpRewardOnComplete: 240,
          lessons: [
            LmsLessonModel(
              id: 'phb-01-l1',
              courseId: 'phb-01',
              moduleNumber: 1,
              lessonNumber: 1,
              subchapterCode: 'B1.1',
              title: 'Washed vs Natural vs Honey Process',
              description:
                  'Dampak sisa lendir (*mucilage*) dan durasi penjemuran terhadap keasaman, body, dan kejernihan.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 85,
              keyTakeawaysMarkdown:
                  '- **Washed**: lendir dicuci bersih → rasa jernih, floral, karakter terroir murni.\n'
                  '- **Honey**: sebagian lendir dikeringkan bersama biji → keseimbangan manis & *clarity*.\n'
                  '- **Natural**: dikeringkan utuh bersama kulit ceri → buah tropis pekat, *heavy body*.',
              formulasLatex: [
                {'label': 'Target Kadar Air', 'latex': r'MC \in [10.0\%,\; 12.0\%]'},
              ],
              storyboardScenes: [
                {'title': 'Raised Beds', 'detail': 'Sirkulasi udara bawah mencegah jamur saat penjemuran natural.'},
              ],
              simulationConfig: {
                'lab_kind': 'PROCESS_STYLE_LAB',
                'title': 'Lab Pemilihan Proses Pascapanen',
                'defaults': {
                  'drying_days': 14.0,
                  'mucilage_retained_pct': 50.0,
                  'target_moisture_pct': 11.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Proses pascapanen yang paling menonjolkan kejernihan terroir & floral adalah?',
                  options: ['Washed (Full Wash)', 'Anaerobic 120 jam', 'Dark Natural'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Rentang kadar air (moisture content) ideal green bean siap simpan adalah?',
                  options: ['3–5%', '10–12%', '25–30%'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'phb-01-l2',
              courseId: 'phb-01',
              moduleNumber: 1,
              lessonNumber: 2,
              subchapterCode: 'B1.2',
              title: 'Anaerobic, Carbonic Maceration & Water Activity',
              description:
                  'Mengontrol tangki kedap udara (CO₂) serta menjaga nilai `a_w` aman (< 0.60) selama penyimpanan.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 320,
              xpReward: 90,
              keyTakeawaysMarkdown:
                  '- **Anaerobic** membatasi O₂ sehingga ragi & bakteri asam laktat menghasilkan ester buah kuat.\n'
                  '- **Water Activity (`a_w`)** aman berada di **< 0.60**; di atas **0.65** berisiko jamur & rasa *baggy* cepat.',
              formulasLatex: [
                {'label': 'Ambang Aman Simpan', 'latex': r'a_w \le 0.60 \;\land\; RH \le 60\%'},
              ],
              storyboardScenes: [
                {'title': 'Monitoring pH', 'detail': 'Fermentasi terkontrol turun dari pH 5.5 ke ~4.0–4.3.'},
              ],
              simulationConfig: {
                'lab_kind': 'ANAEROBIC_AW_LAB',
                'title': 'Lab Kontrol Fermentasi & Water Activity',
                'defaults': {
                  'ferment_hours': 48.0,
                  'tank_temp_c': 18.0,
                  'water_activity': 0.56,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Batas aman Water Activity (a_w) green bean untuk penyimpanan panjang adalah?',
                  options: ['< 0.60', '0.85', '0.95'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Kondisi utama dalam tangki fermentasi Anaerobic adalah?',
                  options: [
                    'Suhu 90°C terbuka',
                    'Lingkungan minim oksigen (tertutup dengan katup CO₂)',
                    'Direndam minyak sayur',
                  ],
                  answerIdx: 1,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'phb-02',
          slug: 'cafe-hpp-pricing',
          title: 'Bab 2: Rekayasa Menu & Kalkulasi HPP Akurat',
          subtitle: 'Menghitung COGS per cup, waste factor, dan margin keuntungan sehat',
          instructorName: 'Caffee Labs Origin & Business Faculty',
          difficulty: 'ARTISAN',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Cafe Manager',
          focusSummary: 'Menetapkan harga jual berkelanjutan berbasis data bahan & operasional.',
          interactiveEngineType: 'HPP_LAB',
          totalDurationSec: 600,
          xpRewardOnComplete: 270,
          lessons: [
            LmsLessonModel(
              id: 'phb-02-l1',
              courseId: 'phb-02',
              moduleNumber: 2,
              lessonNumber: 1,
              subchapterCode: 'B2.1',
              title: 'COGS Per Cup (Beans, Milk, Syrup, Cup & Waste)',
              description:
                  'Rumus HPP riil termasuk *purge*, *dial-in waste*, es batu, sedotan, dan kemasan.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 300,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- Idealnya **COGS / Food Cost** minuman kopi berada di **22%–32%** dari harga jual.\n'
                  '- Jangan lupa memasukkan **~5–8% waste dial-in** agar laporan laba rugi akurat dengan stok fisik.',
              formulasLatex: [
                {'label': 'COGS Ratio', 'latex': r'\%COGS = \frac{HPP_{\text{cup}}}{Harga_{\text{jual}}} \times 100\%'},
              ],
              storyboardScenes: [
                {'title': 'Terhubung ke POS', 'detail': 'Gunakan modul Stock & BOM otomatis di Business Mode.'},
              ],
              simulationConfig: {
                'lab_kind': 'HPP_MARGIN_LAB',
                'title': 'Simulasi HPP & Margin Minuman',
                'defaults': {
                  'hpp_rupiah': 9500.0,
                  'sell_price_rupiah': 28000.0,
                  'waste_pct': 6.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Rentang sehat rasio HPP/COGS minuman kafe specialty umumnya?',
                  options: ['22%–32%', '65%–80%', '95%'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Mengapa waste dial-in harus dihitung ke dalam HPP?',
                  options: [
                    'Agar harga tidak terlalu murah dan stok fisik cocok dengan laporan keuangan',
                    'Supaya pelanggan membayar pajak ganda',
                    'Tidak perlu dihitung karena jumlahnya selalu nol',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'phb-02-l2',
              courseId: 'phb-02',
              moduleNumber: 2,
              lessonNumber: 2,
              subchapterCode: 'B2.2',
              title: 'Menu Engineering Matrix (Star, Plowhorse, Dog)',
              description:
                  'Mengelompokkan menu berdasarkan popularitas dan margin untuk mengoptimalkan profit.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 300,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- **Stars**: laris & margin tinggi → tonjolkan di papan utama & POS favorit.\n'
                  '- **Plowhorses**: laris tapi margin tipis → optimasi resep/porsi atau naikkan harga sedikit.\n'
                  '- **Dogs**: kurang laris & margin kecil → pertimbangkan hapus dari menu.',
              formulasLatex: [
                {'label': 'Contribution Margin', 'latex': r'CM = P_{\text{jual}} - HPP'},
              ],
              storyboardScenes: [
                {'title': 'Evaluasi Bulanan', 'detail': 'Pantau metrik ini dari halaman Keuangan & Kasir Business Mode.'},
              ],
              simulationConfig: {
                'lab_kind': 'MENU_MATRIX_LAB',
                'title': 'Lab Contribution Margin',
                'defaults': {
                  'daily_cups': 85.0,
                  'margin_per_cup': 17500.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Kategori menu dengan penjualan tinggi dan margin laba tinggi disebut?',
                  options: ['Star', 'Dog', 'Puzzle'],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Tindakan paling tepat untuk menu kategori Plowhorse (laris, margin tipis) adalah?',
                  options: [
                    'Hapus permanen tanpa evaluasi',
                    'Optimalkan resep/packaging atau bundling dengan menu margin tinggi',
                    'Beri diskon 50% setiap hari',
                  ],
                  answerIdx: 1,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'phb-03',
          slug: 'bar-ergonomics-workflow',
          title: 'Bab 3: Ergonomi Coffee Bar & SOP Shift',
          subtitle: 'Alur kerja segitiga bar, kecepatan layanan & integrasi KDS/QR',
          instructorName: 'Caffee Labs Origin & Business Faculty',
          difficulty: 'ALCHEMIST',
          requiredTier: 'Pro',
          isUnlocked: true,
          competencyLevel: 'Operations Lead',
          focusSummary: 'Memangkas waktu tunggu pesanan hingga 35% tanpa mengorbankan kualitas.',
          interactiveEngineType: 'WORKFLOW_LAB',
          totalDurationSec: 540,
          xpRewardOnComplete: 280,
          lessons: [
            LmsLessonModel(
              id: 'phb-03-l1',
              courseId: 'phb-03',
              moduleNumber: 3,
              lessonNumber: 1,
              subchapterCode: 'B3.1',
              title: 'Alur Searah: Grinder → Tamp → Espresso → Pass',
              description:
                  'Mengurangi langkah silang antar barista saat *peak hour* menggunakan zonasi stasiun.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- Pisahkan zona **Hot Espresso**, **Cold Bar**, dan **Manual Brew Slow Bar**.\n'
                  '- Gunakan **QR Live Brew & Waiter Call** agar tamu mendapat pembaruan tanpa menumpuk di depan kasir.',
              formulasLatex: [
                {'label': 'Throughput Bar', 'latex': r'TH = \frac{3600}{t_{\text{cycle (detik)}}}\;(\text{cup/jam})'},
              ],
              storyboardScenes: [
                {'title': 'Stationing', 'detail': 'Staf tidak perlu berjalan lebih dari 2 langkah untuk satu siklus minuman.'},
              ],
              simulationConfig: {
                'lab_kind': 'BAR_THROUGHPUT_LAB',
                'title': 'Simulasi Kecepatan Layanan Bar',
                'defaults': {
                  'cycle_sec': 55.0,
                  'active_baristas': 2.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Tujuan utama memisahkan alur Cold Bar dan Hot Espresso adalah?',
                  options: [
                    'Mencegah tabrakan langkah barista dan mempercepat throughput jam sibuk',
                    'Menambah biaya listrik',
                    'Membatasi jumlah menu',
                  ],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Jika siklus rata-rata 1 minuman 60 detik, berapa throughput teoritis 1 stasiun per jam?',
                  options: ['30 cup/jam', '60 cup/jam', '120 cup/jam'],
                  answerIdx: 1,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'phb-03-l2',
              courseId: 'phb-03',
              moduleNumber: 3,
              lessonNumber: 2,
              subchapterCode: 'B3.2',
              title: 'Checklist QC Harian & Perawatan Mesin',
              description:
                  'Backflush harian, kalibrasi timbangan, sanitasi steam wand & catatan shift.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 95,
              keyTakeawaysMarkdown:
                  '- **Opening**: uji TDS air, dial-in espresso pertama, verifikasi stok susu & cup.\n'
                  '- **Closing**: *chemical backflush* mesin espresso, bersihkan hopper & lap steam wand.',
              formulasLatex: [
                {'label': 'Kepatuhan SOP', 'latex': r'Compliance\% = \frac{item_{\text{selesai}}}{item_{\text{total}}} \times 100\%'},
              ],
              storyboardScenes: [
                {'title': 'Shift Handover', 'detail': 'Catat gram sisa biji & temuan mesin untuk shift berikutnya.'},
              ],
              simulationConfig: {
                'lab_kind': 'SOP_CHECKLIST_LAB',
                'title': 'Audit Kesiapan Shift Kafe',
                'defaults': {
                  'water_tds_ppm': 110.0,
                  'backflush_done': true,
                  'scale_calibrated': true,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Tindakan wajib setiap penutupan shift pada mesin espresso adalah?',
                  options: [
                    'Membiarkan bubuk kopi di portafilter semalaman',
                    'Backflush grouphead & membersihkan steam wand menyeluruh',
                    'Menyiram panel elektronik dengan air keran',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Apa akibat langsung jika air seduh tidak difilter di kafe?',
                  options: [
                    'Penumpukan kerak kapur (scale) & rasa kopi flat/tumpul',
                    'Kopi otomatis menjadi lebih manis',
                    'Mesin bekerja tanpa listrik',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
          ],
        ),
        const LmsCourseModel(
          id: 'phb-04',
          slug: 'roastery-ecommerce-scaling',
          title: 'Bab 4: Skala Roastery, Marketplace & Retensi Tamu',
          subtitle: 'Membangun langganan biji kopi, ulasan Google & pengalaman digital',
          instructorName: 'Caffee Labs Origin & Business Faculty',
          difficulty: 'MASTER',
          requiredTier: 'Business',
          isUnlocked: true,
          competencyLevel: 'Business Architect',
          focusSummary: 'Mengubah tamu satu kali menjadi pelanggan tetap di kafe maupun Seller Hub.',
          interactiveEngineType: 'GROWTH_LAB',
          totalDurationSec: 540,
          xpRewardOnComplete: 320,
          lessons: [
            LmsLessonModel(
              id: 'phb-04-l1',
              courseId: 'phb-04',
              moduleNumber: 4,
              lessonNumber: 1,
              subchapterCode: 'B4.1',
              title: 'QR Google Review & Loop Loyalitas Meja',
              description:
                  'Mengoptimalkan paket QR 3-in-1 (Live Brew, Waiter Call, Google Review) untuk konversi organik.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 110,
              keyTakeawaysMarkdown:
                  '- Meminta ulasan tepat saat tamu selesai menikmati kopi melalui QR meja meningkatkan rasio ulasan hingga **3–5×**.\n'
                  '- Rating tinggi memperkuat peringkat organik kafe di **Beans Radar** & Google Maps.',
              formulasLatex: [
                {'label': 'Retention Rate', 'latex': r'CRR = \frac{E - N}{S} \times 100\%'},
              ],
              storyboardScenes: [
                {'title': 'Integrasi 3-in-1', 'detail': 'Cetak satu kartu meja rapi di menu QR Code 3 in 1 Business Mode.'},
              ],
              simulationConfig: {
                'lab_kind': 'REVIEW_LOOP_LAB',
                'title': 'Simulasi Konversi Ulasan QR',
                'defaults': {
                  'daily_tables': 40.0,
                  'scan_rate_pct': 18.0,
                  'review_rate_pct': 35.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Kapan momen paling efektif mengajak tamu scan QR Google Review?',
                  options: [
                    'Saat tamu baru mengantre panjang',
                    'Setelah tamu menikmati minuman dengan pelayanan cepat',
                    'Ketika meja belum dibersihkan',
                  ],
                  answerIdx: 1,
                ),
                LmsQuizQuestion(
                  question: 'Apa keunggulan QR 3-in-1 dibanding menaruh 3 kartu terpisah di meja?',
                  options: [
                    'Tampilan meja lebih rapi & konversi layanan lebih tinggi',
                    'Membatasi tamu hanya boleh memilih 1 layanan',
                    'Tidak membutuhkan koneksi internet',
                  ],
                  answerIdx: 0,
                ),
              ],
            ),
            LmsLessonModel(
              id: 'phb-04-l2',
              courseId: 'phb-04',
              moduleNumber: 4,
              lessonNumber: 2,
              subchapterCode: 'B4.2',
              title: 'Strategi Seller Hub & Paket Langganan Biji',
              description:
                  'Memperluas pendapatan di luar kursi kafe melalui penjualan beans & voucher digital.',
              kind: 'INTERACTIVE_LAB',
              durationSec: 270,
              xpReward: 110,
              keyTakeawaysMarkdown:
                  '- Jual biji kopi favorit bar di **Seller Hub** lengkap dengan rekomendasi resep seduh resmi kafe.\n'
                  '- Gunakan **voucher belanja** untuk mendorong pembelian ulang (*repeat order*) dalam 30 hari.',
              formulasLatex: [
                {'label': 'AOV (Order Value)', 'latex': r'AOV = \frac{\text{Total Revenue}}{\text{Total Orders}}'},
              ],
              storyboardScenes: [
                {'title': 'Sync Real-Time', 'detail': 'Pesanan marketplace langsung masuk ke antrean Seller Hub kafe.'},
              ],
              simulationConfig: {
                'lab_kind': 'SELLER_HUB_LAB',
                'title': 'Simulasi Pendapatan Digital Store',
                'defaults': {
                  'monthly_orders': 120.0,
                  'aov_rupiah': 115000.0,
                  'repeat_pct': 42.0,
                },
              },
              quizQuestions: [
                LmsQuizQuestion(
                  question: 'Manfaat strategis menjual biji kopi secara online melalui Seller Hub adalah?',
                  options: [
                    'Menciptakan arus kas berulang di luar kapasitas kursi fisik kafe',
                    'Menghilangkan kewajiban roasting',
                    'Menurunkan harga sewa gedung',
                  ],
                  answerIdx: 0,
                ),
                LmsQuizQuestion(
                  question: 'Strategi voucher paling sehat untuk mendorong repeat order adalah?',
                  options: [
                    'Voucher gratis tanpa batas untuk semua produk',
                    'Voucher potongan dengan minimal belanja (min_spend) terukur',
                    'Menutup toko tiap akhir pekan',
                  ],
                  answerIdx: 1,
                ),
              ],
            ),
          ],
        ),
      ];
}
