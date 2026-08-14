import { createSignal } from 'solid-js';
import { createStore } from 'solid-js/store';
import { api, setToken, getToken } from '../api/client';
import { getTelegramWebApp, haptic } from '../telegram/sdk';

export interface DatingProfile {
  id: number;
  name: string;
  email: string | null;
  telephone: string;
  gender: number;
  birth_date: string | null;
  like_gender: number;
  about: string;
  avatar: string;
  city: string;
  country: string;
  lat: number | null;
  long: number | null;
  credit: number;
  isPremium: boolean;
  premium_end: string | null;
  verified: number | null;
  instagram: string | null;
  interests: string[];
  images: string[];
  is_online: boolean;
  last_seen_at: string | null;
  telegram_id?: number;
  username?: string;
}

export interface Story {
  id: number;
  media: string;
  ctype: 'image' | 'video';
  created_at: string;
}

export interface UserStories {
  user: {
    id: number;
    name: string;
    avatar: string;
  };
  stories: Story[];
}

export interface Match {
  id: number;
  name: string;
  avatar: string;
  about: string;
  city: string;
  isPremium: boolean;
  telegram_id?: string;
  username?: string;
  last_seen_at?: string;
  is_online?: boolean;
}

const [currentUser, setCurrentUser] = createSignal<DatingProfile | null>(null);
const [needsRegister, setNeedsRegister] = createSignal<boolean>(false);
const [isAuthLoading, setIsAuthLoading] = createSignal<boolean>(true);
const [activeTab, setActiveTab] = createSignal<'discover' | 'search' | 'likes' | 'matches' | 'stories' | 'profile'>('discover');

// Filter & Preference state
const [filters, setFilters] = createStore({
  gender: '',
  city: '',
  age_start: 18,
  age_end: 50,
});

export { currentUser, setCurrentUser, needsRegister, setNeedsRegister, isAuthLoading, setIsAuthLoading, activeTab, setActiveTab, filters, setFilters };

export const appStore = {
  async initApp() {
    setIsAuthLoading(true);
    const webApp = getTelegramWebApp();
    if (webApp) {
      webApp.ready();
      webApp.expand();
    }

    try {
      const token = getToken();
      if (token) {
        // Fetch profile using JWT
        const res = await api.get<DatingProfile>('/user/my');
        if (res.success && res.results) {
          setCurrentUser(res.results);
          setNeedsRegister(false);
        } else {
          // Token invalid or expired, attempt auth with Telegram initData
          await this.loginWithTelegram();
        }
      } else {
        await this.loginWithTelegram();
      }
    } catch (e) {
      console.error('Error during initApp:', e);
      // Ensure we don't block the user, allow fallback to login/register flow
      setNeedsRegister(true);
    } finally {
      setIsAuthLoading(false);
    }
  },

  async loginWithTelegram() {
    const webApp = getTelegramWebApp();
    const initData = webApp?.initData || '';

    if (!initData) {
      console.warn('Telegram initData is missing. Simulated environment or direct browser access.');
      setNeedsRegister(true);
      return;
    }

    try {
      const res = await api.post<DatingProfile>('/user/login', { telegram_init_data: initData });
      if (res.success && res.results) {
        setToken(res.token || '');
        setCurrentUser(res.results);
        setNeedsRegister(false);
        haptic.notification('success');
      } else if (res.needs_register) {
        setNeedsRegister(true);
      } else {
        console.error('Telegram authentication failed:', res.message);
        setNeedsRegister(true);
        haptic.notification('error');
      }
    } catch (e) {
      console.error('Error authenticating with Telegram:', e);
      setNeedsRegister(true);
    }
  },

  async registerUser(formData: FormData) {
    setIsAuthLoading(true);
    const webApp = getTelegramWebApp();
    const initData = webApp?.initData || '';
    if (initData) {
      formData.append('telegram_init_data', initData);
    }

    try {
      const res = await api.post<DatingProfile>('/user/create', formData);
      if (res.success && res.results) {
        setToken(res.token || '');
        setCurrentUser(res.results);
        setNeedsRegister(false);
        haptic.notification('success');
        return true;
      } else {
        console.error('Registration failed:', res.message);
        haptic.notification('error');
        alert(res.message || 'Registration failed');
        return false;
      }
    } catch (e) {
      console.error('Error creating profile:', e);
      return false;
    } finally {
      setIsAuthLoading(false);
    }
  },

  async logout() {
    setToken('');
    setCurrentUser(null);
    setNeedsRegister(true);
  },

  async spendCredits(amount: number): Promise<boolean> {
    const user = currentUser();
    if (!user) return false;
    if (user.credit < amount) {
      haptic.notification('warning');
      return false;
    }

    try {
      const res = await api.post<{ credit: number }>('/user/credit', { credit: amount });
      if (res.success && res.credit !== undefined) {
        setCurrentUser({ ...user, credit: res.credit });
        return true;
      }
    } catch (e) {
      console.error('Error spending credits:', e);
    }
    return false;
  }
};
