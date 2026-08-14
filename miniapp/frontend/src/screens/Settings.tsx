import { createSignal, Show, For, createResource } from 'solid-js';
import { filters, setFilters, currentUser, setCurrentUser, appStore } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { api } from '../api/client';
import {
  Settings as SettingsIcon,
  Save,
  Check,
  Shield,
  EyeOff,
  UserX,
  Trash2,
  Crown,
  Coins,
  ChevronRight,
  Info,
  Sliders,
  LogOut,
  Sparkles,
  X
} from 'lucide-solid';

interface BlockedUser {
  id: number;
  name: string;
  avatar: string;
}

export default function Settings() {
  const [gender, setGender] = createSignal(filters.gender);
  const [city, setCity] = createSignal(filters.city);
  const [ageStart, setAgeStart] = createSignal(filters.age_start);
  const [ageEnd, setAgeEnd] = createSignal(filters.age_end);

  const [saved, setSaved] = createSignal(false);
  const [hideProfile, setHideProfile] = createSignal(false);
  const [showBlocklistModal, setShowBlocklistModal] = createSignal(false);
  const [showDeleteConfirm, setShowDeleteConfirm] = createSignal(false);

  // Fetch blocklist
  const [blockedUsers, { refetch: refetchBlocklist }] = createResource<BlockedUser[]>(async () => {
    const res = await api.get<BlockedUser[]>('/user/blocks');
    return res.success && res.results ? res.results : [];
  });

  const handleSavePreferences = (e: Event) => {
    e.preventDefault();
    haptic.impact('medium');

    setFilters({
      gender: gender(),
      city: city(),
      age_start: ageStart(),
      age_end: ageEnd(),
    });

    setSaved(true);
    haptic.notification('success');
    setTimeout(() => setSaved(false), 2000);
  };

  const handleToggleHideProfile = async () => {
    haptic.impact('light');
    const newState = !hideProfile();
    setHideProfile(newState);

    try {
      const res = await api.post('/user/hide', { hide: newState });
      if (res.success) {
        haptic.notification('success');
      } else {
        setHideProfile(!newState); // revert on failure
      }
    } catch (err) {
      console.error(err);
      setHideProfile(!newState);
    }
  };

  const handleUnblock = async (targetId: number) => {
    haptic.impact('medium');
    try {
      const res = await api.post('/user/unblock', { target_id: targetId });
      if (res.success) {
        haptic.notification('success');
        refetchBlocklist();
      }
    } catch (err) {
      console.error(err);
    }
  };

  const handleDeleteAccount = async () => {
    haptic.impact('heavy');
    if (!confirm('Are you absolutely sure you want to delete your Sevgilim account permanently? This action is immutable and completely deletes your profile, matching history, photos, and stories.')) {
      return;
    }

    try {
      const res = await api.post('/user/delete');
      if (res.success) {
        haptic.notification('success');
        alert(res.message || 'Account successfully deleted.');
        appStore.logout();
      }
    } catch (err) {
      console.error(err);
    }
  };

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col p-6 overflow-y-auto no-scrollbar pb-12 relative">
      <div class="mb-6 shrink-0 flex items-center justify-between">
        <div>
          <h1 class="text-xl font-bold flex items-center gap-2">
            <SettingsIcon class="w-5 h-5 text-brand-500" /> Account Settings
          </h1>
          <p class="text-xs text-zinc-400">Manage preferences, privacy, and account settings</p>
        </div>
      </div>

      <div class="space-y-6 flex-1">
        {/* Account & Premium overview */}
        <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 p-5 rounded-3xl shadow-sm space-y-4">
          <div class="flex items-center justify-between">
            <div class="flex items-center space-x-3">
              <img
                src={currentUser()?.avatar || '/placeholder-avatar.jpg'}
                class="w-11 h-11 object-cover rounded-full border"
              />
              <div>
                <h3 class="font-bold text-sm">{currentUser()?.name}</h3>
                <span class="text-xs text-zinc-400">{currentUser()?.city}, {currentUser()?.country}</span>
              </div>
            </div>
            <Show when={currentUser()?.isPremium}>
              <span class="bg-amber-100 dark:bg-amber-950/40 text-amber-600 dark:text-amber-400 text-[10px] font-black px-2.5 py-0.5 rounded-full uppercase tracking-wider flex items-center gap-0.5">
                <Crown class="w-3 h-3 fill-current" /> Premium
              </span>
            </Show>
          </div>
        </div>

        {/* Discovery Preferences Form */}
        <form onSubmit={handleSavePreferences} class="space-y-4 bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 p-6 rounded-3xl shadow-sm">
          <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-400 flex items-center gap-1.5 mb-2">
            <Sliders class="w-4 h-4 text-brand-500" /> Discovery Preferences
          </h4>

          <div class="space-y-4">
            <div>
              <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">I Want to Meet</label>
              <div class="grid grid-cols-3 gap-2">
                <button
                  type="button"
                  onClick={() => { haptic.impact('light'); setGender('0'); }}
                  class="py-2.5 px-4 rounded-xl border text-xs font-semibold transition"
                  classList={{
                    'border-brand-500 bg-brand-50 text-brand-600 dark:bg-brand-950/20 dark:text-brand-400': gender() === '0',
                    'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '0',
                  }}
                >
                  Men
                </button>
                <button
                  type="button"
                  onClick={() => { haptic.impact('light'); setGender('1'); }}
                  class="py-2.5 px-4 rounded-xl border text-xs font-semibold transition"
                  classList={{
                    'border-brand-500 bg-brand-50 text-brand-600 dark:bg-brand-950/20 dark:text-brand-400': gender() === '1',
                    'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '1',
                  }}
                >
                  Women
                </button>
                <button
                  type="button"
                  onClick={() => { haptic.impact('light'); setGender(''); }}
                  class="py-2.5 px-4 rounded-xl border text-xs font-semibold transition"
                  classList={{
                    'border-brand-500 bg-brand-50 text-brand-600 dark:bg-brand-950/20 dark:text-brand-400': gender() === '',
                    'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '',
                  }}
                >
                  Everyone
                </button>
              </div>
            </div>

            <div class="grid grid-cols-2 gap-3">
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Min Age</label>
                <input
                  type="number"
                  min="18"
                  max="100"
                  value={ageStart()}
                  onInput={e => setAgeStart(parseInt(e.currentTarget.value, 10) || 18)}
                  class="w-full bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-xs font-bold text-center"
                />
              </div>
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Max Age</label>
                <input
                  type="number"
                  min="18"
                  max="100"
                  value={ageEnd()}
                  onInput={e => setAgeEnd(parseInt(e.currentTarget.value, 10) || 50)}
                  class="w-full bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-xs font-bold text-center"
                />
              </div>
            </div>

            <div>
              <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Target City Filter</label>
              <input
                type="text"
                value={city()}
                onInput={e => setCity(e.currentTarget.value)}
                class="w-full bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-xs"
                placeholder="Leave empty for all cities"
              />
            </div>

            <button
              type="submit"
              class="w-full py-3 px-6 rounded-full font-bold flex items-center justify-center gap-1.5 transition active:scale-95 duration-150 text-xs"
              classList={{
                'bg-emerald-500 text-white': saved(),
                'bg-brand-500 text-white shadow-md shadow-brand-500/10': !saved()
              }}
            >
              <Show when={saved()} fallback={<><Save class="w-4 h-4" /> Save Preferences</>}>
                <Check class="w-4 h-4" /> Saved!
              </Show>
            </button>
          </div>
        </form>

        {/* Privacy controls */}
        <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 rounded-3xl p-5 shadow-sm space-y-4">
          <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-400 flex items-center gap-1.5">
            <Shield class="w-4 h-4 text-brand-500" /> Privacy & Controls
          </h4>

          <div class="divide-y divide-zinc-100 dark:divide-zinc-800/50">
            {/* Toggle Hide Profile */}
            <div class="flex items-center justify-between py-3">
              <div class="flex items-center space-x-3">
                <EyeOff class="w-4.5 h-4.5 text-zinc-400" />
                <div>
                  <h5 class="text-xs font-bold">Hide Profile</h5>
                  <p class="text-[10px] text-zinc-400">Temporarily hide from discovery cards</p>
                </div>
              </div>
              <input
                type="checkbox"
                checked={hideProfile()}
                onChange={handleToggleHideProfile}
                class="w-5 h-5 accent-brand-500 cursor-pointer rounded"
              />
            </div>

            {/* Blocklist dialog button */}
            <button
              onClick={() => { haptic.impact('light'); setShowBlocklistModal(true); }}
              class="w-full flex items-center justify-between py-3.5 text-left"
            >
              <div class="flex items-center space-x-3">
                <UserX class="w-4.5 h-4.5 text-zinc-400" />
                <div>
                  <h5 class="text-xs font-bold">Blocked Users</h5>
                  <p class="text-[10px] text-zinc-400">Manage accounts you have blocked</p>
                </div>
              </div>
              <ChevronRight class="w-4 h-4 text-zinc-300" />
            </button>
          </div>
        </div>

        {/* Safety Disclaimer and help center */}
        <div class="bg-zinc-100 dark:bg-zinc-900/50 p-5 rounded-3xl space-y-3">
          <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-500 flex items-center gap-1">
            <Info class="w-3.5 h-3.5" /> Safety Guidelines
          </h4>
          <p class="text-xs text-zinc-400 leading-relaxed">
            Report scammers, abusers, or false representations immediately. Profiles with 3 validated safety flags are permanently banned. Keep our community warm, playful, and safe.
          </p>
        </div>

        {/* Account deletion row */}
        <div class="bg-rose-50/20 dark:bg-rose-950/5 border border-rose-100/50 dark:border-rose-900/20 p-5 rounded-3xl">
          <h4 class="text-xs font-bold uppercase tracking-wider text-rose-500 mb-2">Danger Zone</h4>
          <button
            onClick={handleDeleteAccount}
            class="w-full bg-rose-500/10 hover:bg-rose-500 text-rose-600 hover:text-white font-bold py-3.5 px-6 rounded-full text-xs flex items-center justify-center gap-1.5 transition active:scale-95 shadow-sm shadow-rose-500/5"
          >
            <Trash2 class="w-4 h-4" /> Delete Account Permanently
          </button>
        </div>
      </div>

      {/* Blocklist Modal */}
      <Show when={showBlocklistModal()}>
        <div class="absolute inset-0 bg-black/60 backdrop-blur-sm z-50 flex flex-col justify-end">
          <div class="bg-white dark:bg-zinc-900 rounded-t-[32px] p-6 h-[80%] max-h-[80%] flex flex-col justify-between">
            <div class="flex items-center justify-between mb-4 shrink-0">
              <h3 class="font-black text-lg flex items-center gap-1.5"><UserX class="w-5 h-5 text-brand-500" /> Blocked Users</h3>
              <button onClick={() => setShowBlocklistModal(false)} class="bg-zinc-100 dark:bg-zinc-800 p-1.5 rounded-full text-zinc-500">
                <X class="w-4 h-4" />
              </button>
            </div>

            <div class="flex-1 min-h-0 overflow-y-auto no-scrollbar py-2">
              <Show
                when={!blockedUsers.loading}
                fallback={<div class="h-20 bg-zinc-50 dark:bg-zinc-900 rounded-xl animate-pulse" />}
              >
                <Show
                  when={blockedUsers() && blockedUsers()!.length > 0}
                  fallback={
                    <div class="h-full flex flex-col items-center justify-center p-6 text-center text-zinc-400">
                      <p class="text-xs">No accounts blocked yet.</p>
                    </div>
                  }
                >
                  <div class="space-y-3">
                    <For each={blockedUsers()}>
                      {blocked => (
                        <div class="flex items-center justify-between bg-zinc-50 dark:bg-zinc-900/60 p-3 rounded-2xl border border-zinc-100 dark:border-zinc-800/40">
                          <div class="flex items-center space-x-3">
                            <img src={blocked.avatar || '/placeholder-avatar.jpg'} class="w-10 h-10 object-cover rounded-full" />
                            <span class="text-xs font-bold text-zinc-800 dark:text-zinc-200">{blocked.name}</span>
                          </div>
                          <button
                            onClick={() => handleUnblock(blocked.id)}
                            class="bg-white dark:bg-zinc-800 text-brand-500 dark:text-brand-400 border px-3 py-1.5 rounded-full text-[10px] font-bold uppercase tracking-wider active:scale-95 transition"
                          >
                            Unblock
                          </button>
                        </div>
                      )}
                    </For>
                  </div>
                </Show>
              </Show>
            </div>

            <button
              onClick={() => setShowBlocklistModal(false)}
              class="w-full bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-800 dark:text-zinc-300 font-bold py-3.5 px-6 rounded-full mt-4 text-xs"
            >
              Close Blocklist
            </button>
          </div>
        </div>
      </Show>
    </div>
  );
}
