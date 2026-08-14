import { createSignal, createResource, Show, For, onCleanup, createEffect } from 'solid-js';
import { api } from '../api/client';
import { currentUser, setCurrentUser } from '../stores/appStore';
import { haptic } from '../telegram/sdk';
import { Plus, Camera, X, Play, Clock, ChevronLeft, ChevronRight } from 'lucide-solid';

interface Story {
  id: number;
  media: string;
  ctype: 'image' | 'video';
  created_at: string;
}

interface UserStoryGroup {
  user: {
    id: number;
    name: string;
    avatar: string;
  };
  stories: Story[];
}

export default function Stories() {
  const [activeStoryGroup, setActiveStoryGroup] = createSignal<UserStoryGroup | null>(null);
  const [activeStoryIndex, setActiveStoryIndex] = createSignal(0);
  const [uploadLoading, setUploadLoading] = createSignal(false);

  const [storyLists, { refetch }] = createResource<UserStoryGroup[]>(async () => {
    const res = await api.get<UserStoryGroup[]>('/storylists');
    return res.success && res.results ? res.results : [];
  });

  // Story playback timer
  let storyTimer: any = null;
  const startStoryTimer = () => {
    if (storyTimer) clearInterval(storyTimer);
    storyTimer = setInterval(() => {
      handleStoryNext();
    }, 5000); // 5 seconds per story
  };

  const stopStoryTimer = () => {
    if (storyTimer) {
      clearInterval(storyTimer);
      storyTimer = null;
    }
  };

  // Keep track of viewed state
  createEffect(() => {
    const group = activeStoryGroup();
    if (group) {
      const story = group.stories[activeStoryIndex()];
      if (story) {
        // Record watch event on backend
        api.post(`/story/watch/${story.id}`).catch(err => console.error(err));
      }
    }
  });

  const handleStoryGroupClick = (group: UserStoryGroup) => {
    haptic.impact('light');
    setActiveStoryGroup(group);
    setActiveStoryIndex(0);
    startStoryTimer();
  };

  const handleStoryClose = () => {
    stopStoryTimer();
    setActiveStoryGroup(null);
  };

  const handleStoryNext = () => {
    const group = activeStoryGroup();
    if (!group) return;

    const nextIndex = activeStoryIndex() + 1;
    if (nextIndex < group.stories.length) {
      haptic.impact('light');
      setActiveStoryIndex(nextIndex);
      startStoryTimer(); // Reset timer
    } else {
      // Find next story group if any
      const list = storyLists() || [];
      const currentGroupIndex = list.findIndex(g => g.user.id === group.user.id);
      if (currentGroupIndex !== -1 && currentGroupIndex + 1 < list.length) {
        haptic.impact('medium');
        setActiveStoryGroup(list[currentGroupIndex + 1]);
        setActiveStoryIndex(0);
        startStoryTimer();
      } else {
        handleStoryClose();
      }
    }
  };

  const handleStoryPrev = () => {
    const group = activeStoryGroup();
    if (!group) return;

    const prevIndex = activeStoryIndex() - 1;
    if (prevIndex >= 0) {
      haptic.impact('light');
      setActiveStoryIndex(prevIndex);
      startStoryTimer();
    } else {
      // Find previous story group if any
      const list = storyLists() || [];
      const currentGroupIndex = list.findIndex(g => g.user.id === group.user.id);
      if (currentGroupIndex !== -1 && currentGroupIndex - 1 >= 0) {
        haptic.impact('medium');
        const prevGroup = list[currentGroupIndex - 1];
        setActiveStoryGroup(prevGroup);
        setActiveStoryIndex(prevGroup.stories.length - 1);
        startStoryTimer();
      } else {
        handleStoryClose();
      }
    }
  };

  const handleUpload = async (e: Event) => {
    const target = e.target as HTMLInputElement;
    if (!target.files || target.files.length === 0) return;

    const file = target.files[0];
    const user = currentUser();
    if (!user) return;

    // Check credits
    if (user.credit < 20) {
      haptic.notification('warning');
      alert("You need at least 20 credits to share a story.");
      return;
    }

    if (!confirm("Sharing a story costs 20 credits. Proceed?")) return;

    setUploadLoading(true);
    haptic.impact('medium');

    const formData = new FormData();
    formData.append('media', file);

    try {
      const res = await api.post('/story', formData);
      if (res.success) {
        haptic.notification('success');
        alert("Story uploaded successfully!");
        // Deduct credits locally
        setCurrentUser({ ...user, credit: user.credit - 20 });
        refetch();
      } else {
        haptic.notification('error');
        alert(res.message || "Failed to upload story.");
      }
    } catch (err) {
      console.error(err);
    } finally {
      setUploadLoading(false);
    }
  };

  onCleanup(() => {
    stopStoryTimer();
  });

  return (
    <div class="h-full w-full bg-zinc-50 dark:bg-zinc-950 flex flex-col p-4 relative overflow-hidden">
      {/* Header */}
      <div class="mb-6 shrink-0 flex justify-between items-center">
        <div>
          <h1 class="text-xl font-bold flex items-center gap-2">
            <Clock class="w-5 h-5 text-brand-500" /> Active Stories
          </h1>
          <p class="text-xs text-zinc-400">Watch what matches are doing right now</p>
        </div>

        {/* Add Story Button trigger */}
        <label
          class="flex items-center space-x-1.5 bg-brand-500 hover:bg-brand-600 cursor-pointer text-white px-4 py-2 rounded-full text-xs font-bold shadow-md shadow-brand-500/10 active:scale-95 transition"
          classList={{ 'opacity-50 pointer-events-none': uploadLoading() }}
        >
          <Plus class="w-3.5 h-3.5" />
          <span>{uploadLoading() ? 'Uploading...' : 'Add Story'}</span>
          <input type="file" accept="image/*,video/*" class="hidden" onChange={handleUpload} disabled={uploadLoading()} />
        </label>
      </div>

      {/* Grid of Users with active stories */}
      <div class="flex-1 overflow-y-auto no-scrollbar min-h-0">
        <Show
          when={storyLists.loading}
          fallback={
            <Show
              when={storyLists() && storyLists()!.length > 0}
              fallback={
                <div class="h-full flex flex-col items-center justify-center p-6 text-center max-w-xs mx-auto space-y-3">
                  <div class="w-16 h-16 rounded-full bg-zinc-100 dark:bg-zinc-900 flex items-center justify-center text-zinc-400">
                    <Camera class="w-8 h-8" />
                  </div>
                  <h3 class="font-bold">No Stories Active</h3>
                  <p class="text-xs text-zinc-400">Be the first to upload a story and showcase your personality!</p>
                </div>
              }
            >
              <div class="grid grid-cols-3 gap-4 pb-6">
                <For each={storyLists()}>
                  {group => (
                    <button
                      onClick={() => handleStoryGroupClick(group)}
                      class="flex flex-col items-center space-y-2 focus:outline-none"
                    >
                      <div class="w-20 h-20 rounded-full p-[3px] border-[3px] border-brand-500 bg-white dark:bg-zinc-900 shadow-md">
                        <img
                          src={group.user.avatar || '/placeholder-avatar.jpg'}
                          class="w-full h-full object-cover rounded-full"
                        />
                      </div>
                      <span class="text-xs font-bold truncate max-w-[80px] text-zinc-800 dark:text-zinc-200">
                        {group.user.name}
                      </span>
                    </button>
                  )}
                </For>
              </div>
            </Show>
          }
        >
          {/* Skeletons */}
          <div class="grid grid-cols-3 gap-4">
            <div class="flex flex-col items-center space-y-2 animate-pulse">
              <div class="w-20 h-20 rounded-full bg-zinc-200 dark:bg-zinc-800" />
              <div class="h-3 w-12 bg-zinc-200 dark:bg-zinc-800 rounded-md" />
            </div>
            <div class="flex flex-col items-center space-y-2 animate-pulse">
              <div class="w-20 h-20 rounded-full bg-zinc-200 dark:bg-zinc-800" />
              <div class="h-3 w-12 bg-zinc-200 dark:bg-zinc-800 rounded-md" />
            </div>
          </div>
        </Show>
      </div>

      {/* Full Screen Story Viewer Modal Overlay */}
      <Show when={activeStoryGroup()}>
        {group => {
          const currentStory = () => group().stories[activeStoryIndex()];

          return (
            <div class="absolute inset-0 bg-black z-50 flex flex-col justify-between">
              {/* Top indicators and details */}
              <div class="p-4 bg-gradient-to-b from-black/85 to-transparent flex flex-col z-10 shrink-0">
                {/* Horizontal Progress Bars */}
                <div class="flex space-x-1 mb-4">
                  <For each={group().stories}>
                    {(_, idx) => (
                      <div class="flex-1 h-1 bg-white/20 rounded-full overflow-hidden">
                        <div
                          class="h-full bg-brand-500 transition-all duration-300"
                          classList={{
                            'w-full': idx() < activeStoryIndex(),
                            'w-0': idx() > activeStoryIndex(),
                            'w-full animate-story-progress': idx() === activeStoryIndex()
                          }}
                        />
                      </div>
                    )}
                  </For>
                </div>

                <div class="flex items-center justify-between">
                  <div class="flex items-center space-x-2">
                    <img src={group().user.avatar} class="w-9 h-9 rounded-full object-cover border border-white/20" />
                    <span class="text-white text-sm font-bold">{group().user.name}</span>
                  </div>
                  <button onClick={handleStoryClose} class="text-white bg-white/10 p-2 rounded-full">
                    <X class="w-4 h-4" />
                  </button>
                </div>
              </div>

              {/* Story Content Viewport */}
              <div class="flex-1 min-h-0 relative flex items-center justify-center bg-zinc-950">
                <div class="absolute inset-0 flex">
                  {/* Left tap area (prev) */}
                  <div onClick={handleStoryPrev} class="w-1/3 h-full z-20 cursor-pointer" />
                  {/* Middle and Right tap area (next) */}
                  <div onClick={handleStoryNext} class="w-2/3 h-full z-20 cursor-pointer" />
                </div>

                {/* Display Image or Video */}
                <Show
                  when={currentStory().ctype === 'video'}
                  fallback={
                    <img src={currentStory().media} class="max-w-full max-h-full object-contain pointer-events-none" />
                  }
                >
                  <video
                    src={currentStory().media}
                    autoplay
                    loop
                    playsinline
                    class="max-w-full max-h-full object-contain pointer-events-none"
                  />
                </Show>
              </div>
            </div>
          );
        }}
      </Show>
    </div>
  );
}
