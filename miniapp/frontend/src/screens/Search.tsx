import { createSignal, createResource, Show, For } from 'solid-js';
import { api } from '../api/client';
import { filters, setFilters } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { calculateAge } from './Discover';
import { MapPin, Sliders, Search as SearchIcon, X, Eye, Heart } from 'lucide-solid';

interface SearchResultProfile {
  id: number;
  name: string;
  avatar: string;
  birth_date: string | null;
  city: string;
  country: string;
  about: string;
  gender: number;
  isPremium: boolean;
  is_online: boolean;
}

export default function Search() {
  const [showFilters, setShowFilters] = createSignal(false);
  const [selectedProfile, setSelectedProfile] = createSignal<SearchResultProfile | null>(null);

  // Local filter form state
  const [gender, setGender] = createSignal(filters.gender);
  const [city, setCity] = createSignal(filters.city);
  const [ageStart, setAgeStart] = createSignal(filters.age_start);
  const [ageEnd, setAgeEnd] = createSignal(filters.age_end);

  // Profile results resource
  const [results, { refetch }] = createResource(async () => {
    const q = new URLSearchParams({
      gender: filters.gender,
      city: filters.city,
      age_start: String(filters.age_start),
      age_end: String(filters.age_end),
      tab: 'recommended',
    });
    const res = await api.get<SearchResultProfile[]>(`/discover?${q.toString()}`);
    return res.success && res.results ? res.results : [];
  });

  const applyFilters = () => {
    haptic.impact('medium');
    setFilters({
      gender: gender(),
      city: city(),
      age_start: ageStart(),
      age_end: ageEnd(),
    });
    refetch();
    setShowFilters(false);
  };

  const handleLike = async (profile: SearchResultProfile) => {
    haptic.impact('medium');
    try {
      const res = await api.post<{ is_match?: boolean }>(`/like/${profile.id}`);
      if (res.success) {
        haptic.notification('success');
        if (res.is_match) {
          alert(`It's a Match with ${profile.name}!`);
        } else {
          alert(`You liked ${profile.name}!`);
        }
        refetch();
        setSelectedProfile(null);
      }
    } catch (e) {
      console.error(e);
    }
  };

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col p-4 relative overflow-hidden">
      {/* Search Header Options */}
      <div class="flex items-center justify-between mb-4 shrink-0">
        <h1 class="text-xl font-bold flex items-center gap-2">
          <SearchIcon class="w-5 h-5 text-brand-500" /> Search Profiles
        </h1>
        <button
          onClick={() => { haptic.impact('light'); setShowFilters(true); }}
          class="flex items-center space-x-1 bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 px-3 py-1.5 rounded-full text-xs font-semibold active:scale-95 transition"
        >
          <Sliders class="w-3.5 h-3.5 text-zinc-500" />
          <span>Filters</span>
        </button>
      </div>

      {/* Grid List of Results */}
      <div class="flex-1 overflow-y-auto no-scrollbar min-h-0">
        <Show
          when={results.loading}
          fallback={
            <Show
              when={results() && results()!.length > 0}
              fallback={
                <div class="h-full flex flex-col items-center justify-center p-6 text-center text-zinc-400">
                  <p class="text-sm">No profiles match your current search filters.</p>
                  <button
                    onClick={() => { haptic.impact('light'); setShowFilters(true); }}
                    class="text-brand-500 font-semibold text-xs mt-2 underline"
                  >
                    Adjust Filters
                  </button>
                </div>
              }
            >
              <div class="grid grid-cols-2 gap-3 pb-6">
                <For each={results()}>
                  {profile => (
                    <div
                      onClick={() => { haptic.impact('light'); setSelectedProfile(profile); }}
                      class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 rounded-2xl overflow-hidden shadow-sm active:scale-98 transition relative flex flex-col h-56 group cursor-pointer"
                    >
                      <img src={profile.avatar || '/placeholder-avatar.jpg'} class="w-full h-36 object-cover" />
                      <div class="p-3 flex flex-col justify-between flex-1">
                        <div>
                          <div class="flex items-center space-x-1">
                            <span class="font-bold text-sm truncate">{profile.name}</span>
                            <span class="text-xs text-zinc-400">{calculateAge(profile.birth_date)}</span>
                          </div>
                          <div class="text-[10px] text-zinc-400 flex items-center space-x-0.5 mt-0.5">
                            <MapPin class="w-3 h-3 text-zinc-400 inline shrink-0" />
                            <span class="truncate">{profile.city}</span>
                          </div>
                        </div>

                        {/* Online Indicator */}
                        <Show when={profile.is_online}>
                          <span class="absolute top-2 right-2 w-2.5 h-2.5 bg-emerald-500 border border-white rounded-full" />
                        </Show>
                      </div>
                    </div>
                  )}
                </For>
              </div>
            </Show>
          }
        >
          {/* Skeleton Loaders */}
          <div class="grid grid-cols-2 gap-3">
            <div class="h-56 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
            <div class="h-56 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
            <div class="h-56 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
            <div class="h-56 bg-zinc-200 dark:bg-zinc-800 rounded-2xl animate-pulse" />
          </div>
        </Show>
      </div>

      {/* Filter Bottom Sheet / Modal */}
      <Show when={showFilters()}>
        <div class="absolute inset-0 bg-black/55 backdrop-blur-sm z-40 flex flex-col justify-end">
          <div class="bg-white dark:bg-zinc-900 rounded-t-[32px] p-6 max-h-[85%] overflow-y-auto animate-slide-up flex flex-col">
            <div class="flex items-center justify-between mb-6 shrink-0">
              <h3 class="font-black text-lg">Filter Settings</h3>
              <button
                onClick={() => { haptic.impact('light'); setShowFilters(false); }}
                class="bg-zinc-100 dark:bg-zinc-800 p-1.5 rounded-full"
              >
                <X class="w-4 h-4 text-zinc-500" />
              </button>
            </div>

            {/* Filter Form */}
            <div class="space-y-4 flex-1">
              {/* Gender Choice */}
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">Interested In</label>
                <div class="grid grid-cols-3 gap-2">
                  <button
                    onClick={() => setGender('0')}
                    class="py-2.5 px-4 rounded-xl border text-sm font-semibold transition"
                    classList={{
                      'border-brand-500 bg-brand-50 text-brand-600': gender() === '0',
                      'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '0',
                    }}
                  >
                    Men
                  </button>
                  <button
                    onClick={() => setGender('1')}
                    class="py-2.5 px-4 rounded-xl border text-sm font-semibold transition"
                    classList={{
                      'border-brand-500 bg-brand-50 text-brand-600': gender() === '1',
                      'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '1',
                    }}
                  >
                    Women
                  </button>
                  <button
                    onClick={() => setGender('')}
                    class="py-2.5 px-4 rounded-xl border text-sm font-semibold transition"
                    classList={{
                      'border-brand-500 bg-brand-50 text-brand-600': gender() === '',
                      'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() === null || gender() === '',
                    }}
                  >
                    Both
                  </button>
                </div>
              </div>

              {/* City Filter */}
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">Location / City</label>
                <input
                  type="text"
                  placeholder="e.g. London, Istanbul, Paris"
                  value={city()}
                  onInput={e => setCity(e.currentTarget.value)}
                  class="w-full bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm"
                />
              </div>

              {/* Age Range Slider fields */}
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">Age Range</label>
                <div class="flex items-center space-x-4">
                  <input
                    type="number"
                    min="18"
                    max="100"
                    value={ageStart()}
                    onInput={e => setAgeStart(parseInt(e.currentTarget.value, 10) || 18)}
                    class="w-20 bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-2.5 px-3 rounded-xl text-sm text-center"
                  />
                  <span class="text-zinc-400 text-xs">to</span>
                  <input
                    type="number"
                    min="18"
                    max="100"
                    value={ageEnd()}
                    onInput={e => setAgeEnd(parseInt(e.currentTarget.value, 10) || 50)}
                    class="w-20 bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-2.5 px-3 rounded-xl text-sm text-center"
                  />
                </div>
              </div>
            </div>

            <button
              onClick={applyFilters}
              class="w-full bg-brand-500 text-white font-bold py-3 px-6 rounded-full mt-8 active:scale-95 transition"
            >
              Apply Filters
            </button>
          </div>
        </div>
      </Show>

      {/* Profile Detail Dialog */}
      <Show when={selectedProfile()}>
        {profile => (
          <div class="absolute inset-0 bg-black/60 backdrop-blur-sm z-50 flex flex-col justify-end">
            <div class="bg-white dark:bg-zinc-900 rounded-t-[32px] overflow-hidden flex flex-col h-[90%] max-h-[90%]">
              <div class="relative h-64 bg-zinc-200 shrink-0">
                <img src={profile().avatar || '/placeholder-avatar.jpg'} class="w-full h-full object-cover" />
                <button
                  onClick={() => setSelectedProfile(null)}
                  class="absolute top-4 right-4 bg-black/30 backdrop-blur-md p-2 rounded-full text-white"
                >
                  <X class="w-5 h-5" />
                </button>
              </div>

              <div class="p-6 flex-1 overflow-y-auto no-scrollbar flex flex-col justify-between">
                <div>
                  <div class="flex items-center justify-between">
                    <h2 class="text-2xl font-black">{profile().name}, {calculateAge(profile().birth_date)}</h2>
                    <Show when={profile().isPremium}>
                      <span class="bg-amber-100 text-amber-600 text-[10px] font-bold px-2 py-0.5 rounded-full uppercase tracking-wider">PREMIUM</span>
                    </Show>
                  </div>
                  <div class="flex items-center space-x-1.5 text-zinc-500 text-xs font-semibold mt-1.5">
                    <MapPin class="w-3.5 h-3.5 text-brand-500" />
                    <span>{profile().city}, {profile().country}</span>
                  </div>

                  <Show when={profile().about}>
                    <p class="text-zinc-500 text-sm mt-4 leading-relaxed whitespace-pre-line">{profile().about}</p>
                  </Show>
                </div>

                <div class="flex space-x-3 mt-8 shrink-0">
                  <button
                    onClick={() => setSelectedProfile(null)}
                    class="flex-1 border border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500 font-bold py-3 px-6 rounded-full transition active:scale-95"
                  >
                    Close
                  </button>
                  <button
                    onClick={() => handleLike(profile())}
                    class="flex-1 bg-gradient-to-tr from-brand-500 to-rose-600 text-white font-bold py-3 px-6 rounded-full flex items-center justify-center gap-1 shadow-md shadow-rose-500/10 transition active:scale-95"
                  >
                    <Heart class="w-4 h-4 fill-current" /> Like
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
