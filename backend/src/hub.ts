import type { Bindings } from './types';

/** Always the same DO instance — one global hub is plenty for a small-to-
 * medium user base and keeps the architecture simple. If you outgrow a
 * single instance, shard by conversation id instead. */
function getHubStub(env: Bindings) {
  const id = env.CHAT_HUB.idFromName('global');
  return env.CHAT_HUB.get(id);
}

export async function broadcastToChannel(env: Bindings, channel: string, event: string, data: unknown) {
  const stub = getHubStub(env);
  await stub.fetch('https://internal/internal/broadcast', {
    method: 'POST',
    body: JSON.stringify({ channel, event, data }),
    headers: { 'Content-Type': 'application/json' },
  });
}

export { getHubStub };
