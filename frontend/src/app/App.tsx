import { createEffect, Show } from 'solid-js';
import { Router, Route, useNavigate, useLocation } from '@solidjs/router';
import {
  currentUser,
  needsRegister,
  isAuthLoading,
  appStore,
  activeTab,
  setActiveTab
} from '../stores/appStore';
import { haptic } from '../telegram/sdk';

// Screens
import Discover from '../screens/Discover';
import Search from '../screens/Search';
import Likes from '../screens/Likes';
import Matches from '../screens/Matches';
import Stories from '../screens/Stories';
import Profile from '../screens/Profile';
import Register from '../screens/Register';
import Premium from '../screens/Premium';
import Credits from '../screens/Credits';
import Settings from '../screens/Settings';
import Safety from '../screens/Safety';

// Icons (from lucide-solid)
import {
  Compass,
  Search as SearchIcon,
  Heart,
  MessageCircle,
  Clock,
  User,
  Crown,
  Coins
} from 'lucide-solid';

function AppLayout(props: any) {
  const navigate = useNavigate();
  const location = useLocation();

  // Redirect to register if needed
  createEffect(() => {
    if (needsRegister()) {
      navigate('/register');
    } else if (currentUser() && location.pathname === '/register') {
      navigate('/');
    }
  });

  const handleTabClick = (tab: 'discover' | 'search' | 'likes' | 'matches' | 'stories' | 'profile') => {
    haptic.selection();
    setActiveTab(tab);
    navigate('/');
  };

  return (
    <div class="h-full w-full flex flex-col bg-white dark:bg-zinc-950 text-zinc-900 dark:text-zinc-50 overflow-hidden select-none">
      {/* Header */}
      <header class="h-14 border-b border-zinc-100 dark:border-zinc-900 px-4 flex items-center justify-between shrink-0">
        <div class="flex items-center space-x-2">
          <span class="text-xl font-black bg-gradient-to-r from-brand-500 to-rose-600 bg-clip-text text-transparent">
            Sevgilim
          </span>
          <Show when={currentUser()?.isPremium}>
            <span class="bg-amber-100 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 text-[10px] font-bold px-1.5 py-0.5 rounded-full uppercase tracking-wider flex items-center gap-0.5">
              <Crown class="w-2.5 h-2.5 fill-current" /> PRO
            </span>
          </Show>
        </div>

        {/* Action icons like Credits and Premium */}
        <Show when={currentUser()}>
          <div class="flex items-center space-x-3">
            <button
              onClick={() => { haptic.impact('light'); navigate('/credits'); }}
              class="flex items-center space-x-1 bg-zinc-50 dark:bg-zinc-900 hover:bg-zinc-100 dark:hover:bg-zinc-800 transition active:scale-95 px-2.5 py-1 rounded-full text-xs font-semibold"
            >
              <Coins class="w-3.5 h-3.5 text-amber-500" />
              <span>{currentUser()?.credit}</span>
            </button>
            <Show when={!currentUser()?.isPremium}>
              <button
                onClick={() => { haptic.impact('medium'); navigate('/premium'); }}
                class="bg-gradient-to-r from-brand-500 to-rose-600 text-white shadow-sm hover:opacity-90 transition active:scale-95 px-2.5 py-1 rounded-full text-xs font-semibold flex items-center gap-1"
              >
                <Crown class="w-3 h-3" /> Upgrade
              </button>
            </Show>
          </div>
        </Show>
      </header>

      {/* Main Content Area */}
      <main class="flex-1 overflow-hidden relative">
        {props.children}
      </main>

      {/* Tab Bar Navigation */}
      <Show when={currentUser()}>
        <nav class="h-16 border-t border-zinc-100 dark:border-zinc-900 px-2 flex items-center justify-around shrink-0 bg-white dark:bg-zinc-950 pb-safe">
          <button
            onClick={() => handleTabClick('discover')}
            class="flex flex-col items-center justify-center flex-1 h-full py-1 transition-all active:scale-95"
            classList={{
              'text-brand-500 font-semibold': activeTab() === 'discover',
              'text-zinc-400 dark:text-zinc-600': activeTab() !== 'discover'
            }}
          >
            <Compass class="w-5 h-5 mb-0.5" classList={{ 'stroke-[2.5px]': activeTab() === 'discover' }} />
            <span class="text-[10px]">Discover</span>
          </button>

          <button
            onClick={() => handleTabClick('search')}
            class="flex flex-col items-center justify-center flex-1 h-full py-1 transition-all active:scale-95"
            classList={{
              'text-brand-500 font-semibold': activeTab() === 'search',
              'text-zinc-400 dark:text-zinc-600': activeTab() !== 'search'
            }}
          >
            <SearchIcon class="w-5 h-5 mb-0.5" classList={{ 'stroke-[2.5px]': activeTab() === 'search' }} />
            <span class="text-[10px]">Search</span>
          </button>

          <button
            onClick={() => handleTabClick('likes')}
            class="flex flex-col items-center justify-center flex-1 h-full py-1 transition-all active:scale-95"
            classList={{
              'text-brand-500 font-semibold': activeTab() === 'likes',
              'text-zinc-400 dark:text-zinc-600': activeTab() !== 'likes'
            }}
          >
            <Heart class="w-5 h-5 mb-0.5" classList={{ 'stroke-[2.5px]': activeTab() === 'likes' }} />
            <span class="text-[10px]">Likes</span>
          </button>

          <button
            onClick={() => handleTabClick('matches')}
            class="flex flex-col items-center justify-center flex-1 h-full py-1 transition-all active:scale-95"
            classList={{
              'text-brand-500 font-semibold': activeTab() === 'matches',
              'text-zinc-400 dark:text-zinc-600': activeTab() !== 'matches'
            }}
          >
            <MessageCircle class="w-5 h-5 mb-0.5" classList={{ 'stroke-[2.5px]': activeTab() === 'matches' }} />
            <span class="text-[10px]">Matches</span>
          </button>

          <button
            onClick={() => handleTabClick('stories')}
            class="flex flex-col items-center justify-center flex-1 h-full py-1 transition-all active:scale-95"
            classList={{
              'text-brand-500 font-semibold': activeTab() === 'stories',
              'text-zinc-400 dark:text-zinc-600': activeTab() !== 'stories'
            }}
          >
            <Clock class="w-5 h-5 mb-0.5" classList={{ 'stroke-[2.5px]': activeTab() === 'stories' }} />
            <span class="text-[10px]">Stories</span>
          </button>

          <button
            onClick={() => handleTabClick('profile')}
            class="flex flex-col items-center justify-center flex-1 h-full py-1 transition-all active:scale-95"
            classList={{
              'text-brand-500 font-semibold': activeTab() === 'profile',
              'text-zinc-400 dark:text-zinc-600': activeTab() !== 'profile'
            }}
          >
            <User class="w-5 h-5 mb-0.5" classList={{ 'stroke-[2.5px]': activeTab() === 'profile' }} />
            <span class="text-[10px]">Profile</span>
          </button>
        </nav>
      </Show>
    </div>
  );
}

