// ANT Studio App — DLP worker (dlp.burme.workers.dev)
//
// Download engine + Telegram bot bridge.
//   GET  /health                     public
//   POST /telegram/webhook           Telegram bot (link -> download -> send back)
//   GET  /api/auth/config?key=        Auth page accounts (follow + post owner)
//   GET  /api/auth/verify?post=&key=  follow + post check for the Auth page
//   GET  /api/resolve?url=&key=      link -> media info
//   GET  /api/media?u=&key=          streamed media proxy (Range aware)
//   GET  /api/inbox?key=             jobs the bot resolved (newest first)
//   POST /api/inbox/ack?key=         { ids: [] } mark jobs as pulled by the app
//
// Bindings: API_KEY, TG_TOKEN, TG_SECRET (worker secrets) and INBOX (durable
// object) — the inbox lets the bot hand pulled links back to the app.

const UA =
  'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0 Mobile Safari/537.36';

const MEDIA_HOSTS = [
  'tikwm.com',
  'tiktokcdn.com',
  'tiktokcdn-us.com',
  'tiktokcdn-eu.com',
  'tiktokv.com',
  'tiktok.com',
  'ibytedtos.com',
  'byteoversea.com',
  'googlevideo.com',
  'ytimg.com',
];

const MOBILE_UA =
  'Mozilla/5.0 (Linux; Android 14; Pixel 8) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/126.0.0.0 Mobile Safari/537.36';

// Auth page accounts (overridable per deployment: AUTH_FOLLOW_ACCOUNT / AUTH_POST_ACCOUNT)
const authFollowAccount = (env) => `${env.AUTH_FOLLOW_ACCOUNT || 'amkyaw.dev1'}`.trim().toLowerCase().replace(/^@/, '');
const authPostAccount = (env) => `${env.AUTH_POST_ACCOUNT || 'amkyaw.dev1'}`.trim().toLowerCase().replace(/^@/, '');

const json = (data, status = 200) =>
  new Response(JSON.stringify(data), {
    status,
    headers: {
      'content-type': 'application/json; charset=utf-8',
      'access-control-allow-origin': '*',
    },
  });

const cors = {
  'access-control-allow-origin': '*',
  'access-control-allow-headers': 'Content-Type, Authorization, X-Api-Key',
  'access-control-allow-methods': 'GET, POST, OPTIONS',
};

function authed(request, url, env) {
  const key =
    url.searchParams.get('key') ||
    request.headers.get('x-api-key') ||
    (request.headers.get('authorization') || '').replace(/^Bearer\s+/i, '');
  return env.API_KEY && key === env.API_KEY;
}

function hostAllowed(raw) {
  try {
    const host = new URL(raw).hostname.toLowerCase();
    return MEDIA_HOSTS.some((h) => host === h || host.endsWith(`.${h}`));
  } catch {
    return false;
  }
}

const absolute = (u) => {
  if (!u) return null;
  return u.startsWith('http') ? u : `https://www.tikwm.com${u}`;
};

const TIKTOK_RE = /(?:https?:\/\/)?(?:www\.|m\.|vm\.|vt\.)?tiktok\.com\/[^\s]+/i;
const YOUTUBE_RE =
  /(?:https?:\/\/)?(?:www\.|m\.|music\.)?(?:youtube\.com\/(?:watch\?[^\s]*v=|shorts\/|live\/)|youtu\.be\/)[\w-]{6,}[^\s]*/i;

function extractLink(text) {
  const match = text.match(TIKTOK_RE) || text.match(YOUTUBE_RE);
  if (!match) return null;
  const raw = match[0];
  return raw.startsWith('http') ? raw : `https://${raw}`;
}

