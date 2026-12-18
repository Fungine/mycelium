import { HttpClient } from '@angular/common/http';
import { Injectable } from '@angular/core';

@Injectable({ providedIn: 'root' })
export class NotifyService {
  private base = '';
  constructor(private http: HttpClient) {}

  notify(body: unknown) {
    return this.http.post('/api/trading/notify', body);
  }

  get(id: string) {
    return this.http.get(`${this.base}/api/trading/${id}`);
  }
}
