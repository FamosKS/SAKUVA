export type CookieValue = {
  name: string;
  value: string;
  options?: Record<string, unknown>;
};

export type CookieStore = {
  getAll(): CookieValue[];
  setAll(values: CookieValue[]): void;
};

export function isReadOnlyCookieStoreError(error: unknown): boolean {
  return (
    error instanceof Error &&
    error.message.includes(
      "Cookies can only be modified in a Server Action or Route Handler",
    )
  );
}

export function createReadOnlyAwareCookieStore(
  cookieStore: CookieStore,
): CookieStore {
  return {
    getAll: () => cookieStore.getAll(),
    setAll: (values) => {
      try {
        cookieStore.setAll(values);
      } catch (error) {
        if (!isReadOnlyCookieStoreError(error)) {
          throw error;
        }
      }
    },
  };
}
