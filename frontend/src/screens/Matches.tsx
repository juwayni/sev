import { createResource, Show, For, createSignal } from 'solid-js';
import { api } from '../api/client';
import { haptic } from '../telegram/sdk';
import { calculateAge } from './Discover';
import { MessageSquare, MapPin, ExternalLink, X, Globe, Phone } from 'lucide-solid';

interface MatchUser {
  id: number;
  name: string;
  avatar: string;
  about: string;
  city: string;
  country: string;
  birth_date: string | null;
  telegram_id?: string;
  username?: string;
  instagram?: string;
}

interface MatchConversation {
  id: number; // other user's id
  user: MatchUser;
}

export default function Matches() {
  const [selectedMatch, setSelectedMatch] = createSignal<MatchUser | null>(null);

  const [matches, { refetch }] = createResource<MatchConversation[]>(async () => {
    // In Hono, GET /conversations returns { success: true, results: [...] }
    const res = await api.get<MatchConversation[]>('/conversations');
    return res.success && res.results ? res.results : [];
  });

  const openTelegramChat = (user: MatchUser) => {
    haptic.impact('medium');
    let url = '';
    if (user.username) {
      url = `https://t.me/${user.username}`;
    } else if (user.telegram_id) {
      url = `tg://user?id=${user.telegram_id}`;
    } else {
      url = `tg://user?id=${user.id}`;
    }
    window.open(url, '_blank');
  };

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col p-4 relative overflow-hidden">
      <div class="mb-4 shrink-0">
        <h1 class="text-xl font-bold flex items-center gap-2">
          <MessageSquare class="w-5 h-5 text-brand-500" /> Your Matches
        </h1>
        <p class="text-xs text-zinc-400">Tap a profile to chat natively on Telegram!</p>
      </div>

      {/* Grid of Matches */}
      <div class="flex-1 overflow-y-auto no-scrollbar min-h-0">
        <Show
          when={matches.loading}
          fallback={
            <Show
              when={matches() && matches()!.length > 0}
              fallback={
                <div class="h-full flex flex-col items-center justify-center p-6 text-center max-w-xs mx-auto space-y-3">
                  <div class="w-16 h-16 rounded-full bg-zinc-100 dark:bg-zinc-900 flex items-center justify-center text-zinc-400">
                    <MessageSquare class="w-8 h-8" />
                  </div>
                  <h3 class="font-bold">No Matches Yet</h3>
                  <p class="text-xs text-zinc-400">Keep swiping! Once someone likes you back, they'll appear here.</p>
                </div>
              }
            >
              <div class="grid grid-cols-2 gap-3 pb-6">
                <For each={matches()}>
                  {conv => (
                    <div
                      onClick={() => { haptic.impact('light'); setSelectedMatch(conv.user); }}
                      class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 rounded-2xl overflow-hidden shadow-sm active:scale-98 transition flex flex-col h-52 cursor-pointer relative"
                    >
                      <img src={conv.user.avatar || '/placeholder-avatar.jpg'} class="w-full h-32 object-cover" />
                      <div class="p-2.5 flex-1 flex flex-col justify-center">
                        <div class="flex items-center space-x-1">
                          <span class="font-bold text-xs truncate">{conv.user.name}</span>
                          <span class="text-[10px] text-zinc-400">{calculateAge(conv.user.birth_date)}</span>
                        </div>
                        <div class="text-[9px] text-zinc-400 flex items-center space-x-0.5 mt-0.5">
                          <MapPin class="w-2.5 h-2.5 text-zinc-400 shrink-0" />
                          <span class="truncate">{conv.user.city}</span>
                        </div>
                      </div>
                    </div>
                  )}
                </For>
              </div>
            </Show>
          }
        >
          {/* Skeleton Grid */}
          <div class="grid grid-cols-2 gap-3">
            <div class="h-52 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
            <div class="h-52 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
          </div>
        </Show>
      </div>

      {/* Match details bottom sheet / card */}
      <Show when={selectedMatch()}>
        {user => (
          <div class="absolute inset-0 bg-black/60 backdrop-blur-sm z-50 flex flex-col justify-end">
            <div class="bg-white dark:bg-zinc-900 rounded-t-[32px] overflow-hidden flex flex-col h-[85%] max-h-[85%]">
              <div class="relative h-64 bg-zinc-200 shrink-0">
                <img src={user().avatar || '/placeholder-avatar.jpg'} class="w-full h-full object-cover" />
                <button
                  onClick={() => setSelectedMatch(null)}
                  class="absolute top-4 right-4 bg-black/30 backdrop-blur-md p-2 rounded-full text-white"
                >
                  <X class="w-5 h-5" />
                </button>
              </div>

              <div class="p-6 flex-1 overflow-y-auto no-scrollbar flex flex-col justify-between">
                <div class="space-y-4">
                  <div>
                    <h2 class="text-2xl font-black">{user().name}, {calculateAge(user().birth_date)}</h2>
                    <div class="flex items-center space-x-1.5 text-zinc-500 text-xs font-semibold mt-1.5">
                      <MapPin class="w-3.5 h-3.5 text-brand-500" />
                      <span>{user().city}, {user().country}</span>
                    </div>
                  </div>

                  <Show when={user().about}>
                    <div>
                      <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">About</h4>
                      <p class="text-zinc-600 dark:text-zinc-300 text-sm leading-relaxed whitespace-pre-line">{user().about}</p>
                    </div>
                  </Show>

                  <Show when={user().instagram}>
                    <div class="flex items-center space-x-2 text-xs text-zinc-500 font-semibold bg-zinc-50 dark:bg-zinc-800 p-2.5 rounded-xl">
                      <Globe class="w-4 h-4 text-brand-500" />
                      <span>Instagram: @{user().instagram}</span>
                    </div>
                  </Show>
                </div>

                <div class="flex space-x-3 mt-8 shrink-0">
                  <button
                    onClick={() => setSelectedMatch(null)}
                    class="flex-1 border border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500 font-bold py-3 px-6 rounded-full transition active:scale-95"
                  >
                    Close
                  </button>
                  <button
                    onClick={() => openTelegramChat(user())}
                    class="flex-1 bg-gradient-to-tr from-brand-500 to-rose-600 text-white font-bold py-3 px-6 rounded-full flex items-center justify-center gap-1.5 shadow-md shadow-rose-500/10 transition active:scale-95"
                  >
                    <ExternalLink class="w-4 h-4" /> Start Chat
                  </button>
                </div>
              </div>
            </div>
          </div>
        )}
      </Show>
    </div>
  );
}