async function tikwmTikTok(link) {
  const api = `https://www.tikwm.com/api/?url=${encodeURIComponent(link)}&hd=1`;
  const res = await fetch(api, { headers: { 'user-agent': UA } });
  if (!res.ok) throw new Error(`TikTok service error (${res.status})`);
  const body = await res.json();
  if (body.code !== 0 || !body.data) {
    throw new Error(body.msg || 'TikTok link မှ မရပါ။ link ပြန်စစ်ပါ။');
  }
  const d = body.data;
  const hd = absolute(d.hdplay) || absolute(d.play);
  const sd = absolute(d.play) || hd;
  return {
    platform: 'tiktok',
    source: 'tikwm',
    id: `${d.id || ''}`,
    title: d.title || 'TikTok video',
    author: d.author?.nickname || d.author?.unique_id || '',
    authorId: d.author?.unique_id || '',
    duration: d.duration || 0,
    cover: absolute(d.cover) || '',
    media: [
      hd ? { label: 'HD', url: hd, size: d.hd_size || d.size || 0, mime: 'video/mp4' } : null,
      sd && sd !== hd
        ? { label: 'SD', url: sd, size: d.size || 0, mime: 'video/mp4' }
        : null,
      d.music ? { label: 'Audio', url: absolute(d.music), size: 0, mime: 'audio/mpeg' } : null,
    ].filter(Boolean),
  };
}

/** TikTok's own web page ships the playable URLs in __UNIVERSAL_DATA_FOR_REHYDRATION__. */
function parseTikTokScope(rawJson) {
  let scope;
  try {
    scope = JSON.parse(rawJson).__DEFAULT_SCOPE__ || {};
  } catch {
    return null;
  }
  const detail = scope['webapp.reflow.video.detail'] || scope['webapp.video-detail'] || {};
  const item = detail?.itemInfo?.itemStruct;
  const video = item?.video;
  if (!item || !video) return null;
  const id = `${item.id || ''}`;
  if (!/^\d{6,}$/.test(id)) return null;
  // Prefer the page's own CDN links, then the tikwm mirror as a fallback.
  // Only URLs that come back alive (mediaProbe in resolveTikTok) are kept,
  // so a stale 400/404 from one upstream never reaches the app.
  const candidates = [];
  const addUrl = (u, label) => {
    if (typeof u === 'object' && u) u = u.url;
    if (typeof u !== 'string' || !u.startsWith('http')) return;
    candidates.push({
      label,
      url: u,
      size: 0,
      mime: u.includes('/audio/') ? 'audio/mpeg' : 'video/mp4',
    });
  };
  for (const key of ['downloadAddr', 'playAddr', 'playAddrH264', 'playAddrH265']) {
    addUrl(video[key], key);
  }
  addUrl(`https://www.tikwm.com/video/media/hdplay/${id}.mp4`, 'HD (mirror)');
  addUrl(`https://www.tikwm.com/video/media/play/${id}.mp4`, 'SD (mirror)');
  return {
    platform: 'tiktok',
    source: 'page',
    id,
    title: item.desc || 'TikTok video',
    author: item.author?.nickname || item.author?.uniqueId || '',
    authorId: item.author?.uniqueId || '',
    duration: video.duration || 0,
    cover: video.cover || video.originCover || '',
    media: candidates,
  };
}

async function scrapeTikTok(link) {
  const res = await fetch(link, {
    headers: {
      'user-agent': MOBILE_UA,
      'accept-language': 'en-US,en;q=0.9',
      accept: 'text/html,application/xhtml+xml',
    },
    redirect: 'follow',
  });
  if (!res.ok) return null;
  const html = await res.text();
  const match = html.match(
    /<script id="__UNIVERSAL_DATA_FOR_REHYDRATION__"[^>]*>([\s\S]*?)<\/script>/,
  );
  return match ? parseTikTokScope(match[1]) : null;
}

async function scrapeEmbed(link) {
  const id = (link.match(/\/video\/(\d{6,})/) || link.match(/\/v\/(\d{6,})/) || [])[1];
  if (!id) return null;
  const res = await fetch(`https://www.tiktok.com/embed/v2/${id}`, {
    headers: { 'user-agent': MOBILE_UA, 'accept-language': 'en-US,en;q=0.9' },
  });
  if (!res.ok) return null;
  const html = await res.text();
  const info = html.match(/<script id="__UNIVERSAL_DATA_FOR_REHYDRATION__"[^>]*>([\s\S]*?)<\/script>/);
  if (!info) return null;
  return parseTikTokScope(info[1]);
}

