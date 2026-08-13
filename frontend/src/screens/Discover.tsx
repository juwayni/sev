import { createSignal, createResource, Show, For } from 'solid-js';
import { api } from '../api/client';
import { haptic } from '../telegram/sdk';
import { Heart, X, AlertTriangle, MapPin, Sparkles, UserCheck, ChevronLeft, ChevronRight, MessageCircle } from 'lucide-solid';

export interface ProfileCardData {
  id: number;
  name: string;
  avatar: string;
  birth_date: string | null;
  about: string;
  city: string;
  country: string;
  distance_km?: number;
  gender: number;
  isPremium: boolean;
  interests?: string[];
  images?: string[];
  username?: string;
  telegram_id?: string;
}

export function calculateAge(birthDateString: string | null): number {
  if (!birthDateString) return 24;
  try {
    const today = new Date();
    const birthDate = new Date(birthDateString);
    let age = today.getFullYear() - birthDate.getFullYear();
    const m = today.getMonth() - birthDate.getMonth();
    if (m < 0 || (m === 0 && today.getDate() < birthDate.getDate())) {
      age--;
    }
    return age;
  } catch {
    return 24;
  }
}

async function fetchRandomProfiles() {
  const res = await api.get<ProfileCardData[]>('/discover?tab=recommended');
  return res.success && res.results ? res.results : [];
}

