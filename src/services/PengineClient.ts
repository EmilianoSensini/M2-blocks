import { 
  Pengine 
} from "../types/pengine";
import { 
  PengineResponse, 
  QueryBindings, 
  QueryCallbacks, 
  QuerySuccess 
} from "../types/query";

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

  private handleSuccess(response: PengineResponse) {
    const { QueryId, Success, Error, ...queryAnswerData } = response.data[0];
    const success = Success === QuerySuccess.SUCCESS;
  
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

  private handleFailure() {
    console.log("Failure");
  }

  private handleError(error: any) {
    throw error;
  }

  query(query: string): Promise<QueryBindings> {
    return new Promise((resolve, reject) => {
      this.queryId++;
      this.queryCallbacks[this.queryId] = { resolve, reject };
      this.pengine!.ask(`catch((QueryId=${this.queryId},((${query}, Success = 1) ; Success = 0)), error(Error, _), (QueryId=${this.queryId}, Success = 0))`);
    });
  }

  next(): Promise<QueryBindings> {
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