/** Cheap liveness probe: a 1-byte range GET, stopped after the headers.
 *  TikTok signed CDN URLs and tikwm's /video/media/ mirrors can turn 404
 *  minutes after resolution, so resolveLink must not hand them downstream. */
async function mediaProbe(url) {
  try {
    const res = await fetch(url, {
      redirect: 'follow',
      headers: {
        'user-agent': MOBILE_UA,
        referer: 'https://www.tikwm.com/',
        range: 'bytes=0-0',
        accept: '*/*',
      },
    });
    if (res.body) await res.body.cancel();
    return res.ok || res.status === 206;
  } catch {
    return false;
  }
}

/** Drops dead URLs from the list, returning only what actually fetches. */
async function liveMedia(media) {
  const list = media || [];
  for (let i = 0; i < Math.min(list.length, 4); i++) {
    if (await mediaProbe(list[i].url)) return [list[i], ...list.slice(i + 1)];
  }
  return null;
}

async function resolveTikTok(link) {
  let lastError;
  for (const resolver of [tikwmTikTok, scrapeTikTok, scrapeEmbed]) {
    try {
      const info = await resolver(link);
      if (!info || !info.media.length) continue;
      const live = await liveMedia(info.media);
      if (live) return { ...info, media: live };
    } catch (error) {
      lastError = error;
    }
  }
  throw new Error(lastError?.message || 'TikTok link မှ မရပါ။ link ပြန်စစ်ပါ။');
}

// YouTube now rejects the old ANDROID client + API key with HTTP 400. The
// ANDROID_VR client still returns progressive mp4 URLs without a PO token.
const YT_CLIENT = {
  clientName: 'ANDROID_VR',
  clientVersion: '1.60.19',
  deviceMake: 'Oculus',
  deviceModel: 'Quest 3',
  androidSdkVersion: 32,
  osName: 'Android',
  osVersion: '12',
  hl: 'en',
  gl: 'US',
};
const YT_UA =
  'com.google.android.apps.youtube.vr.oculus/1.60.19 (Linux; U; Android 12; en_US; Quest 3; Build/SQ3A.220605.009.A1) gzip';

function youtubeVideoId(link) {
  const match = `${link}`.match(
    /(?:v=|\/shorts\/|\/live\/|\/embed\/|youtu\.be\/)([\w-]{11})/,
  );
  return match ? match[1] : '';
}

/** YouTube player response (InnerTube). Progressive mp4 only: the worker
 *  cannot mux separate video+audio streams, so 360p/720p itags are used. */
async function youtubePlayer(id) {
  const res = await fetch('https://www.youtube.com/youtubei/v1/player', {
    method: 'POST',
    headers: { 'content-type': 'application/json', 'user-agent': YT_UA },
    body: JSON.stringify({
      context: { client: YT_CLIENT },
      videoId: id,
      contentCheckOk: true,
      racyCheckOk: true,
    }),
  });
  if (!res.ok) throw new Error(`YouTube ${res.status}`);
  return res.json();
}

function youtubeMediaFromPlayer(data) {
  const media = [];
  const progressive = (data?.streamingData?.formats || []).filter((f) => f && f.url);
  for (const f of progressive) {
    const mime = f.mimeType || 'video/mp4';
    if (!mime.startsWith('video')) continue;
    media.push({
      label: f.qualityLabel || `${f.height || 360}p`,
      url: f.url,
      size: Number(f.contentLength || 0),
      mime: 'video/mp4',
      height: Number(f.height || 0),
    });
  }
  media.sort((a, b) => b.height - a.height);

  const audio = (data?.streamingData?.adaptiveFormats || [])
    .filter((f) => f && f.url && `${f.mimeType || ''}`.startsWith('audio/'))
    .sort((a, b) => Number(b.bitrate || 0) - Number(a.bitrate || 0))[0];
  if (audio) {
    media.push({
      label: 'Audio',
      url: audio.url,
      size: Number(audio.contentLength || 0),
      mime: 'audio/mp4',
      audio: true,
    });
  }
  return media;
}

/** Piped (env.YT_API or public mirrors) as a fallback when InnerTube refuses
 *  datacenter IPs. Piped proxies the streams, so the URLs stay fetchable. */
