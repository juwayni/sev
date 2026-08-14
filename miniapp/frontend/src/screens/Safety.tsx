import { Shield, Lock, AlertCircle, Heart, Info } from 'lucide-solid';

export default function Safety() {
  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col p-6 overflow-y-auto no-scrollbar pb-12">
      <div class="mb-6 shrink-0">
        <h1 class="text-xl font-bold flex items-center gap-2">
          <Shield class="w-5 h-5 text-brand-500" /> Safety & Help Center
        </h1>
        <p class="text-xs text-zinc-400">Your safety is our absolute number one priority</p>
      </div>

      <div class="space-y-6">
        {/* Safety tips boxes */}
        <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 p-5 rounded-3xl shadow-sm space-y-4">
          <h3 class="font-bold text-sm text-zinc-800 dark:text-zinc-200 flex items-center gap-2">
            <Lock class="w-4 h-4 text-brand-500" /> 1. Protecting Your Information
          </h3>
          <p class="text-xs text-zinc-500 leading-relaxed">
            Never share highly personal information, such as your home address, work location, financial information, or banking details, with someone you just met online.
          </p>
        </div>

        <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 p-5 rounded-3xl shadow-sm space-y-4">
          <h3 class="font-bold text-sm text-zinc-800 dark:text-zinc-200 flex items-center gap-2">
            <Heart class="w-4 h-4 text-brand-500" /> 2. Meet in Public Spaces
          </h3>
          <p class="text-xs text-zinc-500 leading-relaxed">
            When meeting a match in person for the first time, always choose a well-lit public space (such as a busy cafe or restaurant). Inform a close friend or family member where you are going and who you are meeting.
          </p>
        </div>

        <div class="bg-white dark:bg-zinc-900 border border-zinc-100 dark:border-zinc-800 p-5 rounded-3xl shadow-sm space-y-4">
          <h3 class="font-bold text-sm text-zinc-800 dark:text-zinc-200 flex items-center gap-2">
            <AlertCircle class="w-4 h-4 text-brand-500" /> 3. Reporting Misbehavior
          </h3>
          <p class="text-xs text-zinc-500 leading-relaxed">
            If a user is being abusive, disrespectful, or sending spam, please click the "Report" button on their card or contact support immediately. We take all moderation claims extremely seriously.
          </p>
        </div>

        {/* Support contacts info */}
        <div class="bg-zinc-100 dark:bg-zinc-900/50 p-5 rounded-3xl space-y-3">
          <h4 class="text-xs font-bold uppercase tracking-wider text-zinc-500 flex items-center gap-1">
            <Info class="w-3.5 h-3.5" /> Need Support?
          </h4>
          <p class="text-xs text-zinc-400 leading-relaxed">
            If you have any questions or are experiencing issues with payments, credits, or profile suspension, feel free to reach out to our team at <span class="font-semibold text-brand-500">support@sevgilim.app</span>.
          </p>
        </div>
      </div>
    </div>
  );
}
