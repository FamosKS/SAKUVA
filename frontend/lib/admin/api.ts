import {
  FastApiError,
  createServerFastApiClient,
} from "../api/client";
import { AuthenticationRequiredError, ForbiddenError } from "../auth/guards";
import {
  isAdminAggregateListEnvelope,
  isAdminAuditLogListEnvelope,
  isBehaviorRuleEnvelope,
  isBehaviorRuleListEnvelope,
  isLearningModuleEnvelope,
  isLessonEnvelope,
  isLessonListEnvelope,
  type AdminAggregateListEnvelope,
  type AdminAuditLog,
  type AdminBehaviorRule,
  type AdminTimeWindow,
  type BehaviorRuleUpdate,
  type LearningModule,
  type LearningModuleWrite,
  type LessonDetail,
  type LessonWrite,
} from "../../schemas/admin";
import { isLearningModuleListEnvelope } from "../../schemas/financial";

export type ServerFastApiClient = ReturnType<typeof createServerFastApiClient>;

export function createAdminApi(client: ServerFastApiClient) {
  return {
    // WS-3 / F5-02: Admin Guidance CMS (Non-Quiz)
    async listModules(page = 1, pageSize = 50): Promise<LearningModule[]> {
      const response = await client.get("/api/v1/admin/learning/modules", {
        query: { page, page_size: pageSize },
        validate: isLearningModuleListEnvelope,
      });
      return response.data;
    },

    async createModule(payload: LearningModuleWrite): Promise<LearningModule> {
      const response = await client.post(
        "/api/v1/admin/learning/modules",
        payload,
        { validate: isLearningModuleEnvelope },
      );
      return response.data;
    },

    async updateModule(
      moduleId: string,
      payload: LearningModuleWrite,
    ): Promise<LearningModule> {
      const response = await client.put(
        `/api/v1/admin/learning/modules/${moduleId}`,
        payload,
        { validate: isLearningModuleEnvelope },
      );
      return response.data;
    },

    async archiveModule(moduleId: string): Promise<void> {
      await client.delete(`/api/v1/admin/learning/modules/${moduleId}`);
    },

    async listLessons(page = 1, pageSize = 50): Promise<LessonDetail[]> {
      const response = await client.get("/api/v1/admin/learning/lessons", {
        query: { page, page_size: pageSize },
        validate: isLessonListEnvelope,
      });
      return response.data;
    },

    async createLesson(payload: LessonWrite): Promise<LessonDetail> {
      const response = await client.post(
        "/api/v1/admin/learning/lessons",
        payload,
        { validate: isLessonEnvelope },
      );
      return response.data;
    },

    async updateLesson(
      lessonId: string,
      payload: LessonWrite,
    ): Promise<LessonDetail> {
      const response = await client.put(
        `/api/v1/admin/learning/lessons/${lessonId}`,
        payload,
        { validate: isLessonEnvelope },
      );
      return response.data;
    },

    async archiveLesson(lessonId: string): Promise<void> {
      await client.delete(`/api/v1/admin/learning/lessons/${lessonId}`);
    },

    // WS-3 / F5-02: Immutable Admin Audit Viewer (Read-Only)
    async listAuditLogs(page = 1, pageSize = 20): Promise<AdminAuditLog[]> {
      const response = await client.get("/api/v1/admin/audit-logs", {
        query: { page, page_size: pageSize },
        validate: isAdminAuditLogListEnvelope,
      });
      return response.data;
    },

    // WS-4 & WS-5: Behavior Rules Viewer & Concurrency-Safe Governance (P5-D06)
    async listBehaviorRules(): Promise<AdminBehaviorRule[]> {
      const response = await client.get("/api/v1/admin/behavior-rules", {
        validate: isBehaviorRuleListEnvelope,
      });
      return response.data;
    },

    async getBehaviorRule(ruleKey: string): Promise<AdminBehaviorRule> {
      const response = await client.get(
        `/api/v1/admin/behavior-rules/${encodeURIComponent(ruleKey)}`,
        { validate: isBehaviorRuleEnvelope },
      );
      return response.data;
    },

    async updateBehaviorRule(
      ruleKey: string,
      payload: BehaviorRuleUpdate,
    ): Promise<AdminBehaviorRule> {
      const response = await client.patch(
        `/api/v1/admin/behavior-rules/${encodeURIComponent(ruleKey)}`,
        payload,
        { validate: isBehaviorRuleEnvelope },
      );
      return response.data;
    },

    // WS-6 / F5-03: Privacy-Hardened Admin Aggregate Analytics (C-02 / P5-D05)
    async getOverviewAnalytics(
      window: AdminTimeWindow = "LAST_30_DAYS",
    ): Promise<AdminAggregateListEnvelope> {
      return client.get("/api/v1/admin/dashboard/overview", {
        query: { window },
        validate: isAdminAggregateListEnvelope,
      });
    },

    async getLearningAnalytics(
      window: AdminTimeWindow = "LAST_30_DAYS",
    ): Promise<AdminAggregateListEnvelope> {
      return client.get("/api/v1/admin/dashboard/learning", {
        query: { window },
        validate: isAdminAggregateListEnvelope,
      });
    },
  };
}

export type AdminApi = ReturnType<typeof createAdminApi>;

export function formatAdminError(error: unknown): string {
  if (error instanceof AuthenticationRequiredError) {
    return "Sesi administrator tidak valid atau telah berakhir. Silakan masuk kembali.";
  }
  if (error instanceof ForbiddenError) {
    return "Akses ditolak. Hanya administrator berwenang yang dapat menjalankan operasi ini.";
  }
  if (error instanceof FastApiError) {
    if (error.status === 401) {
      return "Sesi administrator telah berakhir. Silakan masuk kembali.";
    }
    if (error.status === 403) {
      return "Akses ditolak. Peran administrator terpercaya diperlukan.";
    }
    if (error.status === 404) {
      return "Data konten atau aturan yang diminta tidak ditemukan.";
    }
    if (error.status === 409) {
      return `Operasi tidak dapat dilakukan karena konflik data: ${error.userMessage}`;
    }
    if (error.status === 422 || error.status === 400) {
      return `Periksa kembali data yang dimasukkan: ${error.userMessage}`;
    }
    if (error.status === 429) {
      if (error.retryAfterSeconds !== null) {
        return `Batas permintaan analitik (20 permintaan per 60 detik) tercapai. Silakan coba lagi dalam ${error.retryAfterSeconds} detik.`;
      }
      return "Batas permintaan analitik (20 permintaan per 60 detik) tercapai. Silakan tunggu sebentar sebelum mencoba lagi.";
    }
    return "Layanan administrasi sedang tidak tersedia. Silakan coba lagi nanti.";
  }
  return "Terjadi kendala saat memproses permintaan administrasi.";
}