const PIPED_BASES = [
  'https://pipedapi.kavin.rocks',
  'https://pipedapi.adminforge.de',
  'https://pipedapi.reallyaweso.me',
];

async function pipedMedia(id, customBase) {
  const bases = [customBase, ...PIPED_BASES].filter(Boolean);
  for (const base of bases) {
    try {
      const res = await fetch(`${base}/streams/${id}`, {
        headers: { 'user-agent': UA },
      });
      if (!res.ok) continue;
      const body = await res.json();
      const media = [];
      for (const v of body.videoStreams || []) {
        if (!v?.url || v.videoOnly) continue;
        media.push({
          label: v.quality || 'video',
          url: v.url,
          size: Number(v.contentLength || 0),
          mime: v.mimeType || 'video/mp4',
          height: Number(`${v.quality || ''}`.replace(/\D/g, '')) || 0,
        });
      }
      media.sort((a, b) => b.height - a.height);
      const audio = (body.audioStreams || [])
        .filter((a) => a?.url)
        .sort((a, b) => Number(b.bitrate || 0) - Number(a.bitrate || 0))[0];
      if (audio) {
        media.push({
          label: 'Audio',
          url: audio.url,
          size: Number(audio.contentLength || 0),
          mime: audio.mimeType || 'audio/mp4',
          audio: true,
        });
      }
      if (media.length) return media;
    } catch {
      /* try the next mirror */
    }
  }
  return [];
}

async function resolveYouTube(link, env) {
  let title = 'YouTube video';
  let author = '';
  let duration = 0;
  let cover = '';
  const id = youtubeVideoId(link);
  let media = [];

  try {
    const res = await fetch(
      `https://www.youtube.com/oembed?url=${encodeURIComponent(link)}&format=json`,
      { headers: { 'user-agent': UA } },
    );
    if (res.ok) {
      const meta = await res.json();
      title = meta.title || title;
      author = meta.author_name || '';
      cover = meta.thumbnail_url || cover;
    }
  } catch {
    /* metadata only */
  }

  if (id) {
    try {
      const player = await youtubePlayer(id);
      const details = player?.videoDetails;
      if (details) {
        title = details.title || title;
        author = details.author || author;
        duration = Number(details.lengthSeconds || 0);
        const thumbs = details.thumbnail?.thumbnails || [];
        if (!cover && thumbs.length) cover = thumbs[thumbs.length - 1].url || '';
      }
      media = (await liveMedia(youtubeMediaFromPlayer(player))) || [];
    } catch {
      media = [];
    }
    if (!media.length) {
      try {
        media = (await liveMedia(await pipedMedia(id, env?.YT_API))) || [];
      } catch {
        media = [];
      }
    }
  }

  return {
    platform: 'youtube',
    id,
    title,
    author,
    duration,
    cover,
    media,
  };
}

async function resolveLink(link, env) {
  if (TIKTOK_RE.test(link)) return resolveTikTok(link);
  if (YOUTUBE_RE.test(link)) return resolveYouTube(link, env);
  throw new Error('TikTok / YouTube link ကိုသာ ပို့ပါ။');
}

// ---------------------------------------------------------------- inbox (KV)

/** Global inbox so the bot (handled in one colo) and the app (any colo) agree. */
export class Inbox {
  constructor(state) {
    this.state = state;
  }

  async fetch(request) {
    const url = new URL(request.url);
    const stored = (await this.state.storage.get('list')) || [];
    if (url.pathname === '/list') return json({ list: stored });

    if (url.pathname === '/add') {
      const job = await request.json();
      const next = [job, ...stored.filter((j) => j.id !== job.id)].slice(0, 30);
      await this.state.storage.put('list', next);
      return json({ ok: true, count: next.length });
    }

    if (url.pathname === '/ack') {
      const ids = (await request.json()) || [];
      const next = stored.filter((j) => !ids.includes(j.id));
      await this.state.storage.put('list', next);
      return json({ ok: true, count: next.length });
    }

    return json({ error: 'not found' }, 404);
  }
}

