import { createSignal, createResource, For, Show } from 'solid-js';
import { api } from '../api/client';
import { currentUser, setCurrentUser } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { Coins, Check, Star, Sparkles } from 'lucide-solid';

interface CreditProduct {
  pack: string;
  stars: number;
  label: string;
}

export default function Credits() {
  const [selectedPack, setSelectedPack] = createSignal<string>('100');
  const [loading, setLoading] = createSignal(false);

  // Fetch real backend products
  const [products] = createResource<{ credits: CreditProduct[] }>(async () => {
    const res = await api.get<{ credits: CreditProduct[] }>('/payments/products');
    return res.success && res.results ? res.results : { credits: [] };
  });

  const getPackStars = () => {
    const list = products()?.credits || [];
    const prod = list.find(p => p.pack === selectedPack());
    return prod ? prod.stars : 50;
  };

  const handleBuyCredits = async () => {
    const user = currentUser();
    if (!user) return;

    haptic.impact('medium');
    setLoading(true);

    try {
      const res = await api.post<{ invoice_link?: string; success: boolean }>('/payments/stars/invoice', {
        type: 'credits',
        pack: selectedPack(),
      });

      if (res.success && res.invoice_link) {
        haptic.notification('success');
        if (window.Telegram?.WebApp) {
          window.Telegram.WebApp.openInvoice(res.invoice_link, (status: string) => {
            if (status === 'paid') {
              haptic.notification('success');
              const addedCredits = parseInt(selectedPack(), 10);
              alert(`Payment successful! ${addedCredits} credits have been added to your account.`);
              setCurrentUser({ ...user, credit: user.credit + addedCredits });
            } else {
              haptic.notification('error');
              alert('Payment failed or cancelled.');
            }
          });
        } else {
          window.open(res.invoice_link, '_blank');
        }
      } else {
        haptic.notification('error');
        alert(res.message || "Failed to create invoice.");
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
        <div class="w-16 h-16 rounded-3xl bg-gradient-to-tr from-amber-500 to-amber-600 flex items-center justify-center shadow-lg shadow-amber-500/20">
          <Coins class="w-8 h-8 text-white" />
        </div>
        <div>
          <h1 class="text-2xl font-black">Buy Credits</h1>
          <p class="text-xs text-zinc-500 max-w-xs mx-auto mt-0.5">Use credits for sending gifts, uploading stories, and triggering profile highlights.</p>
        </div>
      </div>

      {/* Credit Catalog Choice */}
      <div class="mt-10 space-y-3">
        <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-400 mb-1 pl-1">Select Package</h4>

        <Show
          when={!products.loading}
          fallback={
            <div class="grid grid-cols-3 gap-3">
              <div class="h-28 bg-white dark:bg-zinc-900 rounded-2xl animate-pulse" />
              <div class="h-28 bg-white dark:bg-zinc-900 rounded-2xl animate-pulse" />
              <div class="h-28 bg-white dark:bg-zinc-900 rounded-2xl animate-pulse" />
            </div>
          }
        >
          <div class="grid grid-cols-2 gap-3">
            <For each={products()?.credits || []}>
              {prod => (
                <button
                  onClick={() => { haptic.impact('light'); setSelectedPack(prod.pack); }}
                  class="p-4 rounded-2xl border text-center relative transition flex flex-col items-center justify-between h-28"
                  classList={{
                    'border-amber-500 bg-amber-500/5 text-amber-600 dark:text-amber-400': selectedPack() === prod.pack,
                    'border-zinc-100 dark:border-zinc-800 bg-white dark:bg-zinc-900 text-zinc-500': selectedPack() !== prod.pack,
                  }}
                >
                  <span class="text-xs font-bold block">{prod.label}</span>
                  <span class="text-lg font-black block mt-2 flex items-center gap-0.5">
                    <Star class="w-4 h-4 text-amber-500 fill-current" /> {prod.stars}
                  </span>
                  <span class="text-[9px] font-semibold text-zinc-400">Stars</span>
                </button>
              )}
            </For>
          </div>
        </Show>
      </div>

      {/* Credit usage prices list */}
      <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 rounded-3xl p-5 mt-10 space-y-3 shadow-sm">
        <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-400 mb-2">Credit Costs Quick Reference</h4>
        <div class="flex items-center justify-between text-xs font-semibold text-zinc-500 border-b border-zinc-100 dark:border-zinc-800 pb-2">
          <span>Action</span>
          <span>Credits Cost</span>
        </div>
        <div class="flex items-center justify-between text-sm py-1">
          <span class="text-zinc-600 dark:text-zinc-300">Publish a story (24h)</span>
          <span class="font-bold">20 credits</span>
        </div>
        <div class="flex items-center justify-between text-sm py-1">
          <span class="text-zinc-600 dark:text-zinc-300">Profile visit highlight</span>
          <span class="font-bold">25 credits</span>
        </div>
      </div>

      <button
        onClick={handleBuyCredits}
        disabled={loading() || products.loading}
        class="w-full bg-gradient-to-tr from-amber-500 to-amber-600 text-white font-black py-4 px-6 rounded-full mt-12 shadow-lg shadow-amber-500/25 flex items-center justify-center gap-2 active:scale-95 transition"
      >
        <Sparkles class="w-5 h-5 fill-current" />
        <span>{loading() ? 'Processing Invoice...' : 'Purchase Now'}</span>
      </button>
    </div>
  );
}
