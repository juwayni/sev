import { createSignal, Show, For } from 'solid-js';
import { appStore } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { Calendar, User, MapPin, Camera, Sparkles, Check, ChevronLeft, ChevronRight, Eye } from 'lucide-solid';

const AVAILABLE_INTERESTS = [
  'Music', 'Movies', 'Sports', 'Travel', 'Food',
  'Art', 'Books', 'Dance', 'Nature', 'Tech'
];

export default function Register() {
  const [step, setStep] = createSignal(1);
  const [loading, setLoading] = createSignal(false);

  // Form State
  const [name, setName] = createSignal('');
  const [birthDate, setBirthDate] = createSignal('');
  const [ageConfirmed, setAgeConfirmed] = createSignal(false);
  const [gender, setGender] = createSignal('0'); // 0=male, 1=female
  const [likeGender, setLikeGender] = createSignal('1'); // 0=male, 1=female, 2=both
  const [city, setCity] = createSignal('');
  const [country, setCountry] = createSignal('');
  const [about, setAbout] = createSignal('');
  const [avatar, setAvatar] = createSignal<File | null>(null);
  const [avatarPreview, setAvatarPreview] = createSignal('');
  const [selectedInterests, setSelectedInterests] = createSignal<string[]>([]);
  const [searchRadius, setSearchRadius] = createSignal(50); // Default 50km search radius

  const handleFileChange = (e: Event) => {
    const target = e.target as HTMLInputElement;
    if (target.files && target.files.length > 0) {
      const file = target.files[0];
      setAvatar(file);
      setAvatarPreview(URL.createObjectURL(file));
      haptic.impact('light');
    }
  };

  const toggleInterest = (interest: string) => {
    haptic.impact('light');
    if (selectedInterests().includes(interest)) {
      setSelectedInterests(prev => prev.filter(i => i !== interest));
    } else {
      setSelectedInterests(prev => [...prev, interest]);
    }
  };

  const totalSteps = 6;

  const handleNext = () => {
    haptic.impact('light');
    if (step() === 1) {
      if (!ageConfirmed()) {
        alert("You must be 18 years or older to use Sevgilim. Please confirm your age.");
        return;
      }
      setStep(2);
    } else if (step() === 2) {
      if (!name().trim() || !birthDate()) {
        alert("Please enter your name and select your birth date.");
        return;
      }
      setStep(3);
    } else if (step() === 3) {
      if (!city().trim() || !country().trim()) {
        alert("Please enter your city and country.");
        return;
      }
      setStep(4);
    } else if (step() === 4) {
      if (selectedInterests().length === 0) {
        alert("Please select at least one interest.");
        return;
      }
      setStep(5);
    } else if (step() === 5) {
      if (!avatar()) {
        alert("Please upload a profile photo.");
        return;
      }
      setStep(6);
    }
  };

  const handlePrev = () => {
    haptic.impact('light');
    setStep(prev => Math.max(1, prev - 1));
  };

  const handleSubmit = async (e: Event) => {
    e.preventDefault();
    setLoading(true);
    haptic.impact('medium');

    const formData = new FormData();
    formData.append('name', name());
    formData.append('birth_date', birthDate());
    formData.append('gender', gender());
    formData.append('like_gender', likeGender());
    formData.append('city', city());
    formData.append('country', country());
    formData.append('about', about());
    formData.append('search_radius', String(searchRadius()));

    selectedInterests().forEach(interest => {
      formData.append('interests[]', interest);
    });

    if (avatar()) {
      formData.append('avatar', avatar()!);
    }

    const success = await appStore.registerUser(formData);
    setLoading(false);
    if (!success) {
      haptic.notification('error');
    }
  };

  return (
    <div class="h-full w-full bg-white dark:bg-zinc-950 flex flex-col p-6 overflow-y-auto no-scrollbar pb-12">
      {/* Onboarding Header with Progress Indicator */}
      <div class="flex items-center justify-between mb-8 shrink-0">
        <Show when={step() > 1}>
          <button onClick={handlePrev} class="p-2 -ml-2 text-zinc-400 dark:text-zinc-600 hover:text-zinc-900 active:scale-90 transition">
            <ChevronLeft class="w-6 h-6" />
          </button>
        </Show>
        <div class="flex-1 px-4">
          <div class="h-1.5 w-full bg-zinc-100 dark:bg-zinc-900 rounded-full overflow-hidden">
            <div
              class="h-full bg-brand-500 rounded-full transition-all duration-300"
              style={{ width: `${(step() / totalSteps) * 100}%` }}
            />
          </div>
        </div>
        <span class="text-xs font-bold text-zinc-400">Step {step()} of {totalSteps}</span>
      </div>

      {/* Step 1: Welcome & Age Confirmation */}
      <Show when={step() === 1}>
        <div class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-4">
            <div class="w-14 h-14 bg-gradient-to-tr from-brand-500 to-rose-600 rounded-2xl flex items-center justify-center text-white shadow-md shadow-brand-500/20 mb-6">
              <Sparkles class="w-7 h-7" />
            </div>
            <h2 class="text-3xl font-black tracking-tight">Welcome to Sevgilim</h2>
            <p class="text-sm text-zinc-500 dark:text-zinc-400 leading-relaxed">
              Discover real, beautiful connections natively inside Telegram. Create your dating profile in seconds.
            </p>

            <div class="pt-8 bg-zinc-50 dark:bg-zinc-900/40 p-5 rounded-2xl border border-zinc-100 dark:border-zinc-900 flex items-start space-x-3">
              <input
                type="checkbox"
                id="age-confirm"
                checked={ageConfirmed()}
                onChange={e => setAgeConfirmed(e.currentTarget.checked)}
                class="w-5 h-5 accent-brand-500 rounded border-zinc-300 shrink-0 mt-0.5"
              />
              <label for="age-confirm" class="text-xs text-zinc-500 dark:text-zinc-400 leading-normal font-medium cursor-pointer">
                I confirm that I am <b>18 years of age or older</b>. Underage accounts are strictly prohibited and will be banned instantly.
              </label>
            </div>
          </div>

          <button
            onClick={handleNext}
            class="w-full bg-brand-500 hover:bg-brand-600 text-white font-bold py-3.5 px-6 rounded-full transition active:scale-95 duration-150 mt-12 shadow-lg shadow-brand-500/10 flex items-center justify-center gap-1"
          >
            <span>Start Onboarding</span>
            <ChevronRight class="w-4 h-4" />
          </button>
        </div>
      </Show>

      {/* Step 2: Name & Birthday */}
      <Show when={step() === 2}>
        <div class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-4">
            <h2 class="text-3xl font-black">Tell us about you</h2>
            <p class="text-sm text-zinc-500 dark:text-zinc-400">Let matches know your name and when to celebrate your birthday!</p>

            <div class="space-y-4 pt-6">
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Your Name</label>
                <div class="relative">
                  <User class="absolute left-4 top-3.5 w-4.5 h-4.5 text-zinc-400" />
                  <input
                    type="text"
                    placeholder="Enter your public display name"
                    value={name()}
                    onInput={e => setName(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 pl-12 pr-4 rounded-xl text-sm font-semibold"
                    required
                  />
                </div>
              </div>

              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Birth Date</label>
                <div class="relative">
                  <Calendar class="absolute left-4 top-3.5 w-4.5 h-4.5 text-zinc-400" />
                  <input
                    type="date"
                    value={birthDate()}
                    onInput={e => setBirthDate(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 pl-12 pr-4 rounded-xl text-sm font-semibold"
                    required
                  />
                </div>
              </div>
            </div>
          </div>

          <button
            onClick={handleNext}
            class="w-full bg-brand-500 hover:bg-brand-600 text-white font-bold py-3.5 px-6 rounded-full transition active:scale-95 duration-150 mt-12"
          >
            Continue
          </button>
        </div>
      </Show>

      {/* Step 3: Identity & Location */}
      <Show when={step() === 3}>
        <div class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-4">
            <h2 class="text-3xl font-black">Identity & Location</h2>
            <p class="text-sm text-zinc-500 dark:text-zinc-400">Configure your gender representation and location parameters.</p>

            <div class="space-y-4 pt-4">
              <div class="grid grid-cols-2 gap-3">
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">My Gender</label>
                  <select
                    value={gender()}
                    onChange={e => setGender(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm font-bold"
                  >
                    <option value="0">Male</option>
                    <option value="1">Female</option>
                  </select>
                </div>
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Looking For</label>
                  <select
                    value={likeGender()}
                    onChange={e => setLikeGender(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm font-bold"
                  >
                    <option value="0">Men</option>
                    <option value="1">Women</option>
                    <option value="2">Both</option>
                  </select>
                </div>
              </div>

              <div class="grid grid-cols-2 gap-3">
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">My City</label>
                  <input
                    type="text"
                    placeholder="e.g. New York"
                    value={city()}
                    onInput={e => setCity(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm font-semibold"
                    required
                  />
                </div>
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1.5">Country</label>
                  <input
                    type="text"
                    placeholder="e.g. US"
                    value={country()}
                    onInput={e => setCountry(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm font-semibold"
                    required
                  />
                </div>
              </div>
            </div>
          </div>

          <button
            onClick={handleNext}
            class="w-full bg-brand-500 hover:bg-brand-600 text-white font-bold py-3.5 px-6 rounded-full transition active:scale-95 duration-150 mt-12"
          >
            Continue
          </button>
        </div>
      </Show>

      {/* Step 4: Interests Selector */}
      <Show when={step() === 4}>
        <div class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-4">
            <h2 class="text-3xl font-black">Your Interests</h2>
            <p class="text-sm text-zinc-500 dark:text-zinc-400">Select what interests you. We will use this to suggest mutual matches!</p>

            <div class="flex flex-wrap gap-2.5 pt-6">
              <For each={AVAILABLE_INTERESTS}>
                {interest => (
                  <button
                    type="button"
                    onClick={() => toggleInterest(interest)}
                    class="text-xs font-bold px-4 py-2.5 rounded-full transition duration-150 uppercase tracking-wider border flex items-center gap-1.5"
                    classList={{
                      'bg-brand-500 text-white border-brand-500 shadow-md': selectedInterests().includes(interest),
                      'bg-white dark:bg-zinc-900 text-zinc-500 dark:text-zinc-400 border-zinc-100 dark:border-zinc-800': !selectedInterests().includes(interest)
                    }}
                  >
                    <Show when={selectedInterests().includes(interest)}>
                      <Check class="w-3.5 h-3.5" />
                    </Show>
                    <span>{interest}</span>
                  </button>
                )}
              </For>
            </div>
          </div>

          <button
            onClick={handleNext}
            class="w-full bg-brand-500 hover:bg-brand-600 text-white font-bold py-3.5 px-6 rounded-full transition active:scale-95 duration-150 mt-12"
          >
            Continue
          </button>
        </div>
      </Show>

      {/* Step 5: Profile Photo Upload */}
      <Show when={step() === 5}>
        <div class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-4">
            <h2 class="text-3xl font-black">Upload Profile Photo</h2>
            <p class="text-sm text-zinc-500 dark:text-zinc-400">Upload your main photo to introduce yourself beautifully to matches.</p>

            <div class="flex flex-col items-center justify-center pt-8">
              <label class="relative w-48 h-48 rounded-[36px] overflow-hidden border-4 border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 hover:bg-zinc-100 dark:hover:bg-zinc-800 transition shadow-lg cursor-pointer flex items-center justify-center group">
                <Show
                  when={avatarPreview()}
                  fallback={
                    <div class="text-center p-4">
                      <Camera class="w-10 h-10 mx-auto text-zinc-400 mb-2 group-hover:scale-110 transition" />
                      <span class="text-xs font-bold text-zinc-400">Select Main Photo</span>
                    </div>
                  }
                >
                  <img src={avatarPreview()} class="w-full h-full object-cover" />
                </Show>
                <input type="file" accept="image/*" class="hidden" onChange={handleFileChange} />
              </label>
            </div>
          </div>

          <button
            onClick={handleNext}
            class="w-full bg-brand-500 hover:bg-brand-600 text-white font-bold py-3.5 px-6 rounded-full transition active:scale-95 duration-150 mt-12"
          >
            Continue
          </button>
        </div>
      </Show>

      {/* Step 6: Preferences & Bio & Submit */}
      <Show when={step() === 6}>
        <form onSubmit={handleSubmit} class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-5">
            <h2 class="text-3xl font-black">Dating Bio & Preferences</h2>
            <p class="text-sm text-zinc-500 dark:text-zinc-400">Add a small personal bio and set your discovery distance radius!</p>

            <div class="space-y-4 pt-2">
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Dating Bio / About Me</label>
                <textarea
                  placeholder="Share a short, compelling bio! Let matches know what you are looking for..."
                  value={about()}
                  onInput={e => setAbout(e.currentTarget.value)}
                  class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm h-24 font-medium"
                />
              </div>

              <div>
                <div class="flex justify-between items-center mb-1">
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400">Discovery Radius</label>
                  <span class="text-xs font-bold text-brand-500">{searchRadius()} km</span>
                </div>
                <input
                  type="range"
                  min="5"
                  max="150"
                  value={searchRadius()}
                  onInput={e => setSearchRadius(parseInt(e.currentTarget.value, 10))}
                  class="w-full accent-brand-500 cursor-pointer"
                />
              </div>
            </div>
          </div>

          <button
            type="submit"
            class="w-full bg-gradient-to-tr from-brand-500 to-rose-600 text-white font-black py-4 px-6 rounded-full flex items-center justify-center gap-1.5 shadow-lg shadow-rose-500/20"
            disabled={loading()}
          >
            <Show when={loading()} fallback={<><Sparkles class="w-4 h-4 fill-current" /> Complete Profile</>}>
              Saving Profile...
            </Show>
          </button>
        </form>
      </Show>
    </div>
  );
}