function MainTabs() {
  return (
    <Show
      when={activeTab() === 'discover'}
      fallback={
        <Show
          when={activeTab() === 'search'}
          fallback={
            <Show
              when={activeTab() === 'likes'}
              fallback={
                <Show
                  when={activeTab() === 'matches'}
                  fallback={
                    <Show
                      when={activeTab() === 'stories'}
                      fallback={<Profile />}
                    >
                      <Stories />
                    </Show>
                  }
                >
                  <Matches />
                </Show>
              }
            >
              <Likes />
            </Show>
          }
        >
          <Search />
        </Show>
      }
    >
      <Discover />
    </Show>
  );
}

export default function App() {
  // Initialize App on mount
  appStore.initApp();

  return (
    <Show
      when={!isAuthLoading()}
      fallback={
        <div class="h-full w-full flex flex-col items-center justify-center bg-white dark:bg-zinc-950">
          <div class="flex flex-col items-center space-y-4 animate-pulse">
            <div class="w-16 h-16 rounded-3xl bg-gradient-to-tr from-brand-500 to-rose-600 flex items-center justify-center shadow-md shadow-rose-500/20">
              <span class="text-white text-3xl font-black">S</span>
            </div>
            <div class="text-center">
              <h2 class="text-lg font-bold text-zinc-900 dark:text-zinc-50">Sevgilim</h2>
              <p class="text-xs text-zinc-400 dark:text-zinc-600">Loading your dating experience...</p>
            </div>
          </div>
        </div>
      }
    >
      <Router>
        <AppLayout>
          <Route path="/" component={MainTabs} />
          <Route path="/register" component={Register} />
          <Route path="/premium" component={Premium} />
          <Route path="/credits" component={Credits} />
          <Route path="/settings" component={Settings} />
          <Route path="/safety" component={Safety} />
        </AppLayout>
      </Router>
    </Show>
  );
}
