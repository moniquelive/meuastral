const USER_BIRTHDAY_LOCAL_STORAGE_KEY = 'user-birthday';

function readStoredBirthday() {
  try {
    return window.localStorage.getItem(USER_BIRTHDAY_LOCAL_STORAGE_KEY);
  } catch (error) {
    return null;
  }
}

function storeBirthday(birthday) {
  try {
    window.localStorage.setItem(USER_BIRTHDAY_LOCAL_STORAGE_KEY, birthday);
  } catch (error) {
    // The reading still works when storage is blocked or unavailable.
  }
}

const mount = document.querySelector('[data-elm-mount]');
const root = mount?.querySelector('[data-elm-root]');
const userBirthday = readStoredBirthday();
const readingKey = 'meuastral.reading:' + window.location.pathname;
let savedReading = null;
try {
  const stored = JSON.parse(window.sessionStorage.getItem(readingKey));
  if (stored?.birthday === userBirthday &&
      ['horoscope', 'master', 'biorhythm'].includes(stored.tab) &&
      (stored.sign === null || typeof stored.sign === 'string')) {
    savedReading = stored;
  }
} catch (error) {
  // The reading also works without session storage.
}
const readingUrl = new URL(window.location.href);
const linkedSign = readingUrl.searchParams.get('sign');
const requestedTab = readingUrl.searchParams.get('reading');
const linkedTab = ['horoscope', 'master', 'biorhythm'].includes(requestedTab) ? requestedTab : null;
const locale =
  window.__MEUASTRAL_LOCALE__ ||
  navigator.languages?.[0] ||
  navigator.language ||
  'pt-BR';

if (root && window.Elm?.Main) {
  const app = window.Elm.Main.init({
    node: root,
    flags: {
      isHome: mount.closest('.home-hub') !== null,
      readingLinks: Object.entries(JSON.parse(mount.dataset.readingLinks || '{}')),
      userBirthday,
      locale,
      initialTab: linkedSign ? 'horoscope' : (linkedTab || savedReading?.tab || mount.dataset.elmInitialTab || 'horoscope'),
      initialSign: linkedSign || savedReading?.sign || null
    }
  });

  if (linkedSign || linkedTab) {
    readingUrl.searchParams.delete('sign');
    readingUrl.searchParams.delete('reading');
    window.history.replaceState(window.history.state, '', readingUrl);
  }
  app.ports.storeDoB.subscribe(storeBirthday);
  app.ports.storeReading.subscribe((reading) => {
    try {
      window.sessionStorage.setItem(readingKey, JSON.stringify(reading));
    } catch (error) {
      // Navigation remains usable when session storage is blocked.
    }
  });
  if (mount) {
    mount.dataset.elmState = 'ready';
    mount.setAttribute('aria-busy', 'false');
  }
} else if (mount) {
  mount.dataset.elmState = 'fallback';
  mount.setAttribute('aria-busy', 'false');
}