function inboxStub(env) {
  return env.INBOX.get(env.INBOX.idFromName('default'));
}

async function readInbox(env) {
  const res = await inboxStub(env).fetch('https://inbox.internal/list');
  const body = await res.json().catch(() => ({ list: [] }));
  return Array.isArray(body.list) ? body.list : [];
}

async function addInbox(env, job) {
  await inboxStub(env).fetch('https://inbox.internal/add', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(job),
  });
}

// ------------------------------------------------------------ Telegram bot

const tg = (token, method, payload) =>
  fetch(`https://api.telegram.org/bot${token}/${method}`, {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(payload),
  }).then((r) => r.json().catch(() => ({ ok: false })));

async function tgSendFile(token, method, chatId, media, caption) {
  const form = new FormData();
  form.append('chat_id', `${chatId}`);
  form.append('caption', caption);
  if (method === 'sendVideo') form.append('supports_streaming', 'true');
  const field = method === 'sendVideo' ? 'video' : 'document';
  const name = media.mime.includes('audio') ? 'ant-audio.mp3' : 'ant-video.mp4';
  form.append(field, new Blob([media.bytes], { type: media.mime }), name);
  const res = await fetch(`https://api.telegram.org/bot${token}/${method}`, {
    method: 'POST',
    body: form,
  });
  return res.json().catch(() => ({ ok: false }));
}

const START_TEXT = [
  '🐜 ANT Studio App Download Bot',
  '',
  'TikTok သို့မဟုတ် YouTube link တစ်ခု ပို့ပါ။',
  '• TikTok — video ကို ဒီ chat ထဲ ပြန်ပို့ပေးမယ်၊ ANT Studio App ကလည်း ဖွင့်ထားရင် အလိုအလျောက် ဆွဲသွင်းပေးမယ်။',
  '• YouTube — app ထဲက Bot panel က yt-dlp နဲ့ ဆွဲသွင်းပေးမယ်။',
  '',
  'App: ANT Studio App',
].join('\n');

async function telegramWebhook(request, env) {
  if (env.TG_SECRET) {
    const got = request.headers.get('x-telegram-bot-api-secret-token');
    if (got !== env.TG_SECRET) return new Response('forbidden', { status: 403 });
  }
  let update;
  try {
    update = await request.json();
  } catch {
    return json({ ok: true });
  }
  const message = update.message || update.channel_post || update.edited_message;
  const chatId = message?.chat?.id;
  const text = (message?.text || message?.caption || '').trim();
  if (!chatId || !text) return json({ ok: true });

  const token = env.TG_TOKEN;
  if (text === '/start' || text === '/help') {
    await tg(token, 'sendMessage', { chat_id: chatId, text: START_TEXT });
    return json({ ok: true });
  }

  const link = extractLink(text);
  if (!link) {
    await tg(token, 'sendMessage', {
      chat_id: chatId,
      text: 'TikTok / YouTube link တစ်ခု ပို့ပါ။',
    });
    return json({ ok: true });
  }

  try {
    const info = await resolveLink(link, env);
    const origin = new URL(request.url).origin;
    const downloadUrl = `${origin}/api/download?url=${encodeURIComponent(link)}&key=${env.API_KEY}`;
    const hasMedia = info.media.length > 0;

    await addInbox(env, {
      id: `${info.platform}-${info.id || Date.now()}`,
      platform: info.platform,
      url: link,
      title: info.title,
      author: info.author,
      cover: info.cover,
      mediaUrl: hasMedia ? downloadUrl : '',
      mime: info.media[0]?.mime || '',
      size: info.media[0]?.size || 0,
      createdAt: Date.now(),
    });

    if (hasMedia) {
      const caption = `🐜 ${info.title}`.slice(0, 900);
      let sent = { ok: false };
      try {
        const media = await fetchMediaBytes(info);
        if (media && media.size <= 45 * 1024 * 1024) {
          sent = await tgSendFile(token, 'sendVideo', chatId, media, caption);
          if (!sent.ok) {
            sent = await tgSendFile(token, 'sendDocument', chatId, media, caption);
          }
        }
      } catch {
        // fall back to a link the chat can open
      }
      if (!sent.ok) {
        const viaUrl = await tg(token, 'sendVideo', {
          chat_id: chatId,
          video: downloadUrl,
          caption,
          supports_streaming: true,
        });
        if (!viaUrl.ok) {
          await tg(token, 'sendMessage', {
            chat_id: chatId,
            text: `⬇️ ${info.title}\n${downloadUrl}`,
          });
        }
      }
    } else {
      await tg(token, 'sendMessage', {
        chat_id: chatId,
        text: `🎬 ${info.title}\n\nANT Studio App ထဲက Downloader → Telegram Bot မှာ "Bot ကလာတာစစ်ပါ" ကိုနှိပ်ပြီး ဆွဲသွင်းပါ။`,
      });
    }
  } catch (error) {
    await tg(token, 'sendMessage', {
      chat_id: chatId,
      text: `❌ ${error.message || 'Download မဖြစ်ပါ'}`,
    });
  }
  return json({ ok: true });
}

