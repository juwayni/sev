import type { Bindings } from '../types';
import { verifyAppToken } from '../auth';
import { touchLastSeen } from '../db';

/**
 * Wire protocol (plain JSON over a native WebSocket — no Socket.IO/Engine.IO
 * framing, since Cloudflare Workers don't support that protocol natively
 * and reimplementing it from scratch isn't worth the complexity):
 *
 * Client -> Server:
 *   { "op": "subscribe",   "channel": "room.42" }
 *   { "op": "unsubscribe", "channel": "room.42" }
 *   { "op": "ping" }
 *
 * Server -> Client:
 *   { "event": "CreateMessageEvent",   "channel": "room.42",     "data": {...} }
 *   { "event": "MessageCensoredEvent", "channel": "room.42",     "data": {...} }
 *   { "event": "ConversationEvent",    "channel": "chats.7",     "data": {...} }
 *   { "event": "PresenceEvent",        "channel": "presence",    "data": {"user_id":7,"online":true,"last_seen":"..."} }
 *   { "event": "pong" }
 *
 * Every connected client is auto-subscribed to "presence" and "chats.{myId}"
 * on connect — the Flutter SocketProvider only needs to additionally
 * subscribe to "room.{otherUserId}" while a chat screen is open (which it
 * already does via SocketService.subscribe()).
 */

type Attachment = {
  userId: number;
  channels: string[];
};

export class ChatHub {
  state: DurableObjectState;
  env: Bindings;

  constructor(state: DurableObjectState, env: Bindings) {
    this.state = state;
    this.env = env;
  }

  async fetch(request: Request): Promise<Response> {
    const url = new URL(request.url);

    // Internal RPC used by REST route handlers to broadcast an event to
    // everyone subscribed to a channel (e.g. after a message is inserted).
    if (url.pathname === '/internal/broadcast' && request.method === 'POST') {
      const body = await request.json<{ channel: string; event: string; data: unknown }>();
      this.broadcast(body.channel, body.event, body.data);
      return new Response('ok');
    }

    if (request.headers.get('Upgrade') !== 'websocket') {
      return new Response('Expected WebSocket upgrade', { status: 426 });
    }

    const token = url.searchParams.get('token') ?? '';
    const userId = await verifyAppToken(token, this.env.JWT_SECRET);
    if (userId == null) {
      return new Response('Unauthorized', { status: 401 });
    }

    const pair = new WebSocketPair();
    const [client, server] = Object.values(pair);

    // Hibernation API: the DO can be evicted from memory between messages
    // and still wake up to handle them — this is what keeps a chat app
    // with many idle connections cheap/free on Cloudflare's free tier.
    this.state.acceptWebSocket(server);

    const attachment: Attachment = { userId, channels: [`chats.${userId}`, 'presence'] };
    server.serializeAttachment(attachment);

    await touchLastSeen(this.env.DB, userId, true);
    this.broadcast('presence', 'PresenceEvent', { user_id: userId, online: true, last_seen: null });

    return new Response(null, { status: 101, webSocket: client });
  }

  async webSocketMessage(ws: WebSocket, message: string | ArrayBuffer) {
    if (typeof message !== 'string') return;

    let parsed: { op?: string; channel?: string };
    try {
      parsed = JSON.parse(message);
    } catch {
      return;
    }

    const attachment = ws.deserializeAttachment() as Attachment | null;
    if (!attachment) return;

    if (parsed.op === 'ping') {
      ws.send(JSON.stringify({ event: 'pong' }));
      return;
    }

    if (parsed.op === 'subscribe' && parsed.channel) {
      if (!attachment.channels.includes(parsed.channel)) {
        attachment.channels.push(parsed.channel);
        ws.serializeAttachment(attachment);
      }
      return;
    }

    if (parsed.op === 'unsubscribe' && parsed.channel) {
      attachment.channels = attachment.channels.filter((c) => c !== parsed.channel);
      ws.serializeAttachment(attachment);
      return;
    }
  }

  async webSocketClose(ws: WebSocket) {
    const attachment = ws.deserializeAttachment() as Attachment | null;
    if (!attachment) return;

    // Only mark the user offline if they have no other open sockets (e.g.
    // multiple devices/tabs) — check remaining hibernating sockets for the
    // same userId before flipping presence off.
    const stillConnected = this.state
      .getWebSockets()
      .some((s) => s !== ws && (s.deserializeAttachment() as Attachment | null)?.userId === attachment.userId);

    if (!stillConnected) {
      await touchLastSeen(this.env.DB, attachment.userId, false);
      this.broadcast('presence', 'PresenceEvent', {
        user_id: attachment.userId,
        online: false,
        last_seen: new Date().toISOString(),
      });
    }
  }

  async webSocketError(ws: WebSocket) {
    await this.webSocketClose(ws);
  }

  /** Sends `event`/`data` to every hibernating socket currently subscribed
   * to `channel`. Called both from within the DO (presence) and via the
   * `/internal/broadcast` RPC route from REST handlers (new messages,
   * conversation updates, etc). */
  broadcast(channel: string, event: string, data: unknown) {
    const payload = JSON.stringify({ event, channel, data });

    for (const ws of this.state.getWebSockets()) {
      const attachment = ws.deserializeAttachment() as Attachment | null;
      if (attachment?.channels.includes(channel)) {
        try {
          ws.send(payload);
        } catch {
          // socket likely already closed; hibernation cleanup handles it
        }
      }
    }
  }
}
