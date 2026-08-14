import { createSignal, createResource, Show, For } from 'solid-js';
import { api } from '../api/client';
import { haptic } from '../telegram/sdk';
import { calculateAge } from './Discover';
import { Heart, UserCheck, Eye, MapPin, Sparkles } from 'lucide-solid';

interface ProfileSummary {
  id: number;
  name: string;
  avatar: string;
  birth_date: string | null;
  city: string;
  isPremium: boolean;
}

export default function Likes() {
  const [activeTab, setActiveTab] = createSignal<'liked' | 'visits'>('liked');

  const [likedProfiles, { refetch: refetchLikes }] = createResource<ProfileSummary[]>(async () => {
    const res = await api.get<ProfileSummary[]>('/likeme');
    return res.success && res.results ? res.results : [];
  });

  const [visitors, { refetch: refetchVisits }] = createResource<ProfileSummary[]>(async () => {
    const res = await api.get<ProfileSummary[]>('/visitors');
    return res.success && res.results ? res.results : [];
  });

  const handleLikeBack = async (profile: ProfileSummary) => {
    haptic.impact('medium');
    try {
      const res = await api.post<{ is_match?: boolean }>(`/like/${profile.id}`);
      if (res.success) {
        haptic.notification('success');
        if (res.is_match) {
          alert(`Congratulations! You matched with ${profile.name}! You can now find them in the Matches tab.`);
        } else {
          alert(`Liked back successfully!`);
        }
        refetchLikes();
      }
    } catch (e) {
      console.error(e);
    }
  };

  const handleTabChange = (tab: 'liked' | 'visits') => {
    haptic.selection();
    setActiveTab(tab);
  };

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col p-4">
      {/* Tab bar header */}
      <div class="flex bg-zinc-100 dark:bg-zinc-900 rounded-full p-1 mb-6 shrink-0">
        <button
          onClick={() => handleTabChange('liked')}
          class="flex-1 py-2 text-xs font-bold rounded-full transition"
          classList={{
            'bg-white dark:bg-zinc-800 text-brand-500 shadow-sm': activeTab() === 'liked',
            'text-zinc-500 hover:text-zinc-700': activeTab() !== 'liked',
          }}
        >
          Who Liked Me
        </button>
        <button
          onClick={() => handleTabChange('visits')}
          class="flex-1 py-2 text-xs font-bold rounded-full transition"
          classList={{
            'bg-white dark:bg-zinc-800 text-brand-500 shadow-sm': activeTab() === 'visits',
            'text-zinc-500 hover:text-zinc-700': activeTab() !== 'visits',
          }}
        >
          Recent Visitors
        </button>
      </div>

      {/* Main Tab Panel */}
      <div class="flex-1 overflow-y-auto no-scrollbar min-h-0">
        <Show
          when={activeTab() === 'liked'}
          fallback={
            /* Recent Visitors Panel */
            <Show
              when={visitors.loading}
              fallback={
                <Show
                  when={visitors() && visitors()!.length > 0}
                  fallback={
                    <EmptyState
                      icon={<Eye class="w-8 h-8" />}
                      title="No Profile Visits Yet"
                      description="Share your profile or spend credits to unlock more visibility!"
                    />
                  }
                >
                  <div class="grid grid-cols-2 gap-3 pb-6">
                    <For each={visitors()}>
                      {visitor => (
                        <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 rounded-2xl overflow-hidden shadow-sm flex flex-col h-48 relative">
                          <img src={visitor.avatar || '/placeholder-avatar.jpg'} class="w-full h-32 object-cover" />
                          <div class="p-2.5 flex-1 flex flex-col justify-center">
                            <div class="flex items-center space-x-1">
                              <span class="font-bold text-xs truncate">{visitor.name}</span>
                              <span class="text-[10px] text-zinc-400">{calculateAge(visitor.birth_date)}</span>
                            </div>
                            <div class="text-[9px] text-zinc-400 flex items-center space-x-0.5">
                              <MapPin class="w-2.5 h-2.5 text-zinc-400 shrink-0" />
                              <span class="truncate">{visitor.city}</span>
                            </div>
                          </div>
                        </div>
                      )}
                    </For>
                  </div>
                </Show>
              }
            >
              <GridSkeleton />
            </Show>
          }
        >
          {/* Who Liked Me Panel */}
          <Show
            when={likedProfiles.loading}
            fallback={
              <Show
                when={likedProfiles() && likedProfiles()!.length > 0}
                fallback={
                  <EmptyState
                    icon={<Heart class="w-8 h-8 text-brand-500" />}
                    title="No Likes Yet"
                    description="Swipe right on more profiles to gain attention!"
                  />
                }
              >
                <div class="grid grid-cols-2 gap-3 pb-6">
                  <For each={likedProfiles()}>
                    {liker => (
                      <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 rounded-2xl overflow-hidden shadow-sm flex flex-col h-52 relative">
                        <img src={liker.avatar || '/placeholder-avatar.jpg'} class="w-full h-32 object-cover" />
                        <div class="p-2.5 flex-1 flex flex-col justify-between">
                          <div>
                            <div class="flex items-center space-x-1">
                              <span class="font-bold text-xs truncate">{liker.name}</span>
                              <span class="text-[10px] text-zinc-400">{calculateAge(liker.birth_date)}</span>
                            </div>
                            <div class="text-[9px] text-zinc-400 flex items-center space-x-0.5">
                              <MapPin class="w-2.5 h-2.5 text-zinc-400 shrink-0" />
                              <span class="truncate">{liker.city}</span>
                            </div>
                          </div>

                          <button
                            onClick={() => handleLikeBack(liker)}
                            class="w-full bg-brand-50 text-brand-600 dark:bg-brand-950/30 dark:text-brand-400 border border-brand-100 dark:border-brand-900/50 py-1.5 rounded-full text-[10px] font-bold uppercase tracking-wider flex items-center justify-center gap-1 active:scale-95 transition"
                          >
                            <Heart class="w-2.5 h-2.5 fill-current" /> Like Back
                          </button>
                        </div>
                      </div>
                    )}
                  </For>
                </div>
              </Show>
            }
          >
            <GridSkeleton />
          </Show>
        </Show>
      </div>
    </div>
  );
}

function GridSkeleton() {
  return (
    <div class="grid grid-cols-2 gap-3">
      <div class="h-48 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
      <div class="h-48 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
      <div class="h-48 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
      <div class="h-48 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
    </div>
  );
}

function EmptyState(props: { icon: any; title: string; description: string }) {
  return (
    <div class="h-full flex flex-col items-center justify-center p-6 text-center max-w-xs mx-auto space-y-3">
      <div class="w-16 h-16 rounded-full bg-zinc-100 dark:bg-zinc-900 flex items-center justify-center text-zinc-400">
        {props.icon}
      </div>
      <h3 class="font-bold text-zinc-800 dark:text-zinc-200">{props.title}</h3>
      <p class="text-xs text-zinc-400">{props.description}</p>
    </div>
  );
}
