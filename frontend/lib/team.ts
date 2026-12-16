export interface TeamMember {
  readonly fullName: string;
  readonly nim: string;
  readonly studyProgram: string;
  readonly role: string;
  readonly contribution: string;
}

export const SAKUVA_TEAM_PAGE = {
  title: "Tim Pengembang",
  eyebrow: "Tentang SAKUVA",
  description:
    'Kenali tim mahasiswa Informatika di balik perancangan, pengembangan, dan penyempurnaan SAKUVA — "Uangmu, Lebih Terarah."',
} as const;

export const SAKUVA_TEAM_MEMBERS: readonly TeamMember[] = [
  {
    fullName: "Famos Kinlyvent Sarumaha",
    nim: "24343034",
    studyProgram: "Informatika",
    role: "Pengembang",
    contribution:
      "Bertanggung jawab atas proses pengembangan SAKUVA secara menyeluruh, mulai dari perencanaan, perancangan UI/UX, implementasi aplikasi web dan Android, pengembangan backend dan database, integrasi sistem, hingga pengujian, debugging, dan penyempurnaan produk.",
  },
  {
    fullName: "Muhammad Zahran",
    nim: "24343077",
    studyProgram: "Informatika",
    role: "Pengembang",
    contribution:
      "Berkontribusi dalam proses pengembangan SAKUVA melalui diskusi kebutuhan sistem, pemberian masukan terhadap fitur dan pengalaman pengguna, serta dukungan dalam evaluasi dan pengujian aplikasi. Turut membantu memastikan solusi yang dikembangkan sesuai dengan tujuan dan kebutuhan pengguna.",
  },
] as const;
