import { createSignal, Show } from 'solid-js';
import { filters, setFilters } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { Settings as SettingsIcon, Sliders, Save, Check } from 'lucide-solid';

export default function Settings() {
  const [gender, setGender] = createSignal(filters.gender);
  const [city, setCity] = createSignal(filters.city);
  const [ageStart, setAgeStart] = createSignal(filters.age_start);
  const [ageEnd, setAgeEnd] = createSignal(filters.age_end);

  const [saved, setSaved] = createSignal(false);

  const handleSave = (e: Event) => {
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
    setTimeout(() => setSaved(false), 3000);
  };

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col p-6 overflow-y-auto no-scrollbar">
      <div class="mb-6 shrink-0">
        <h1 class="text-xl font-bold flex items-center gap-2">
          <SettingsIcon class="w-5 h-5 text-brand-500" /> Dating Preferences
        </h1>
        <p class="text-xs text-zinc-400">Manage who you discover on Sevgilim</p>
      </div>

      <form onSubmit={handleSave} class="space-y-6 flex-1 flex flex-col justify-between">
        <div class="space-y-6 bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 p-6 rounded-3xl shadow-sm">
          {/* Gender Filter Preference */}
          <div>
            <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">I Want to Meet</label>
            <div class="grid grid-cols-3 gap-2">
              <button
                type="button"
                onClick={() => { haptic.impact('light'); setGender('0'); }}
                class="py-2.5 px-4 rounded-xl border text-sm font-semibold transition"
                classList={{
                  'border-brand-500 bg-brand-50 text-brand-600': gender() === '0',
                  'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '0',
                }}
              >
                Men
              </button>
              <button
                type="button"
                onClick={() => { haptic.impact('light'); setGender('1'); }}
                class="py-2.5 px-4 rounded-xl border text-sm font-semibold transition"
                classList={{
                  'border-brand-500 bg-brand-50 text-brand-600': gender() === '1',
                  'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '1',
                }}
              >
                Women
              </button>
              <button
                type="button"
                onClick={() => { haptic.impact('light'); setGender(''); }}
                class="py-2.5 px-4 rounded-xl border text-sm font-semibold transition"
                classList={{
                  'border-brand-500 bg-brand-50 text-brand-600': gender() === '',
                  'border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 text-zinc-500': gender() !== '',
                }}
              >
                Everyone
              </button>
            </div>
          </div>

          {/* Age range fields */}
          <div>
            <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">Age Range Interest</label>
            <div class="flex items-center space-x-3">
              <input
                type="number"
                min="18"
                max="100"
                value={ageStart()}
                onInput={e => setAgeStart(parseInt(e.currentTarget.value, 10) || 18)}
                class="w-20 bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-2 px-3 rounded-xl text-sm text-center font-bold"
              />
              <span class="text-zinc-400 text-xs">to</span>
              <input
                type="number"
                min="18"
                max="100"
                value={ageEnd()}
                onInput={e => setAgeEnd(parseInt(e.currentTarget.value, 10) || 50)}
                class="w-20 bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-2 px-3 rounded-xl text-sm text-center font-bold"
              />
            </div>
          </div>

          {/* Location Interest */}
          <div>
            <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Target Location / City</label>
            <input
              type="text"
              value={city()}
              onInput={e => setCity(e.currentTarget.value)}
              class="w-full bg-zinc-50 dark:bg-zinc-800 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm"
              placeholder="All Cities / Leave Empty"
            />
          </div>
        </div>

        <button
          type="submit"
          class="w-full py-4 px-6 rounded-full font-bold flex items-center justify-center gap-2 transition active:scale-95 duration-150 mt-12"
          classList={{
            'bg-emerald-500 text-white': saved(),
            'bg-brand-500 hover:bg-brand-600 text-white shadow-lg shadow-brand-500/15': !saved()
          }}
        >
          <Show when={saved()} fallback={<><Save class="w-4 h-4" /> Save Preferences</>}>
            <Check class="w-4 h-4" /> Preferences Saved!
          </Show>
        </button>
      </form>
    </div>
  );
}