// ---------------------------------------------------------------- handlers

async function fetchMediaBytes(info) {
  let lastError;
  for (const item of info.media) {
    // tikwm mirrors can throttle a plain GET with 400/404 while streaming a
    // Range GET fine, so retry a few times and fall back to a full range.
    for (let attempt = 0; attempt < 3; attempt++) {
      try {
        const opts = {
          headers: {
            'user-agent': MOBILE_UA,
            referer: 'https://www.tikwm.com/',
            accept: '*/*',
          },
        };
        let res = await fetch(item.url, opts);
        if (!res.ok && item.url.includes('tikwm.com/video/media/')) {
          opts.headers.range = 'bytes=0-';
          res = await fetch(item.url, opts);
        }
        if (res.ok) {
          const buf = await res.arrayBuffer();
          return {
            bytes: buf,
            mime: res.headers.get('content-type') || item.mime || 'video/mp4',
            size: buf.byteLength,
          };
        }
        lastError = new Error(`upstream ${res.status}`);
      } catch (error) {
        lastError = error;
      }
      if (attempt < 2) {
        await new Promise((resolve) => setTimeout(resolve, 400 * (attempt + 1)));
      }
    }
  }
  if (lastError) throw lastError;
  return null;
}

/** Puts the requested quality (or the audio-only stream) first. */
function preferMedia(media, quality, audioOnly) {
  const list = [...media];
  if (audioOnly) {
    const audio = list.find(
      (m) => m.audio || `${m.mime || ''}`.startsWith('audio/'),
    );
    if (audio) return [audio];
  }
  const height = Number(`${quality || ''}`.replace(/\D/g, ''));
  if (height > 0) {
    list.sort(
      (a, b) =>
        Math.abs((a.height || 0) - height) - Math.abs((b.height || 0) - height),
    );
  }
  return list;
}

async function handleDownload(url, env) {
  const link = (url.searchParams.get('url') || '').trim();
  if (!link) return json({ ok: false, error: 'url required' }, 400);
  let info;
  try {
    info = await resolveLink(link, env);
  } catch (error) {
    return json({ ok: false, error: error.message }, 502);
  }
  if (!info.media.length) {
    return json(
      {
        ok: false,
        needsApp: true,
        platform: info.platform,
        title: info.title,
        error: 'ဒီ link က ဗီဒီယိုကို မဖွင့်နိုင်ပါ — ထပ်ကြိုးစားပါ သို့မဟုတ် link အသစ်နဲ့ စမ်းပါ။',
      },
      422,
    );
  }
  const quality = url.searchParams.get('q') || '';
  const audioOnly = url.searchParams.get('audio') === '1';
  info = { ...info, media: preferMedia(info.media, quality, audioOnly) };
  let media;
  try {
    media = await fetchMediaBytes(info);
  } catch (error) {
    return json({ ok: false, error: `download failed: ${error.message}` }, 502);
  }
  if (!media) return json({ ok: false, error: 'no media' }, 502);
  const name = `ant-${info.platform}-${info.id || Date.now()}.${
    media.mime.includes('audio') ? 'mp3' : 'mp4'
  }`;
  const headers = new Headers(cors);
  headers.set('content-type', media.mime);
  headers.set('content-length', `${media.size}`);
  headers.set('content-disposition', `attachment; filename="${name}"`);
  headers.set('x-ant-title', encodeURIComponent(info.title || 'video'));
  return new Response(media.bytes, { status: 200, headers });
}

