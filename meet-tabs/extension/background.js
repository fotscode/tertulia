// Tells the local `meet` recorder which tabs are on a meeting page, via native messaging (no network).
// host_permissions limit what this sees: other tabs come back without url or title.
// Sends only app, title, audible and the names visible in the call, never the URL (meeting links carry passwords).
const MEETING = [
  { app: 'Zoom', re: /^https:\/\/([a-z0-9-]+\.)?zoom\.us\/wc\/(join\/)?\d+/ },
  { app: 'Meet', re: /^https:\/\/meet\.google\.com\/[a-z]{3}-[a-z]{4}-[a-z]{3}/ },
  { app: 'Teams', re: /^https:\/\/teams\.(microsoft\.com|live\.com|cloud\.microsoft)\// },
];

let port = null;

function send(msg) {
  if (!port) {
    port = chrome.runtime.connectNative('dev.meet.tabs');
    port.onDisconnect.addListener(() => { port = null; });
  }
  port.postMessage(msg);
}

// Runs inside the meeting page: names shown on video tiles and in the people panel (beta: the apps change their
// markup often, so this tries several selectors and keeps whatever looks like a name).
function participantsInPage() {
  const SEL = [
    '[data-participant-id]', '[data-self-name]',                                  // Meet tiles
    '[data-cid="calling-participant-stream"]', '[data-tid*="participant" i]',     // Teams tiles
    '[data-cid*="roster" i]', '[data-tid*="roster" i]',                           // Teams people panel
    '.participants-item__display-name', '.video-avatar__avatar-footer',           // Zoom web
  ];
  const UI = /\b(mute|unmute|silenci\w*|micr[oó]fono|camera|c[aá]mara|video|share|compartir|more|pin|fijar|raise|hand|mano|options|opciones|presenting|presentando|participants|participantes|meeting|reuni[oó]n)\b/i;
  const clean = (s) => (s || '').split(/[,\n]/)[0].replace(/\((guest|invitado|externo|external|organizer|organizador|you|t[uú])\)/gi, '').trim();
  const names = new Set();
  const self = document.querySelector('[data-self-name]')?.getAttribute('data-self-name') || '';
  for (const el of document.querySelectorAll(SEL.join(','))) {
    for (const raw of [el.getAttribute('data-self-name'), el.getAttribute('aria-label'), el.innerText?.split('\n').find((l) => l.trim())]) {
      const s = clean(raw);
      if (s.length >= 2 && s.length <= 50 && /\p{L}/u.test(s) && !UI.test(s) && !/\d/.test(s)) { names.add(s); break; }
    }
  }
  return { self, names: [...names].slice(0, 40) };
}

async function participants(tabId) {
  try {
    const [r] = await chrome.scripting.executeScript({ target: { tabId }, func: participantsInPage });
    return r?.result || { self: '', names: [] };
  } catch { return { self: '', names: [] }; }
}

async function report() {
  const calls = [];
  for (const t of await chrome.tabs.query({})) {
    const m = t.url && MEETING.find((x) => x.re.test(t.url));
    if (m) calls.push({ app: m.app, title: t.title || '', audible: !!t.audible, ...(await participants(t.id)) });
  }
  try { send({ calls }); } catch { port = null; }
}

chrome.tabs.onUpdated.addListener(report);
chrome.tabs.onRemoved.addListener(report);
chrome.alarms.create('report', { periodInMinutes: 0.5 });
chrome.alarms.onAlarm.addListener(report);
chrome.runtime.onStartup.addListener(report);
chrome.runtime.onInstalled.addListener(report);
report();