export default function Discover() {
  const [profiles, { mutate }] = createResource<ProfileCardData[]>(fetchRandomProfiles);
  const [currentIndex, setCurrentIndex] = createSignal(0);
  const [matchUser, setMatchUser] = createSignal<ProfileCardData | null>(null);

  // Track active photo index in carousel for current card
  const [photoIndex, setPhotoIndex] = createSignal(0);

  const currentProfile = () => {
    const list = profiles();
    if (!list) return null;
    const index = currentIndex();
    return index < list.length ? list[index] : null;
  };

  // Get all photos of the current profile (avatar + extra images)
  const allPhotos = () => {
    const profile = currentProfile();
    if (!profile) return [];
    const list = [profile.avatar];
    if (profile.images && profile.images.length > 0) {
      list.push(...profile.images);
    }
    return list.filter(Boolean);
  };

  const handleAction = async (type: 'like' | 'pass') => {
    const profile = currentProfile();
    if (!profile) return;

    // Trigger native haptic feedback through Telegram API
    haptic.impact(type === 'like' ? 'medium' : 'light');

    // Optimitistic progress to next profile
    setCurrentIndex(prev => prev + 1);
    setPhotoIndex(0); // Reset photo index for next card

    try {
      const endpoint = type === 'like' ? `/like/${profile.id}` : `/pass/${profile.id}`;
      const res = await api.post<{ is_match?: boolean }>(endpoint);

      if (type === 'like' && res.success && res.is_match) {
        haptic.notification('success');
        setMatchUser(profile);
      }
    } catch (e) {
      console.error(`Error sending ${type}:`, e);
    }
  };

  const handleReport = async (category: string) => {
    const profile = currentProfile();
    if (!profile) return;

    haptic.impact('heavy');
    try {
      const res = await api.post('/user/report', {
        target_id: profile.id,
        reason: 'Inappropriate content during discover swiping',
        category,
      });
      if (res.success) {
        alert('Thank you. Profile reported for moderation.');
        setCurrentIndex(prev => prev + 1);
        setPhotoIndex(0);
      }
    } catch (e) {
      console.error('Error reporting profile:', e);
    }
  };

  const nextPhoto = (e: Event) => {
    e.stopPropagation();
    haptic.selection();
    const photos = allPhotos();
    if (photoIndex() < photos.length - 1) {
      setPhotoIndex(prev => prev + 1);
    } else {
      setPhotoIndex(0); // Loop back
    }
  };

  const prevPhoto = (e: Event) => {
    e.stopPropagation();
    haptic.selection();
    const photos = allPhotos();
    if (photoIndex() > 0) {
      setPhotoIndex(prev => prev - 1);
    } else {
      setPhotoIndex(photos.length - 1); // Loop to last
    }
  };

  const openTelegramDirect = (user: ProfileCardData) => {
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
    <div class="h-full w-full relative flex flex-col p-4 bg-zinc-50 dark:bg-zinc-950 overflow-hidden">
      {/* Mutual Match Popup Overlay */}
      <Show when={matchUser()}>
        {match => (
          <div class="absolute inset-0 z-50 bg-black/85 backdrop-blur-md flex flex-col items-center justify-center p-6 text-white text-center">
            <div class="animate-bounce mb-3">
              <Sparkles class="w-16 h-16 text-amber-400 fill-current" />
            </div>
            <h2 class="text-3xl font-black bg-gradient-to-r from-amber-400 via-rose-400 to-brand-500 bg-clip-text text-transparent mb-1">
              It's a Match!
            </h2>
            <p class="text-sm text-zinc-300 max-w-xs mb-8">
              You and {match().name} liked each other. Open a native Telegram chat now!
            </p>

            <div class="flex items-center space-x-4 mb-8">
              <div class="w-24 h-24 rounded-full overflow-hidden border-4 border-brand-500 shadow-xl shadow-brand-500/30">
                <img src={match().avatar || '/placeholder-avatar.jpg'} class="w-full h-full object-cover" />
              </div>
            </div>

            <div class="flex flex-col space-y-3 w-full max-w-xs">
              <button
                onClick={() => openTelegramDirect(match())}
                class="bg-brand-500 hover:bg-brand-600 transition font-bold py-3.5 px-6 rounded-full text-white shadow-lg shadow-brand-500/20 active:scale-95 flex items-center justify-center gap-2"
              >
                <MessageCircle class="w-5 h-5 fill-current" />
                <span>Message on Telegram</span>
              </button>
              <button
                onClick={() => setMatchUser(null)}
                class="bg-white/10 hover:bg-white/20 transition font-bold py-3.5 px-6 rounded-full text-zinc-300 hover:text-white"
              >
                Keep Discovering
              </button>
            </div>
          </div>
        )}
      </Show>

      {/* Discovery main deck */}
      <div class="flex-1 flex items-center justify-center relative min-h-0">
        <Show
          when={profiles.loading}
          fallback={
            <Show
              when={currentProfile()}
              fallback={
                <div class="text-center p-6 flex flex-col items-center space-y-4 max-w-xs">
                  <div class="w-20 h-20 rounded-full bg-zinc-100 dark:bg-zinc-900 flex items-center justify-center text-zinc-400 shadow-inner">
                    <Sparkles class="w-10 h-10 text-brand-500" />
                  </div>
                  <h3 class="text-lg font-bold text-zinc-800 dark:text-zinc-200">No New Profiles</h3>
                  <p class="text-sm text-zinc-500 dark:text-zinc-400">
                    You've seen everyone nearby! Try expanding your distance filters in Settings.
                  </p>
                  <button
                    onClick={() => { haptic.impact('light'); mutate(undefined); setCurrentIndex(0); }}
                    class="bg-brand-500 text-white font-bold py-3 px-6 rounded-full text-sm active:scale-95 transition shadow-md shadow-brand-500/10"
                  >
                    Refresh Feed
                  </button>
                </div>
              }
            >
              {profile => (
                <div class="w-full h-full max-w-sm rounded-[32px] overflow-hidden shadow-xl dark:shadow-zinc-950/50 bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 flex flex-col relative select-none">
                  {/* Photo Carousel Area */}
                  <div class="flex-1 min-h-0 relative bg-zinc-100 dark:bg-zinc-800 group">
                    <img
                      src={allPhotos()[photoIndex()] || '/placeholder-avatar.jpg'}
                      class="w-full h-full object-cover pointer-events-none transition-all duration-300"
                    />

                    {/* Gradient overlay */}
                    <div class="absolute inset-0 bg-gradient-to-t from-black/85 via-black/10 to-transparent pointer-events-none" />

                    {/* Left/Right Tap Zones on Image for Carousel */}
                    <div class="absolute inset-y-0 left-0 w-1/2 cursor-pointer z-10" onClick={prevPhoto} />
                    <div class="absolute inset-y-0 right-0 w-1/2 cursor-pointer z-10" onClick={nextPhoto} />

                    {/* Photo Carousel Indicator Dots */}
                    <Show when={allPhotos().length > 1}>
                      <div class="absolute top-4 left-0 right-0 px-6 flex space-x-1.5 z-20">
                        <For each={allPhotos()}>
                          {(_, idx) => (
                            <div
                              class="h-1 flex-1 rounded-full transition-all"
                              classList={{
                                'bg-white': idx() === photoIndex(),
                                'bg-white/40': idx() !== photoIndex()
                              }}
                            />
                          )}
                        </For>
                      </div>
                    </Show>

                    {/* Profile Details (floating on photo) */}
                    <div class="absolute bottom-0 left-0 right-0 p-6 text-white flex flex-col z-20 pointer-events-none">
                      <div class="flex items-center space-x-2">
                        <h2 class="text-2xl font-black leading-tight truncate">
                          {profile().name}, {calculateAge(profile().birth_date)}
                        </h2>
                        <Show when={profile().isPremium}>
                          <CrownBadge />
                        </Show>
                      </div>

                      <div class="flex items-center space-x-1.5 text-zinc-300 text-xs font-semibold mt-1.5">
                        <MapPin class="w-3.5 h-3.5 text-brand-400 shrink-0" />
                        <span>
                          {profile().city}{profile().distance_km !== undefined ? ` • ${profile().distance_km} km away` : ''}
                        </span>
                      </div>

                      <Show when={profile().about}>
                        <p class="text-sm text-zinc-200 mt-3.5 line-clamp-3 leading-relaxed drop-shadow-sm font-medium">
                          {profile().about}
                        </p>
                      </Show>

                      {/* Interests/Tags */}
                      <Show when={profile().interests && profile().interests!.length > 0}>
                        <div class="flex flex-wrap gap-1.5 mt-4">
                          <For each={profile().interests!.slice(0, 3)}>
                            {interest => (
                              <span class="text-[9px] font-bold bg-white/20 backdrop-blur-md text-white px-2.5 py-1 rounded-full uppercase tracking-wider">
                                {interest}
                              </span>
                            )}
                          </For>
                        </div>
                      </Show>
                    </div>

                    {/* Report action (top right) */}
                    <div class="absolute top-4 right-4 z-20">
                      <button
                        onClick={(e) => {
                          e.stopPropagation();
                          const category = prompt("Report this profile? Enter category (harassment, spam, scam, fake, other):", "inappropriate");
                          if (category) handleReport(category);
                        }}
                        class="bg-black/35 backdrop-blur-md text-zinc-300 hover:text-white p-2.5 rounded-full transition active:scale-90"
                      >
                        <AlertTriangle class="w-4 h-4" />
                      </button>
                    </div>
                  </div>
                </div>
              )}
            </Show>
          }
        >
          {/* Skeleton Loader */}
          <div class="w-full h-full max-w-sm rounded-[32px] overflow-hidden bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 flex flex-col animate-pulse">
            <div class="flex-1 bg-zinc-200 dark:bg-zinc-800" />
            <div class="p-6 space-y-3">
              <div class="h-6 w-2/3 bg-zinc-200 dark:bg-zinc-800 rounded-lg" />
              <div class="h-4 w-1/2 bg-zinc-200 dark:bg-zinc-800 rounded-lg" />
              <div class="h-4 w-5/6 bg-zinc-200 dark:bg-zinc-800 rounded-lg" />
            </div>
          </div>
        </Show>
      </div>

      {/* Action Swiper Buttons */}
      <Show when={!profiles.loading && currentProfile()}>
        <div class="h-24 flex items-center justify-center space-x-6 shrink-0 mt-2">
          {/* Pass button */}
          <button
            onClick={() => handleAction('pass')}
            class="w-14 h-14 rounded-full bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 flex items-center justify-center text-zinc-400 hover:text-zinc-600 shadow-md hover:shadow-lg transition transform active:scale-90 duration-150"
          >
            <X class="w-6 h-6 stroke-[2.5px]" />
          </button>

          {/* Like button */}
          <button
            onClick={() => handleAction('like')}
            class="w-16 h-16 rounded-full bg-gradient-to-tr from-brand-500 to-rose-600 flex items-center justify-center text-white shadow-lg shadow-rose-500/30 hover:shadow-xl hover:scale-105 transition transform active:scale-90 duration-150"
          >
            <Heart class="w-8 h-8 fill-current stroke-none animate-pulse" />
          </button>
        </div>
      </Show>
    </div>
  );
}

function CrownBadge() {
  return (
    <span class="bg-amber-500 text-white rounded-full p-1 shadow-md shrink-0">
      <UserCheck class="w-3.5 h-3.5" />
    </span>
  );
}
