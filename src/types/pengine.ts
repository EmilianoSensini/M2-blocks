export interface Pengine {
  ask(query: string): void;
  next(): void;
  destroy(): void;
}

export interface PengineConstructor {
  new (config: {
    server: string;
    application: string;
    oncreate: () => void;
    onsuccess: (response: any) => void;
    onfailure: () => void;
    onerror: (error: any) => void;
    destroy: boolean;
  }): Pengine;

  stringify(obj: any): string;
}