const postIdFrom = (input) => {
  const raw = (input || '').trim();
  if (/^\d{6,}$/.test(raw)) return raw;
  const match = raw.match(/\/(?:video|photo)\/(\d{6,})/) || raw.match(/[?&]item_id=(\d{6,})/);
  return match ? match[1] : null;
};

/** Share links (vt.tiktok.com/…, vm.tiktok.com/…) redirect to /@user/video/<id>. */
async function expandShortLink(input) {
  const raw = (input || '').trim();
  if (!/tiktok\.com/i.test(raw)) return raw;
  const target = /^https?:\/\//i.test(raw) ? raw : `https://${raw}`;
  try {
    const res = await fetch(target, { redirect: 'manual', headers: { 'user-agent': MOBILE_UA } });
    return res.headers.get('location') || res.url || target;
  } catch {
    return target;
  }
}

async function signToken(secret, payload) {
  const enc = new TextEncoder();
  const body = btoa(payload).replace(/=+$/, '').replace(/\+/g, '-').replace(/\//g, '_');
  const key = await crypto.subtle.importKey(
    'raw',
    enc.encode(secret || 'dlp'),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign'],
  );
  const sig = await crypto.subtle.sign('HMAC', key, enc.encode(body));
  const hex = [...new Uint8Array(sig)].map((b) => b.toString(16).padStart(2, '0')).join('');
  return `${body}.${hex.slice(0, 32)}`;
}

/** Accounts + allowlist the Auth page should show (no app update needed). */
function handleAuthConfig(env) {
  const allowed = `${env.AUTH_POST_IDS || ''}`
    .split(',')
    .map((v) => v.trim())
    .filter(Boolean);
  return json({
    ok: true,
    followAccount: authFollowAccount(env),
    postAccount: authPostAccount(env),
    postIds: allowed,
  });
}

/** Follow account must exist; the post must belong to the post account (and to
 * the configured post id allowlist when AUTH_POST_IDS is set). */
async function handleAuthVerify(url, env) {
  const input = url.searchParams.get('post') || '';
  let postId = postIdFrom(input);
  if (!postId) postId = postIdFrom(await expandShortLink(input));
  if (!postId) {
    return json({ ok: false, error: 'Post link မှ Post ID ကို မဖတ်နိုင်ပါ။' }, 400);
  }

  const allowed = `${env.AUTH_POST_IDS || ''}`
    .split(',')
    .map((v) => v.trim())
    .filter(Boolean);
  if (allowed.length && !allowed.includes(postId)) {
    return json({ ok: false, error: 'ဒီ Post ID က စာရင်းထဲမှာ မရှိပါ။' }, 403);
  }

  const postAccount = authPostAccount(env);
  const followAccount = authFollowAccount(env);
  const postUrl = `https://www.tiktok.com/@${postAccount}/video/${postId}`;
  let info = null;
  try {
    info = (await scrapeTikTok(postUrl)) || (await scrapeEmbed(postUrl));
  } catch {
    info = null;
  }

  let authorId = (info?.authorId || '').toLowerCase();
  let title = info?.title || '';
  let cover = info?.cover || '';
  if (!authorId) {
    try {
      const meta = await fetch(
        `https://www.tiktok.com/oembed?url=${encodeURIComponent(postUrl)}`,
        { headers: { 'user-agent': UA } },
      );
      if (meta.ok) {
        const body = await meta.json();
        title = body.title || title;
        const handle = `${body.author_url || ''}`.split('@').pop() || '';
        authorId = handle.toLowerCase();
      }
    } catch {
      // fall through to the failure below
    }
  }
  if (!authorId) {
    return json({ ok: false, error: 'Post ကို မစစ်နိုင်ပါ။ နောက်မှ ပြန်စမ်းပါ။' }, 502);
  }
  if (authorId !== postAccount) {
    return json(
      { ok: false, error: `ဒီ post က @${postAccount} ရဲ့ post မဟုတ်ပါ (@${authorId})။` },
      403,
    );
  }

  let followOk = true;
  try {
    const res = await fetch(
      `https://www.tiktok.com/oembed?url=${encodeURIComponent(
        `https://www.tiktok.com/@${followAccount}`,
      )}`,
      { headers: { 'user-agent': UA } },
    );
    followOk = res.ok;
  } catch {
    followOk = false;
  }

  const now = Date.now();
  const token = await signToken(env.API_KEY, `${postId}:${now}`);
  return json({
    ok: true,
    verified: true,
    postId,
    author: `@${authorId}`,
    title,
    cover,
    followAccount: followAccount,
    followExists: followOk,
    issuedAt: now,
    token,
  });
}

async function handleResolve(url, env) {
  const link = (url.searchParams.get('url') || '').trim();
  if (!link) return json({ ok: false, error: 'url required' }, 400);
  try {
    const info = await resolveLink(link, env);
    const origin = url.origin;
    return json({
      ok: true,
      ...info,
      media: info.media.map((m) => ({
        ...m,
        proxy: `${origin}/api/download?url=${encodeURIComponent(link)}&key=${
          url.searchParams.get('key') || ''
        }`,
      })),
    });
  } catch (error) {
    return json({ ok: false, error: error.message }, 502);
  }
}

async function handleMedia(url) {
  const target = url.searchParams.get('u') || '';
  if (!target || !hostAllowed(target)) {
    return json({ ok: false, error: 'host not allowed' }, 400);
  }
  const range = url.searchParams.get('range');
  const headers = { 'user-agent': UA, referer: 'https://www.tikwm.com/' };
  if (range) headers.range = range;
  const upstream = await fetch(target, { headers, redirect: 'follow' });
  if (!upstream.ok && upstream.status !== 206) {
    return json({ ok: false, error: `upstream ${upstream.status}` }, 502);
  }
  const out = new Headers(cors);
  out.set('content-type', upstream.headers.get('content-type') || 'application/octet-stream');
  for (const h of ['content-length', 'content-range', 'accept-ranges']) {
    const v = upstream.headers.get(h);
    if (v) out.set(h, v);
  }
  out.set('cache-control', 'public, max-age=3600');
  return new Response(upstream.body, { status: upstream.status, headers: out });
}

async function handleInbox(env) {
  const list = await readInbox(env);
  list.sort((a, b) => (b.createdAt || 0) - (a.createdAt || 0));
  return json({ ok: true, jobs: list });
}

async function handleInboxAck(request, env) {
  let ids = [];
  try {
    const body = await request.json();
    ids = Array.isArray(body.ids) ? body.ids : [];
  } catch {
    return json({ ok: false, error: 'ids required' }, 400);
  }
  await inboxStub(env).fetch('https://inbox.internal/ack', {
    method: 'POST',
    headers: { 'content-type': 'application/json' },
    body: JSON.stringify(ids),
  });
  return json({ ok: true });
}

export default {
  async fetch(request, env) {
    const url = new URL(request.url);
    if (request.method === 'OPTIONS') return new Response(null, { headers: cors });

    if (url.pathname === '/health') {
      return json({ ok: true, service: 'dlp', version: '1.0.0' });
    }
    if (url.pathname === '/telegram/webhook' && request.method === 'POST') {
      return telegramWebhook(request, env);
    }
    if (!authed(request, url, env)) {
      return json({ ok: false, error: 'unauthorized' }, 401);
    }
    if (url.pathname === '/api/auth/config') return handleAuthConfig(env);
    if (url.pathname === '/api/auth/verify') return handleAuthVerify(url, env);
    if (url.pathname === '/api/resolve') return handleResolve(url, env);
    if (url.pathname === '/api/media') return handleMedia(url);
    if (url.pathname === '/api/download') return handleDownload(url, env);
    if (url.pathname === '/api/inbox') return handleInbox(env);
    if (url.pathname === '/api/inbox/ack') return handleInboxAck(request, env);
    return json({ ok: false, error: 'not found' }, 404);
  },
};
