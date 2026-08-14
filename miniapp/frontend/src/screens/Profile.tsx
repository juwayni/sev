import { Show, createSignal } from 'solid-js';
import { currentUser, appStore } from '../stores/appStore';
import { useNavigate } from '@solidjs/router';
import { haptic } from '../telegram/sdk';
import { calculateAge } from './Discover';
import { api } from '../api/client';
import {
  User,
  Crown,
  Coins,
  Settings,
  Shield,
  LogOut,
  Sparkles,
  MapPin,
  Edit2
} from 'lucide-solid';

export default function Profile() {
  const navigate = useNavigate();
  const [editing, setEditing] = createSignal(false);
  const [uploading, setUploading] = createSignal(false);

  // Profile form state for quick editing
  const [name, setName] = createSignal(currentUser()?.name || '');
  const [about, setAbout] = createSignal(currentUser()?.about || '');
  const [city, setCity] = createSignal(currentUser()?.city || '');
  const [telephone, setTelephone] = createSignal(currentUser()?.telephone || '');
  const [instagram, setInstagram] = createSignal(currentUser()?.instagram || '');

  const handleUpdateProfile = async (e: Event) => {
    e.preventDefault();
    haptic.impact('medium');

    const body = {
      name: name(),
      about: about(),
      city: city(),
      telephone: telephone(),
      instagram: instagram(),
    };

    try {
      const res = await api.post('/user/update', body);
      if (res.success && res.name) {
        haptic.notification('success');
        alert("Profile updated successfully!");
        setEditing(false);
        // Refresh local store profile
        appStore.initApp();
      } else {
        haptic.notification('error');
        alert(res.message || "Failed to update profile.");
      }
    } catch (err) {
      console.error(err);
    }
  };

  const handleAvatarUpload = async (e: Event) => {
    const target = e.target as HTMLInputElement;
    if (!target.files || target.files.length === 0) return;

    setUploading(true);
    haptic.impact('medium');

    const file = target.files[0];
    const formData = new FormData();
    formData.append('avatar', file);

    try {
      const res = await api.post('/user/update', formData);
      if (res.success) {
        haptic.notification('success');
        alert("Profile picture updated!");
        appStore.initApp();
      } else {
        haptic.notification('error');
        alert(res.message || "Failed to update photo.");
      }
    } catch (err) {
      console.error(err);
    } finally {
      setUploading(false);
    }
  };

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col overflow-y-auto no-scrollbar p-4 pb-12">
      <Show when={currentUser()}>
        {user => (
          <Show
            when={editing()}
            fallback={
              /* Non-editing, Profile Info View */
              <div class="space-y-6">
                {/* Header Profile Photo */}
                <div class="flex flex-col items-center space-y-3 pt-4">
                  <div class="relative w-28 h-28">
                    <img
                      src={user().avatar || '/placeholder-avatar.jpg'}
                      class="w-full h-full object-cover rounded-full border-4 border-white dark:border-zinc-900 shadow-lg"
                    />
                    <label class="absolute bottom-0 right-0 bg-brand-500 hover:bg-brand-600 cursor-pointer text-white p-2 rounded-full shadow-md active:scale-95 transition">
                      <Edit2 class="w-3.5 h-3.5" />
                      <input type="file" accept="image/*" class="hidden" onChange={handleAvatarUpload} disabled={uploading()} />
                    </label>
                  </div>

                  <div class="text-center">
                    <h2 class="text-2xl font-black flex items-center justify-center gap-1.5">
                      {user().name}, {calculateAge(user().birth_date)}
                    </h2>
                    <div class="text-zinc-400 text-xs font-semibold flex items-center justify-center gap-1 mt-0.5">
                      <MapPin class="w-3.5 h-3.5 text-brand-500 shrink-0" />
                      <span>{user().city || 'Set Location'}, {user().country || 'Set Country'}</span>
                    </div>
                  </div>
                </div>

                {/* Dashboard Stats */}
                <div class="grid grid-cols-2 gap-3 bg-white dark:bg-zinc-900 p-4 rounded-2xl border border-zinc-100 dark:border-zinc-800 shadow-sm">
                  <button
                    onClick={() => { haptic.impact('light'); navigate('/credits'); }}
                    class="flex flex-col items-center justify-center p-3 hover:bg-zinc-50 dark:hover:bg-zinc-800 rounded-xl transition text-center"
                  >
                    <Coins class="w-6 h-6 text-amber-500 mb-1" />
                    <span class="text-xs text-zinc-400 font-semibold uppercase tracking-wider">Credits</span>
                    <span class="text-lg font-black mt-0.5">{user().credit}</span>
                  </button>

                  <button
                    onClick={() => { haptic.impact('light'); navigate('/premium'); }}
                    class="flex flex-col items-center justify-center p-3 hover:bg-zinc-50 dark:hover:bg-zinc-800 rounded-xl transition text-center"
                  >
                    <Crown class="w-6 h-6 text-brand-500 mb-1" />
                    <span class="text-xs text-zinc-400 font-semibold uppercase tracking-wider">Premium</span>
                    <span class="text-sm font-bold mt-1 text-brand-500">
                      {user().isPremium ? 'Active' : 'Upgrade'}
                    </span>
                  </button>
                </div>

                {/* Profile Links List */}
                <div class="bg-white dark:bg-zinc-900 rounded-2xl border border-zinc-100 dark:border-zinc-800 shadow-sm overflow-hidden divide-y divide-zinc-100 dark:divide-zinc-800">
                  <button
                    onClick={() => { haptic.impact('light'); setEditing(true); }}
                    class="w-full flex items-center justify-between px-5 py-4 hover:bg-zinc-50 dark:hover:bg-zinc-800 transition text-left"
                  >
                    <div class="flex items-center space-x-3">
                      <User class="w-5 h-5 text-zinc-400" />
                      <span class="text-sm font-semibold">Edit Dating Profile</span>
                    </div>
                    <span class="text-zinc-300 dark:text-zinc-600">→</span>
                  </button>

                  <button
                    onClick={() => { haptic.impact('light'); navigate('/settings'); }}
                    class="w-full flex items-center justify-between px-5 py-4 hover:bg-zinc-50 dark:hover:bg-zinc-800 transition text-left"
                  >
                    <div class="flex items-center space-x-3">
                      <Settings class="w-5 h-5 text-zinc-400" />
                      <span class="text-sm font-semibold">Dating Preferences</span>
                    </div>
                    <span class="text-zinc-300 dark:text-zinc-600">→</span>
                  </button>

                  <button
                    onClick={() => { haptic.impact('light'); navigate('/safety'); }}
                    class="w-full flex items-center justify-between px-5 py-4 hover:bg-zinc-50 dark:hover:bg-zinc-800 transition text-left"
                  >
                    <div class="flex items-center space-x-3">
                      <Shield class="w-5 h-5 text-zinc-400" />
                      <span class="text-sm font-semibold">Safety & Help Center</span>
                    </div>
                    <span class="text-zinc-300 dark:text-zinc-600">→</span>
                  </button>
                </div>

                {/* Log Out Button */}
                <button
                  type="button"
                  onClick={() => { haptic.impact('heavy'); appStore.logout(); }}
                  class="w-full bg-zinc-100 hover:bg-rose-50 hover:text-rose-600 dark:bg-zinc-900 dark:hover:bg-rose-950/20 px-5 py-4 rounded-2xl text-zinc-500 font-bold text-sm flex items-center justify-center gap-2 active:scale-98 transition duration-150"
                >
                  <LogOut class="w-4 h-4" />
                  <span>Log Out of Account</span>
                </button>
              </div>
            }
          >
            {/* Editing Profile Form View */}
            <form onSubmit={handleUpdateProfile} class="space-y-6">
                <div class="flex items-center justify-between">
                  <h3 class="text-xl font-bold">Edit Profile</h3>
                  <button
                    type="button"
                    onClick={() => setEditing(false)}
                    class="text-zinc-400 text-sm font-semibold"
                  >
                    Cancel
                  </button>
                </div>

                <div class="space-y-4">
                  <div>
                    <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Display Name</label>
                    <input
                      type="text"
                      value={name()}
                      onInput={e => setName(e.currentTarget.value)}
                      class="w-full bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm"
                      required
                    />
                  </div>

                  <div>
                    <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Location / City</label>
                    <input
                      type="text"
                      value={city()}
                      onInput={e => setCity(e.currentTarget.value)}
                      class="w-full bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm"
                    />
                  </div>

                  <div>
                    <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Dating Bio / About</label>
                    <textarea
                      value={about()}
                      onInput={e => setAbout(e.currentTarget.value)}
                      class="w-full bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm h-24"
                      placeholder="Write a little about yourself..."
                    />
                  </div>

                  <div>
                    <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Instagram username</label>
                    <input
                      type="text"
                      value={instagram()}
                      onInput={e => setInstagram(e.currentTarget.value)}
                      class="w-full bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm"
                      placeholder="e.g. your_instagram"
                    />
                  </div>

                  <div>
                    <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Phone Number</label>
                    <input
                      type="tel"
                      value={telephone()}
                      onInput={e => setTelephone(e.currentTarget.value)}
                      class="w-full bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm"
                    />
                  </div>
                </div>

                <button
                  type="submit"
                  class="w-full bg-brand-500 text-white font-bold py-3.5 px-6 rounded-full shadow-lg shadow-brand-500/10 active:scale-95 transition"
                >
                  Save Profile Changes
                </button>
              </form>
            </Show>
          )
        }
      </Show>
    </div>
  );
}
