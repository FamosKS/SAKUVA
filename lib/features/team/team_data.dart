/// Verified SAKUVA development team profile data shared across mobile views.
final class SakuvaTeamMember {
  const SakuvaTeamMember({
    required this.fullName,
    required this.nim,
    required this.studyProgram,
    required this.role,
    required this.contribution,
  });

  final String fullName;
  final String nim;
  final String studyProgram;
  final String role;
  final String contribution;
}

const String kSakuvaTeamTitle = 'Tim Pengembang';
const String kSakuvaTeamEyebrow = 'Tentang SAKUVA';
const String kSakuvaTeamDescription =
    'Kenali tim mahasiswa Informatika di balik perancangan, pengembangan, dan penyempurnaan SAKUVA — "Uangmu, Lebih Terarah."';

const List<SakuvaTeamMember> kSakuvaTeamMembers = <SakuvaTeamMember>[
  SakuvaTeamMember(
    fullName: 'Famos Kinlyvent Sarumaha',
    nim: '24343034',
    studyProgram: 'Informatika',
    role: 'Pengembang',
    contribution: 'Bertanggung jawab atas proses pengembangan SAKUVA secara menyeluruh, mulai dari perencanaan, perancangan UI/UX, implementasi aplikasi web dan Android, pengembangan backend dan database, integrasi sistem, hingga pengujian, debugging, dan penyempurnaan produk.',
  ),
  SakuvaTeamMember(
    fullName: 'Muhammad Zahran',
    nim: '24343077',
    studyProgram: 'Informatika',
    role: 'Pengembang',
    contribution: 'Berkontribusi dalam proses pengembangan SAKUVA melalui diskusi kebutuhan sistem, pemberian masukan terhadap fitur dan pengalaman pengguna, serta dukungan dalam evaluasi dan pengujian aplikasi. Turut membantu memastikan solusi yang dikembangkan sesuai dengan tujuan dan kebutuhan pengguna.',
  ),
];
