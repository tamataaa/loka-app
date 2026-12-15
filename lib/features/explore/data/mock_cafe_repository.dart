import 'package:loka/core/utils/geo_utils.dart';
import 'package:loka/features/explore/domain/cafe_repository.dart';
import 'package:loka/features/explore/domain/cafe_spot.dart';
import 'package:loka/features/explore/domain/wfc_filter.dart';

/// Seeded Kota Semarang WFC dataset matching `supabase/seed.sql`.
/// Allows Loka to run immediately without Supabase credentials.
class MockCafeRepository implements CafeRepository {
  MockCafeRepository();

  static final DateTime _anchor = DateTime.now();

  late final List<CafeSpot> _seedCafes = [
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000001',
      name: 'Kala Ruang Kopi & Kerja',
      slug: 'kala-ruang-tembalang',
      tagline: 'Meja komunal lebar + Wi-Fi fiber khusus nugas dan deep work',
      address: 'Jl. Prof. Soedarto No. 88, Tembalang, Semarang',
      district: 'Tembalang',
      city: 'Semarang',
      latitude: -7.0532,
      longitude: 110.4368,
      distanceMeters: 0,
      avgWifiDownMbps: 112.5,
      avgWifiUpMbps: 64.0,
      wifiStabilityNote: 'Biznet Dedicated — stabil untuk Zoom HD & push repo',
      outletAvailability: OutletAvailability.abundant,
      outletNotes: 'Setiap kursi meja panjang punya 2 colokan universal + USB-C',
      noiseLevel: NoiseLevel.quiet,
      noiseNotes:
          'Zona tenang lantai 2 bebas musik kencang, cocok buat meeting online',
      minMenuPriceIdr: 18000,
      recommendedMenu: 'Es Kopi Susu Kala (Rp18.000) / Americano (Rp18.000)',
      openTime: '07:00',
      closeTime: '01:00',
      is24Hours: false,
      isLateNight: true,
      hasMusholla: true,
      mushollaNotes:
          'Musholla bersih & ber-AC di lantai 1 belakang, tersedia mukena, sarung, dan tempat wudhu terpisah',
      hasMeetingRoom: true,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 78,
      peakHours: const [
        25, 10, 0, 0, 0, 0, 0, 15, 35, 55, 70, 65,
        55, 70, 82, 88, 78, 60, 55, 72, 85, 80, 62, 42,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 42,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 2)),
      photos: const [
        CafePhoto(
          id: 'p-01-1',
          url:
              'https://images.unsplash.com/photo-1554118811-1e0d58224f24?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.workspace,
          caption: 'Meja komunal lantai 2 dengan pencahayaan hangat',
        ),
        CafePhoto(
          id: 'p-01-2',
          url:
              'https://images.unsplash.com/photo-1497215842964-222b430dc094?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.outlets,
          caption: 'Deretan stopkontak universal di bawah setiap kursi',
        ),
        CafePhoto(
          id: 'p-01-3',
          url:
              'https://images.unsplash.com/photo-1495474472287-4d71bcdd2085?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.ambience,
          caption: 'Sudut fokus pagi hari di area Tembalang',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-01-1',
          reporterName: 'Dimas (IF Undip)',
          createdAt: _anchor.subtract(const Duration(hours: 2)),
          wifiDownMbps: 116.4,
          wifiUpMbps: 65.2,
          outletAvailability: OutletAvailability.abundant,
          noiseLevel: NoiseLevel.quiet,
          note:
              'Lantai 2 tenang banget buat ngerjain skripsi, musholla juga bersih & adem.',
        ),
        CafeReport(
          id: 'r-01-2',
          reporterName: 'Nadia R.',
          createdAt: _anchor.subtract(const Duration(hours: 9)),
          wifiDownMbps: 108.0,
          wifiUpMbps: 62.5,
          outletAvailability: OutletAvailability.abundant,
          noiseLevel: NoiseLevel.quiet,
          note:
              'Meeting 2 jam lancar tanpa putus, colokan gampang banget dicari.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000002',
      name: 'Sora Brew & Desk Pleburan',
      slug: 'sora-brew-pleburan',
      tagline:
          'Kafe produktivitas dekat pusat kota dengan ruang rapat kedap suara',
      address: 'Jl. Kusumawardani No. 14, Pleburan, Semarang Selatan',
      district: 'Pleburan',
      city: 'Semarang',
      latitude: -6.9938,
      longitude: 110.4256,
      distanceMeters: 0,
      avgWifiDownMbps: 94.0,
      avgWifiUpMbps: 52.0,
      wifiStabilityNote: 'Dual ISP failover — minim drop saat jam makan siang',
      outletAvailability: OutletAvailability.abundant,
      outletNotes: 'Colokan di bawah setiap meja indoor dan sepanjang bar jendela',
      noiseLevel: NoiseLevel.quiet,
      noiseNotes:
          'Playlist lo-fi pelan (<50 dB), mayoritas pengunjung bekerja pakai laptop',
      minMenuPriceIdr: 24000,
      recommendedMenu: 'Manual Brew V60 (Rp26.000) / Teh Melati Dingin (Rp24.000)',
      openTime: '08:00',
      closeTime: '23:30',
      is24Hours: false,
      isLateNight: true,
      hasMusholla: true,
      mushollaNotes:
          'Musholla nyaman di samping taman belakang, muat 4 orang sekaligus',
      hasMeetingRoom: true,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 64,
      peakHours: const [
        0, 0, 0, 0, 0, 0, 0, 0, 20, 45, 68, 75,
        70, 80, 85, 78, 62, 55, 60, 70, 65, 50, 35, 15,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1497366216548-37526070297c?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 37,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 5)),
      photos: const [
        CafePhoto(
          id: 'p-02-1',
          url:
              'https://images.unsplash.com/photo-1497366216548-37526070297c?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.workspace,
          caption: 'Area kerja indoor dan kaca ruang meeting',
        ),
        CafePhoto(
          id: 'p-02-2',
          url:
              'https://images.unsplash.com/photo-1519389950473-47ba0277781c?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.outlets,
          caption: 'Meja panjang dengan jalur kabel rapi',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-02-1',
          reporterName: 'Farhan Product',
          createdAt: _anchor.subtract(const Duration(hours: 5)),
          wifiDownMbps: 96.0,
          wifiUpMbps: 54.0,
          outletAvailability: OutletAvailability.abundant,
          noiseLevel: NoiseLevel.quiet,
          note:
              'Dekat Simpang Lima tapi super tenang. Musholla bersih dan wudhu lancar.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000003',
      name: 'Teras Aksara 24H',
      slug: 'teras-aksara-banyumanik',
      tagline: 'Spot lembur 24 jam andalan mahasiswa & developer Semarang Atas',
      address: 'Jl. Setiabudi No. 119, Srondol Kulon, Banyumanik, Semarang',
      district: 'Banyumanik',
      city: 'Semarang',
      latitude: -7.0648,
      longitude: 110.4152,
      distanceMeters: 0,
      avgWifiDownMbps: 78.0,
      avgWifiUpMbps: 41.5,
      wifiStabilityNote: 'Stabil sepanjang malam, ping < 18ms',
      outletAvailability: OutletAvailability.abundant,
      outletNotes: 'Stopkontak melimpah di area indoor AC dan semi-outdoor',
      noiseLevel: NoiseLevel.moderate,
      noiseNotes:
          'Agak hidup di jam 19:00–22:00, kembali tenang selepas pukul 23:00',
      minMenuPriceIdr: 15000,
      recommendedMenu: 'Es Teh Kampul (Rp15.000) / Kopi Tubruk Susu (Rp18.000)',
      openTime: '00:00',
      closeTime: '23:59',
      is24Hours: true,
      isLateNight: true,
      hasMusholla: true,
      mushollaNotes:
          'Musholla luas 24 jam dengan kipas angin dan perlengkapan sholat rapi',
      hasMeetingRoom: false,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 90,
      peakHours: const [
        45, 35, 28, 20, 15, 15, 20, 30, 40, 55, 65, 60,
        55, 65, 75, 78, 72, 68, 76, 88, 90, 82, 65, 52,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1521017432531-fbd92d768814?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 58,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 1)),
      photos: const [
        CafePhoto(
          id: 'p-03-1',
          url:
              'https://images.unsplash.com/photo-1521017432531-fbd92d768814?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.workspace,
          caption: 'Area indoor 24 jam dengan meja kayu lebar',
        ),
        CafePhoto(
          id: 'p-03-2',
          url:
              'https://images.unsplash.com/photo-1511920170033-f8396924c348?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.menu,
          caption: 'Menu kopi hemat untuk sesi lembur panjang',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-03-1',
          reporterName: 'Bintang Dev',
          createdAt: _anchor.subtract(const Duration(hours: 1)),
          wifiDownMbps: 80.2,
          wifiUpMbps: 42.0,
          outletAvailability: OutletAvailability.abundant,
          noiseLevel: NoiseLevel.moderate,
          note:
              'Lembur jam 11 malam makin sepi dan AC dingin, musholla buka terus 24 jam.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000004',
      name: 'Bilik Teduh Gajahmungkur',
      slug: 'bilik-teduh-gajahmungkur',
      tagline: 'Tenang di perbukitan Semarang dengan pencahayaan alami maksimal',
      address: 'Jl. Papandayan No. 27, Gajahmungkur, Semarang',
      district: 'Gajahmungkur',
      city: 'Semarang',
      latitude: -7.0085,
      longitude: 110.4095,
      distanceMeters: 0,
      avgWifiDownMbps: 68.5,
      avgWifiUpMbps: 38.0,
      wifiStabilityNote: 'Cukup kencang untuk video call & Figma kolaboratif',
      outletAvailability: OutletAvailability.moderate,
      outletNotes: 'Tersedia di semua meja tepi dinding dan meja komunal tengah',
      noiseLevel: NoiseLevel.quiet,
      noiseNotes:
          'Salah satu kafe paling hening di Semarang, cocok buat menulis & riset',
      minMenuPriceIdr: 25000,
      recommendedMenu: 'Caffe Latte (Rp28.000) / Lemon Tea (Rp25.000)',
      openTime: '07:30',
      closeTime: '21:30',
      is24Hours: false,
      isLateNight: false,
      hasMusholla: true,
      mushollaNotes: 'Musholla minimalis bersih di area patio samping, wudhu terpisah',
      hasMeetingRoom: true,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 48,
      peakHours: const [
        0, 0, 0, 0, 0, 0, 0, 15, 35, 55, 65, 58,
        50, 62, 72, 68, 55, 48, 45, 50, 42, 20, 0, 0,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 29,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 6)),
      photos: const [
        CafePhoto(
          id: 'p-04-1',
          url:
              'https://images.unsplash.com/photo-1501339847302-ac426a4a7cbb?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.ambience,
          caption: 'Pencahayaan jendela besar menghadap pepohonan',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-04-1',
          reporterName: 'Alya Writer',
          createdAt: _anchor.subtract(const Duration(hours: 6)),
          wifiDownMbps: 70.0,
          wifiUpMbps: 39.0,
          outletAvailability: OutletAvailability.moderate,
          noiseLevel: NoiseLevel.quiet,
          note: 'Suasananya beneran adem, nggak berisik buat fokus baca jurnal.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000005',
      name: 'Sudut Simpang Coffee Lab',
      slug: 'sudut-simpang-semarang',
      tagline: 'Akses cepat dekat Simpang Lima, Wi-Fi kencang untuk sprint singkat',
      address: 'Jl. Ahmad Yani No. 162, Karangkidul, Semarang Tengah',
      district: 'Simpang Lima',
      city: 'Semarang',
      latitude: -6.9901,
      longitude: 110.4228,
      distanceMeters: 0,
      avgWifiDownMbps: 128.0,
      avgWifiUpMbps: 72.0,
      wifiStabilityNote:
          'Koneksi tercepat di area pusat kota — hasil test konsisten >100 Mbps',
      outletAvailability: OutletAvailability.moderate,
      outletNotes:
          'Meja bar & sofa samping ada colokan; meja tengah perlu kabel ekstra',
      noiseLevel: NoiseLevel.moderate,
      noiseNotes:
          'Suasana urban cafe, masih nyaman pakai earphone ANC untuk call',
      minMenuPriceIdr: 28000,
      recommendedMenu: 'Cold Brew Citrus (Rp30.000) / Americano (Rp28.000)',
      openTime: '08:00',
      closeTime: '23:00',
      is24Hours: false,
      isLateNight: true,
      hasMusholla: false,
      mushollaNotes: null,
      hasMeetingRoom: true,
      hasIndoorAc: true,
      hasOutdoorArea: false,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 55,
      peakHours: const [
        0, 0, 0, 0, 0, 0, 0, 0, 25, 48, 68, 82,
        88, 80, 75, 78, 84, 90, 85, 78, 68, 52, 30, 0,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1453614512568-c4024d13c247?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 49,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 3)),
      photos: const [
        CafePhoto(
          id: 'p-05-1',
          url:
              'https://images.unsplash.com/photo-1453614512568-c4024d13c247?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.workspace,
          caption: 'Meja bar depan cocok buat kerja cepat 2–3 jam',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-05-1',
          reporterName: 'Kevin Remote',
          createdAt: _anchor.subtract(const Duration(hours: 3)),
          wifiDownMbps: 132.0,
          wifiUpMbps: 74.5,
          outletAvailability: OutletAvailability.moderate,
          noiseLevel: NoiseLevel.moderate,
          note:
              'Upload aset 2 GB kelar dalam hitungan menit. Catatan: belum ada musholla di dalam.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000006',
      name: 'Roastery Heritage Kota Lama',
      slug: 'roastery-heritage-kota-lama',
      tagline:
          'Nuansa gedung kolonial dengan meja kerja kayu solid dan langit-langit tinggi',
      address: 'Jl. Letjen Suprapto No. 41, Tanjung Mas, Semarang Utara',
      district: 'Kota Lama',
      city: 'Semarang',
      latitude: -6.9683,
      longitude: 110.4278,
      distanceMeters: 0,
      avgWifiDownMbps: 54.0,
      avgWifiUpMbps: 26.0,
      wifiStabilityNote:
          'Lancar di hari kerja, sedikit padat bandwidth di akhir pekan sore',
      outletAvailability: OutletAvailability.moderate,
      outletNotes: 'Tersedia di deretan kursi indoor pinggir jendela besar',
      noiseLevel: NoiseLevel.lively,
      noiseNotes:
          'Ramai wisatawan saat akhir pekan; hari Senin–Jumat pagi sangat kondusif',
      minMenuPriceIdr: 30000,
      recommendedMenu:
          'Filter Coffee Jawa Tengah (Rp32.000) / Ice Chocolate (Rp30.000)',
      openTime: '09:00',
      closeTime: '22:00',
      is24Hours: false,
      isLateNight: false,
      hasMusholla: true,
      mushollaNotes:
          'Musholla tersedia di gedung belakang (akses lewat koridor samping)',
      hasMeetingRoom: false,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 72,
      peakHours: const [
        0, 0, 0, 0, 0, 0, 0, 0, 0, 20, 38, 52,
        65, 68, 75, 85, 92, 90, 82, 75, 62, 40, 0, 0,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1445116572660-236099ec97a0?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 24,
      lastVerifiedAt: _anchor.subtract(const Duration(days: 1)),
      photos: const [
        CafePhoto(
          id: 'p-06-1',
          url:
              'https://images.unsplash.com/photo-1445116572660-236099ec97a0?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.ambience,
          caption: 'Interior heritage Kota Lama dengan meja kayu luas',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-06-1',
          reporterName: 'Salsa Desainer',
          createdAt: _anchor.subtract(const Duration(days: 1)),
          wifiDownMbps: 55.0,
          wifiUpMbps: 27.0,
          outletAvailability: OutletAvailability.moderate,
          noiseLevel: NoiseLevel.lively,
          note: 'Datang jam 9–12 siang hari kerja enak banget, sore mulai ramai.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000007',
      name: 'Niskala Study House',
      slug: 'niskala-sampangan',
      tagline: 'Ramah kantong mahasiswa dengan meja ergonomis dan banyak stopkontak',
      address: 'Jl. Menoreh Raya No. 63, Sampangan, Gajahmungkur, Semarang',
      district: 'Sampangan',
      city: 'Semarang',
      latitude: -7.0092,
      longitude: 110.3958,
      distanceMeters: 0,
      avgWifiDownMbps: 62.0,
      avgWifiUpMbps: 31.0,
      wifiStabilityNote: 'Stabil untuk kelas online dan upload tugas besar',
      outletAvailability: OutletAvailability.abundant,
      outletNotes: 'Colokan terpasang di tiap tiang dan di bawah hampir semua meja',
      noiseLevel: NoiseLevel.quiet,
      noiseNotes: 'Terdapat aturan volume pelan di ruangan ber-AC lantai 2',
      minMenuPriceIdr: 16000,
      recommendedMenu: 'Kopi Susu Gula Aren (Rp18.000) / Es Matcha (Rp16.000)',
      openTime: '08:00',
      closeTime: '00:00',
      is24Hours: false,
      isLateNight: true,
      hasMusholla: true,
      mushollaNotes: 'Musholla bersih di lantai 1 sebelah kasir, mukena selalu wangi',
      hasMeetingRoom: false,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: false,
      seatingCapacity: 60,
      peakHours: const [
        10, 0, 0, 0, 0, 0, 0, 0, 18, 35, 52, 58,
        50, 65, 78, 85, 82, 70, 74, 86, 88, 75, 55, 30,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 33,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 4)),
      photos: const [
        CafePhoto(
          id: 'p-07-1',
          url:
              'https://images.unsplash.com/photo-1517248135467-4c7edcad34c4?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.workspace,
          caption: 'Meja belajar ergonomis favorit mahasiswa Unnes & Unwahas',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-07-1',
          reporterName: 'Rizky Mhs',
          createdAt: _anchor.subtract(const Duration(hours: 4)),
          wifiDownMbps: 64.0,
          wifiUpMbps: 32.5,
          outletAvailability: OutletAvailability.abundant,
          noiseLevel: NoiseLevel.quiet,
          note: 'Harga mahasiswa banget, colokan melimpah, ada musholla bersih.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000008',
      name: 'Lini Kerja Pandanaran',
      slug: 'lini-kerja-pandanaran',
      tagline:
          'Hybrid coffee bar & coworking corner dengan bilik call kedap suara',
      address: 'Jl. Pandanaran No. 78, Pekunden, Semarang Tengah',
      district: 'Pandanaran',
      city: 'Semarang',
      latitude: -6.9862,
      longitude: 110.4148,
      distanceMeters: 0,
      avgWifiDownMbps: 145.0,
      avgWifiUpMbps: 92.0,
      wifiStabilityNote:
          'Fiber 200 Mbps khusus lantai kerja — unggah video & build cloud super cepat',
      outletAvailability: OutletAvailability.abundant,
      outletNotes: 'Power strip 4 lubang + USB di setiap meja kerja',
      noiseLevel: NoiseLevel.quiet,
      noiseNotes: 'Tersedia 2 phone booth gratis untuk meeting klien',
      minMenuPriceIdr: 32000,
      recommendedMenu: 'Flat White (Rp34.000) / Cold Brew Black (Rp32.000)',
      openTime: '07:30',
      closeTime: '22:30',
      is24Hours: false,
      isLateNight: false,
      hasMusholla: true,
      mushollaNotes:
          'Musholla eksklusif ber-AC di lantai 2 dengan tempat wudhu modern',
      hasMeetingRoom: true,
      hasIndoorAc: true,
      hasOutdoorArea: false,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 52,
      peakHours: const [
        0, 0, 0, 0, 0, 0, 0, 15, 40, 65, 80, 82,
        70, 78, 86, 84, 74, 58, 48, 42, 35, 20, 10, 0,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1524758631624-e2822e304c36?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 51,
      lastVerifiedAt: _anchor.subtract(const Duration(minutes: 90)),
      photos: const [
        CafePhoto(
          id: 'p-08-1',
          url:
              'https://images.unsplash.com/photo-1524758631624-e2822e304c36?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.workspace,
          caption: 'Corner fokus dengan power strip penuh',
        ),
        CafePhoto(
          id: 'p-08-2',
          url:
              'https://images.unsplash.com/photo-1497366811353-6870744d04b2?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.outlets,
          caption: 'Bilik meeting dan colokan di tiap meja kerja',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-08-1',
          reporterName: 'Raka UI/UX',
          createdAt: _anchor.subtract(const Duration(minutes: 90)),
          wifiDownMbps: 148.5,
          wifiUpMbps: 95.0,
          outletAvailability: OutletAvailability.abundant,
          noiseLevel: NoiseLevel.quiet,
          note:
              'Phone booth-nya top buat demo klien, upload file Figma ngebut, musholla adem.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000009',
      name: 'Selasar Candisari Espresso',
      slug: 'selasar-candisari',
      tagline: 'Pemandangan kota dari ketinggian dengan angin sejuk dan kopi spesialti',
      address: 'Jl. Sultan Agung No. 104, Wonotingal, Candisari, Semarang',
      district: 'Candisari',
      city: 'Semarang',
      latitude: -7.0159,
      longitude: 110.4211,
      distanceMeters: 0,
      avgWifiDownMbps: 46.0,
      avgWifiUpMbps: 22.0,
      wifiStabilityNote: 'Cukup untuk browsing, dokumen, dan audio meeting',
      outletAvailability: OutletAvailability.scarce,
      outletNotes:
          'Colokan terbatas di area indoor (sekitar 6 titik), datang lebih awal',
      noiseLevel: NoiseLevel.moderate,
      noiseNotes:
          'Sangat nyaman pagi–siang; mulai ramai untuk nongkrong menjelang sunset',
      minMenuPriceIdr: 26000,
      recommendedMenu: 'Cappuccino (Rp29.000) / Iced Lychee Tea (Rp26.000)',
      openTime: '08:00',
      closeTime: '22:00',
      is24Hours: false,
      isLateNight: false,
      hasMusholla: true,
      mushollaNotes: 'Musholla kecil bersih di area bawah dekat parkir',
      hasMeetingRoom: false,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 65,
      peakHours: const [
        0, 0, 0, 0, 0, 0, 0, 0, 15, 30, 45, 50,
        48, 55, 62, 74, 88, 94, 85, 78, 60, 35, 0, 0,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 19,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 12)),
      photos: const [
        CafePhoto(
          id: 'p-09-1',
          url:
              'https://images.unsplash.com/photo-1509042239860-f550ce710b93?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.ambience,
          caption: 'Suasana santai untuk kerja pagi di Candisari',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-09-1',
          reporterName: 'Hana Copywriter',
          createdAt: _anchor.subtract(const Duration(hours: 12)),
          wifiDownMbps: 44.0,
          wifiUpMbps: 21.0,
          outletAvailability: OutletAvailability.scarce,
          noiseLevel: NoiseLevel.moderate,
          note: 'Bawa baterai penuh karena colokan indoor lumayan rebutan siang hari.',
        ),
      ],
    ),
    CafeSpot(
      id: '11111111-1111-4111-8111-000000000010',
      name: 'Ruang Rintis Pedurungan',
      slug: 'ruang-rintis-pedurungan',
      tagline:
          'Hidden gem Semarang Timur dengan parkir luas, musholla nyaman, dan Wi-Fi ngebut',
      address: 'Jl. Majapahit No. 245, Gemah, Pedurungan, Semarang',
      district: 'Pedurungan',
      city: 'Semarang',
      latitude: -7.0044,
      longitude: 110.4612,
      distanceMeters: 0,
      avgWifiDownMbps: 86.0,
      avgWifiUpMbps: 48.0,
      wifiStabilityNote:
          'Koneksi lancar jaya, belum banyak yang tahu jadi bandwidth lega',
      outletAvailability: OutletAvailability.abundant,
      outletNotes: 'Semua meja indoor dan gazebo kerja punya colokan sendiri',
      noiseLevel: NoiseLevel.quiet,
      noiseNotes:
          'Tenang hampir sepanjang hari kerja, cocok untuk fokus tanpa distraksi',
      minMenuPriceIdr: 19000,
      recommendedMenu: 'Es Kopi Rintis (Rp19.000) / Nasi Bowl Ayam (Rp27.000)',
      openTime: '08:00',
      closeTime: '23:30',
      is24Hours: false,
      isLateNight: true,
      hasMusholla: true,
      mushollaNotes:
          'Musholla luas, adem, bersih dengan tempat wudhu tertutup dan sajadah lengkap',
      hasMeetingRoom: true,
      hasIndoorAc: true,
      hasOutdoorArea: true,
      hasParkingMotor: true,
      hasParkingCar: true,
      seatingCapacity: 70,
      peakHours: const [
        0, 0, 0, 0, 0, 0, 0, 0, 12, 25, 40, 48,
        45, 55, 62, 65, 60, 52, 58, 68, 64, 48, 30, 15,
      ],
      coverPhotoUrl:
          'https://images.unsplash.com/photo-1559925393-8be0ec4767c8?auto=format&fit=crop&w=1200&q=80',
      verifiedCount: 27,
      lastVerifiedAt: _anchor.subtract(const Duration(hours: 3)),
      photos: const [
        CafePhoto(
          id: 'p-10-1',
          url:
              'https://images.unsplash.com/photo-1559925393-8be0ec4767c8?auto=format&fit=crop&w=1200&q=80',
          category: PhotoCategory.workspace,
          caption: 'Meja luas dan jarak antar kursi lega',
        ),
      ],
      recentReports: [
        CafeReport(
          id: 'r-10-1',
          reporterName: 'Bagus Freelancer',
          createdAt: _anchor.subtract(const Duration(hours: 3)),
          wifiDownMbps: 88.5,
          wifiUpMbps: 49.0,
          outletAvailability: OutletAvailability.abundant,
          noiseLevel: NoiseLevel.quiet,
          note:
              'Hidden gem Semarang Timur! Parkir mobil lega, musholla super nyaman.',
        ),
      ],
    ),
  ];

  @override
  Future<List<CafeSpot>> fetchNearbyCafes({
    required double userLatitude,
    required double userLongitude,
    required WfcFilter filter,
    double radiusMeters = 20000,
  }) async {
    final withDistance = _seedCafes.map((cafe) {
      final distance = calculateDistanceMeters(
        lat1: userLatitude,
        lng1: userLongitude,
        lat2: cafe.latitude,
        lng2: cafe.longitude,
      );
      return cafe.copyWith(distanceMeters: distance);
    });

    final filtered = withDistance
        .where((cafe) => cafe.distanceMeters <= radiusMeters)
        .where(filter.matches)
        .toList();

    return filter.sortCafes(filtered);
  }

  @override
  Future<CafeSpot?> fetchCafeById(
    String id, {
    required double userLatitude,
    required double userLongitude,
  }) async {
    for (final cafe in _seedCafes) {
      if (cafe.id == id) {
        final distance = calculateDistanceMeters(
          lat1: userLatitude,
          lng1: userLongitude,
          lat2: cafe.latitude,
          lng2: cafe.longitude,
        );
        return cafe.copyWith(distanceMeters: distance);
      }
    }
    return null;
  }
}
