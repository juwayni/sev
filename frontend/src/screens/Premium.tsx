import { createSignal, Show } from 'solid-js';
import { api } from '../api/client';
import { currentUser, setCurrentUser } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { Crown, Sparkles, Check, Star } from 'lucide-solid';

export default function Premium() {
  const [selectedPlan, setSelectedPlan] = createSignal<'1m' | '3m' | '6m'>('1m');
  const [loading, setLoading] = createSignal(false);

  const getPlanPriceStars = () => {
    if (selectedPlan() === '1m') return 250;
    if (selectedPlan() === '3m') return 600;
    return 1000;
  };

  const handleUpgrade = async () => {
    const user = currentUser();
    if (!user) return;

    haptic.impact('medium');
    setLoading(true);

    try {
      // Create a Telegram Stars invoice
      const res = await api.post<{ invoice_link?: string; success: boolean }>('/payments/stars/invoice', {
        type: 'premium',
        plan: selectedPlan(),
        stars: getPlanPriceStars()
      });

      if (res.success && res.invoice_link) {
        haptic.notification('success');
        // Open the native Telegram invoice dialog inside the mini-app
        if (window.Telegram?.WebApp) {
          window.Telegram.WebApp.openInvoice(res.invoice_link, (status: string) => {
            if (status === 'paid') {
              haptic.notification('success');
              alert("Payment successful! You are now a Premium member.");
              // Optimistically set premium
              setCurrentUser({ ...user, isPremium: true });
            } else if (status === 'cancelled') {
              haptic.impact('light');
              console.log('Payment cancelled');
            } else {
              haptic.notification('error');
              alert('Payment failed');
            }
          });
        } else {
          // Fallback if not inside Telegram
          window.open(res.invoice_link, '_blank');
        }
      } else {
        haptic.notification('error');
        alert(res.message || "Failed to initiate payment invoice.");
      }
    } catch (e) {
      console.error(e);
    } finally {
      setLoading(false);
    }
  };

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col overflow-y-auto no-scrollbar p-6">
      {/* Hero Badge */}
      <div class="flex flex-col items-center text-center space-y-3 pt-6 shrink-0">
        <div class="w-16 h-16 rounded-3xl bg-gradient-to-tr from-amber-400 to-amber-600 flex items-center justify-center shadow-lg shadow-amber-500/20">
          <Crown class="w-8 h-8 text-white fill-current" />
        </div>
        <div>
          <h1 class="text-2xl font-black">Sevgilim Premium</h1>
          <p class="text-xs text-zinc-500 max-w-xs mx-auto mt-0.5">Unlock the ultimate dating experience and make matches 10x faster!</p>
        </div>
      </div>

      {/* Feature Checkmarks list */}
      <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 rounded-3xl p-5 mt-8 space-y-4 shadow-sm">
        <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-400">Premium Benefits</h4>

        <div class="space-y-3">
          <FeatureRow text="Unlimited profile swipes daily" />
          <FeatureRow text="See who visited your profile" />
          <FeatureRow text="Unlock direct likes list" />
          <FeatureRow text="Golden badge on your profile" />
          <FeatureRow text="100 free bonus credits instantly" />
        </div>
      </div>

      {/* Subscription Plans Choice */}
      <div class="mt-8 space-y-3">
        <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1 pl-1">Choose a Plan</h4>

        <div class="grid grid-cols-3 gap-3">
          <button
            onClick={() => { haptic.impact('light'); setSelectedPlan('1m'); }}
            class="p-4 rounded-2xl border text-center relative transition flex flex-col items-center justify-between h-28"
            classList={{
              'border-amber-500 bg-amber-500/5 text-amber-600': selectedPlan() === '1m',
              'border-zinc-100 dark:border-zinc-800 bg-white dark:bg-zinc-900 text-zinc-500': selectedPlan() !== '1m',
            }}
          >
            <span class="text-xs font-bold block">1 Month</span>
            <span class="text-lg font-black block mt-2 flex items-center gap-0.5">
              <Star class="w-4 h-4 text-amber-500 fill-current" /> 250
            </span>
            <span class="text-[9px] font-semibold text-zinc-400">Stars</span>
          </button>

          <button
            onClick={() => { haptic.impact('light'); setSelectedPlan('3m'); }}
            class="p-4 rounded-2xl border text-center relative transition flex flex-col items-center justify-between h-28"
            classList={{
              'border-amber-500 bg-amber-500/5 text-amber-600': selectedPlan() === '3m',
              'border-zinc-100 dark:border-zinc-800 bg-white dark:bg-zinc-900 text-zinc-500': selectedPlan() !== '3m',
            }}
          >
            <span class="absolute -top-2.5 bg-amber-500 text-white text-[9px] font-black px-2 py-0.5 rounded-full uppercase">Best Deal</span>
            <span class="text-xs font-bold block">3 Months</span>
            <span class="text-lg font-black block mt-2 flex items-center gap-0.5">
              <Star class="w-4 h-4 text-amber-500 fill-current" /> 600
            </span>
            <span class="text-[9px] font-semibold text-zinc-400">Stars</span>
          </button>

          <button
            onClick={() => { haptic.impact('light'); setSelectedPlan('6m'); }}
            class="p-4 rounded-2xl border text-center relative transition flex flex-col items-center justify-between h-28"
            classList={{
              'border-amber-500 bg-amber-500/5 text-amber-600': selectedPlan() === '6m',
              'border-zinc-100 dark:border-zinc-800 bg-white dark:bg-zinc-900 text-zinc-500': selectedPlan() !== '6m',
            }}
          >
            <span class="text-xs font-bold block">6 Months</span>
            <span class="text-lg font-black block mt-2 flex items-center gap-0.5">
              <Star class="w-4 h-4 text-amber-500 fill-current" /> 1000
            </span>
            <span class="text-[9px] font-semibold text-zinc-400">Stars</span>
          </button>
        </div>
      </div>

      <button
        onClick={handleUpgrade}
        disabled={loading() || currentUser()?.isPremium}
        class="w-full bg-gradient-to-tr from-amber-500 to-amber-600 text-white font-black py-4 px-6 rounded-full mt-10 shadow-lg shadow-amber-500/25 flex items-center justify-center gap-2 active:scale-95 transition"
      >
        <Sparkles class="w-5 h-5 fill-current" />
        <span>
          {currentUser()?.isPremium ? 'Premium Active' : loading() ? 'Initiating...' : 'Upgrade Now'}
        </span>
      </button>
    </div>
  );
}

function FeatureRow(props: { text: string }) {
  return (
    <div class="flex items-center space-x-3 text-sm">
      <div class="w-5 h-5 bg-amber-100 dark:bg-amber-950/40 text-amber-600 rounded-full flex items-center justify-center shrink-0">
        <Check class="w-3.5 h-3.5 stroke-[3px]" />
      </div>
      <span class="text-zinc-600 dark:text-zinc-300 font-medium">{props.text}</span>
    </div>
  );
}
