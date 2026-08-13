import { createSignal, Show, For } from 'solid-js';
import { appStore } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { Calendar, User, MapPin, Camera, Sparkles, Check } from 'lucide-solid';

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

  const handleNext = () => {
    haptic.impact('light');
    if (step() === 1) {
      if (!name().trim() || !birthDate()) {
        alert("Please complete your name and birth date.");
        return;
      }
      if (!ageConfirmed()) {
        alert("You must confirm that you are 18 years or older.");
        return;
      }
      setStep(2);
    } else if (step() === 2) {
      if (!avatar()) {
        alert("Please upload a profile photo.");
        return;
      }
      setStep(3);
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

    // Add selected interests as multiple form fields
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
      {/* Indicator steps */}
      <div class="flex items-center space-x-2 mb-8 shrink-0">
        <div class="h-1.5 flex-1 rounded-full transition-colors" classList={{ 'bg-brand-500': step() >= 1, 'bg-zinc-100 dark:bg-zinc-900': step() < 1 }} />
        <div class="h-1.5 flex-1 rounded-full transition-colors" classList={{ 'bg-brand-500': step() >= 2, 'bg-zinc-100 dark:bg-zinc-900': step() < 2 }} />
        <div class="h-1.5 flex-1 rounded-full transition-colors" classList={{ 'bg-brand-500': step() >= 3, 'bg-zinc-100 dark:bg-zinc-900': step() < 3 }} />
      </div>

      <Show when={step() === 1}>
        {/* Step 1: Basics */}
        <div class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-4">
            <h2 class="text-3xl font-black">Welcome to Sevgilim!</h2>
            <p class="text-sm text-zinc-500 dark:text-zinc-400">Let's start with your basics. What's your name and date of birth?</p>

            <div class="space-y-4 pt-4">
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Your Name</label>
                <div class="relative">
                  <User class="absolute left-4 top-3.5 w-4.5 h-4.5 text-zinc-400" />
                  <input
                    type="text"
                    placeholder="Enter your name"
                    value={name()}
                    onInput={e => setName(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 pl-12 pr-4 rounded-xl text-sm"
                    required
                  />
                </div>
              </div>

              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Birth Date</label>
                <div class="relative">
                  <Calendar class="absolute left-4 top-3.5 w-4.5 h-4.5 text-zinc-400" />
                  <input
                    type="date"
                    value={birthDate()}
                    onInput={e => setBirthDate(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 pl-12 pr-4 rounded-xl text-sm"
                    required
                  />
                </div>
              </div>

              {/* Age confirmation checkbox */}
              <div class="pt-4 flex items-start space-x-3">
                <input
                  type="checkbox"
                  id="age-confirm"
                  checked={ageConfirmed()}
                  onChange={e => setAgeConfirmed(e.currentTarget.checked)}
                  class="w-5 h-5 accent-brand-500 rounded border-zinc-300 shrink-0 mt-0.5"
                />
                <label for="age-confirm" class="text-xs text-zinc-500 dark:text-zinc-400 leading-normal font-medium">
                  I confirm that I am <b>18 years of age or older</b>. Underage users are strictly prohibited.
                </label>
              </div>
            </div>
          </div>

          <button
            onClick={handleNext}
            class="w-full bg-brand-500 hover:bg-brand-600 transition text-white font-bold py-3.5 px-6 rounded-full mt-12"
          >
            Continue
          </button>
        </div>
      </Show>

      <Show when={step() === 2}>
        {/* Step 2: Photo Upload */}
        <div class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-4">
            <h2 class="text-3xl font-black">Add Your Profile Picture</h2>
            <p class="text-sm text-zinc-500">Pick a clear, beautiful face photo so your matches can see who you are!</p>

            <div class="flex flex-col items-center justify-center pt-8">
              <label class="relative w-48 h-48 rounded-[36px] overflow-hidden border-4 border-zinc-100 dark:border-zinc-800 bg-zinc-50 dark:bg-zinc-900 hover:bg-zinc-100 dark:hover:bg-zinc-800 transition shadow-lg cursor-pointer flex items-center justify-center group">
                <Show
                  when={avatarPreview()}
                  fallback={
                    <div class="text-center p-4">
                      <Camera class="w-10 h-10 mx-auto text-zinc-400 mb-2 group-hover:scale-110 transition" />
                      <span class="text-xs font-semibold text-zinc-400">Select Photo</span>
                    </div>
                  }
                >
                  <img src={avatarPreview()} class="w-full h-full object-cover" />
                </Show>
                <input type="file" accept="image/*" class="hidden" onChange={handleFileChange} />
              </label>
            </div>
          </div>

          <div class="flex space-x-3 mt-12">
            <button
              onClick={handlePrev}
              class="flex-1 bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-900 dark:hover:bg-zinc-800 text-zinc-500 dark:text-zinc-400 font-bold py-3.5 px-6 rounded-full"
            >
              Back
            </button>
            <button
              onClick={handleNext}
              class="flex-1 bg-brand-500 hover:bg-brand-600 text-white font-bold py-3.5 px-6 rounded-full"
            >
              Continue
            </button>
          </div>
        </div>
      </Show>

      <Show when={step() === 3}>
        {/* Step 3: Bio, Location, Interests & Preferences */}
        <form onSubmit={handleSubmit} class="space-y-6 flex-1 flex flex-col justify-between">
          <div class="space-y-5">
            <h2 class="text-3xl font-black">Just a few more details...</h2>
            <p class="text-sm text-zinc-500">Tell us about your preferences and write a beautiful dating bio!</p>

            <div class="space-y-4 pt-2">
              <div class="grid grid-cols-2 gap-3">
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Your Gender</label>
                  <select
                    value={gender()}
                    onChange={e => setGender(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm font-semibold"
                  >
                    <option value="0">Male</option>
                    <option value="1">Female</option>
                  </select>
                </div>
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Interested In</label>
                  <select
                    value={likeGender()}
                    onChange={e => setLikeGender(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm font-semibold"
                  >
                    <option value="0">Men</option>
                    <option value="1">Women</option>
                    <option value="2">Both</option>
                  </select>
                </div>
              </div>

              <div class="grid grid-cols-2 gap-3">
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Your City</label>
                  <input
                    type="text"
                    placeholder="e.g. London"
                    value={city()}
                    onInput={e => setCity(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm"
                    required
                  />
                </div>
                <div>
                  <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Country</label>
                  <input
                    type="text"
                    placeholder="e.g. UK"
                    value={country()}
                    onInput={e => setCountry(e.currentTarget.value)}
                    class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3.5 px-4 rounded-xl text-sm"
                    required
                  />
                </div>
              </div>

              {/* Interests tag list choice */}
              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">Select Your Interests</label>
                <div class="flex flex-wrap gap-1.5 max-h-24 overflow-y-auto no-scrollbar p-1 border border-zinc-100 dark:border-zinc-800 rounded-xl bg-zinc-50 dark:bg-zinc-900">
                  <For each={AVAILABLE_INTERESTS}>
                    {interest => (
                      <button
                        type="button"
                        onClick={() => toggleInterest(interest)}
                        class="text-[10px] font-bold px-3 py-1.5 rounded-full transition duration-150 uppercase tracking-wider"
                        classList={{
                          'bg-brand-500 text-white shadow-sm': selectedInterests().includes(interest),
                          'bg-white dark:bg-zinc-800 text-zinc-500 hover:text-zinc-700': !selectedInterests().includes(interest)
                        }}
                      >
                        {interest}
                      </button>
                    )}
                  </For>
                </div>
              </div>

              <div>
                <label class="block text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1">Dating Bio / About Me</label>
                <textarea
                  placeholder="Share what makes you unique! Write a nice bio..."
                  value={about()}
                  onInput={e => setAbout(e.currentTarget.value)}
                  class="w-full bg-zinc-50 dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 py-3 px-4 rounded-xl text-sm h-20"
                />
              </div>
            </div>
          </div>

          <div class="flex space-x-3 mt-12">
            <button
              type="button"
              onClick={handlePrev}
              class="flex-1 bg-zinc-100 hover:bg-zinc-200 dark:bg-zinc-900 dark:hover:bg-zinc-800 text-zinc-500 dark:text-zinc-400 font-bold py-3.5 px-6 rounded-full"
              disabled={loading()}
            >
              Back
            </button>
            <button
              type="submit"
              class="flex-1 bg-gradient-to-tr from-brand-500 to-rose-600 text-white font-bold py-3.5 px-6 rounded-full flex items-center justify-center gap-1 shadow-lg shadow-rose-500/20"
              disabled={loading()}
            >
              <Show when={loading()} fallback={<><Sparkles class="w-4 h-4 fill-current" /> Complete</>}>
                Registering...
              </Show>
            </button>
          </div>
        </form>
      </Show>
    </div>
  );
}
