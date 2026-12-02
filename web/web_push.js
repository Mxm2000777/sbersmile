(() => {
  const supported = window.isSecureContext &&
    'serviceWorker' in navigator && 'PushManager' in window &&
    'Notification' in window;
  const workerUrl = new URL('push_worker.js', document.baseURI);
  const scope = new URL('push/', document.baseURI).href;
  let registration;

  function prepareWorker() {
    registration ??= navigator.serviceWorker.register(workerUrl, { scope })
      .then(async (entry) => {
        if (entry.active?.state === 'activated') return entry;
        const worker = entry.installing ?? entry.waiting ?? entry.active;
        if (!worker) throw new Error('Push worker missing');
        await new Promise((resolve, reject) => {
          const check = () => {
            if (worker.state === 'activated' || worker.state === 'redundant') {
              worker.removeEventListener('statechange', check);
            }
            if (worker.state === 'activated') resolve();
            if (worker.state === 'redundant') reject(new Error('Push worker failed'));
          };
          worker.addEventListener('statechange', check);
          check();
        });
        return entry;
      })
      .catch((error) => {
        registration = undefined;
        throw error;
      });
    return registration;
  }

  if (supported) prepareWorker().catch(() => {});

  window.sberPushSubscribe = async (publicKey) => {
    if (!supported) return null;
    const key = Uint8Array.from(
      atob(publicKey.replace(/-/g, '+').replace(/_/g, '/')),
      (character) => character.charCodeAt(0),
    );
    if (key.length !== 65 || key[0] !== 4) throw new Error('Invalid VAPID key');
    const permission = Notification.permission === 'default'
      ? await Notification.requestPermission()
      : Notification.permission;
    if (permission !== 'granted') return permission === 'denied' ? 'denied' : 'dismissed';
    const entry = await prepareWorker();
    let subscription = await entry.pushManager.getSubscription();
    if (subscription) {
      const currentKey = new Uint8Array(subscription.options.applicationServerKey);
      if (key.length !== currentKey.length ||
          !key.every((byte, index) => byte === currentKey[index])) {
        await subscription.unsubscribe();
        subscription = null;
      }
    }
    subscription ??= await entry.pushManager.subscribe({
      userVisibleOnly: true,
      applicationServerKey: key,
    });
    return JSON.stringify(subscription);
  };

  window.sberPushUnsubscribe = async () => {
    if (!supported) return;
    const entry = await navigator.serviceWorker.getRegistration(scope);
    if (entry?.scope !== scope) return;
    const subscription = await entry.pushManager.getSubscription();
    await subscription?.unsubscribe();
  };
})();
