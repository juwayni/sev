import { getTelegramWebApp } from '../telegram/sdk';

const BASE_URL = (import.meta as any).env.VITE_API_URL || 'http://localhost:8787';

export interface ApiResponse<T> {
  success: boolean;
  message?: string;
  results?: T;
  [key: string]: any;
}

let cachedToken: string | null = localStorage.getItem('sevgilim_jwt');

export function setToken(token: string) {
  cachedToken = token;
  if (token) {
    localStorage.setItem('sevgilim_jwt', token);
  } else {
    localStorage.removeItem('sevgilim_jwt');
  }
}

export function getToken(): string | null {
  return cachedToken;
}

async function request<T>(path: string, options: RequestInit = {}): Promise<ApiResponse<T>> {
  const url = `${BASE_URL}${path}`;
  const headers = new Headers(options.headers || {});

  // Set standard headers
  if (!headers.has('Content-Type') && !(options.body instanceof FormData)) {
    headers.set('Content-Type', 'application/json');
  }

  // Set Authorization header: use JWT if available, else fallback to Telegram initData for auth endpoints
  if (cachedToken) {
    headers.set('Authorization', `Bearer ${cachedToken}`);
  } else {
    const webApp = getTelegramWebApp();
    if (webApp && webApp.initData) {
      headers.set('X-Telegram-Init-Data', webApp.initData);
    }
  }

  const response = await fetch(url, {
    ...options,
    headers,
  });

  if (response.status === 401) {
    // Session expired or unauthorized
    setToken('');
  }

  const data = await response.json();
  return data as ApiResponse<T>;
}

export const api = {
  get<T>(path: string, options?: RequestInit) {
    return request<T>(path, { ...options, method: 'GET' });
  },
  post<T>(path: string, body?: any, options?: RequestInit) {
    return request<T>(path, {
      ...options,
      method: 'POST',
      body: body instanceof FormData ? body : JSON.stringify(body),
    });
  },
  put<T>(path: string, body?: any, options?: RequestInit) {
    return request<T>(path, {
      ...options,
      method: 'PUT',
      body: body instanceof FormData ? body : JSON.stringify(body),
    });
  },
  delete<T>(path: string, options?: RequestInit) {
    return request<T>(path, { ...options, method: 'DELETE' });
  },
};
