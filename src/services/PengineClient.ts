import { Pengine } from "../types/pengine";

interface QueryCallbackData {
  resolve: (stg: any) => void;
  reject: (stg: any) => void;
}

interface QueryCallbacks {

  /**
 * This interface represents a collection of `QueryCallbackData` objects, 
 * where each object is indexed by a dynamically assigned number (`key: number`).
 * The `[]` syntax allows for the creation of key-value pairs dynamically, meaning 
 * that the keys are not predefined and can be added as needed during runtime.
 */

  [key: number]: QueryCallbackData;
}

class PengineClient {

  private queryId: number = -1;
  private queryCallbacks: QueryCallbacks = {};
  private static instance: PengineClient | null = null;
  private static instancePromise: Promise<PengineClient> | null = null;
  private pengine: Pengine | null = null;

  static create(): Promise<PengineClient> {
    if (!this.instancePromise) {
      this.instancePromise = new Promise((resolve) => {
        this.instance = new PengineClient(() => {
          resolve(this.instance!);
        });
      });
    }
    return this.instancePromise;
  }

  private constructor(oncreate: () => void) {
    this.query = this.query.bind(this);
    this.handleSuccess = this.handleSuccess.bind(this);
    this.pengine = new window.Pengine({
      server: "http://localhost:3030/pengine",
      application: "proylcc",
      oncreate,
      onsuccess: this.handleSuccess,
      onfailure: this.handleFailure,
      onerror: this.handleError,
      destroy: false
    });
  }

  handleSuccess(response: any) {
    const { QueryId, Success, Error, ...queryAnswerData } = response.data[0];
    const success = Success === 1;
    if (this.queryCallbacks[QueryId]) {
      const { resolve, reject } = this.queryCallbacks[QueryId];
      if (Error !== "_") {
        reject(Error);
      } else if (success) {
        resolve({ ...queryAnswerData, more: response.more });
      } else {
        resolve(false);
      }
      delete this.queryCallbacks[QueryId];
    }
  }

  handleFailure() {
    console.log("Failure");
  }

  handleError(error: any) {
    throw error;
  }

  query(query: string): Promise<any> {
    return new Promise((resolve, reject) => {
      this.queryId++;
      this.queryCallbacks[this.queryId] = { resolve, reject };
      this.pengine!.ask(`catch((QueryId=${this.queryId},((${query}, Success = 1) ; Success = 0)), error(Error, _), (QueryId=${this.queryId}, Success = 0))`);
    });
  }

  next(): Promise<any> {
    return new Promise((resolve, reject) => {
      this.queryCallbacks[this.queryId] = { resolve, reject };
      this.pengine!.next();
    });
  }

  static stringify(obj: any): string {
    return window.Pengine.stringify(obj);
  }
}

export default PengineClient;