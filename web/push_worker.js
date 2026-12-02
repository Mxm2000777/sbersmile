const appUrl = new URL('./', self.location.href);
const destinations = {
  streak_expiring: '/streak-details',
  xp_earned: '/level-details',
  rank_changed: '/rating',
};

self.addEventListener('install', (event) => {
  event.waitUntil(self.skipWaiting());
});

self.addEventListener('push', (event) => {
  let message;
  try {
    message = event.data?.json();
  } catch {
    // Keep a visible notification even when an older sender uses plain text.
  }
  const route = Object.hasOwn(destinations, message?.type)
    ? destinations[message.type]
    : '/home';
  event.waitUntil(self.registration.showNotification(
    typeof message?.title === 'string' ? message.title : 'СберУлыбка',
    {
      body: typeof message?.body === 'string' ? message.body : 'У вас новое уведомление',
      icon: new URL('icons/Icon-192.png', appUrl).href,
      tag: typeof message?.tag === 'string' ? message.tag : undefined,
      data: { route },
    },
  ));
});

self.addEventListener('notificationclick', (event) => {
  event.notification.close();
  const route = event.notification.data?.route;
  const target = new URL(appUrl);
  target.hash = Object.values(destinations).includes(route) ? route : '/home';
  event.waitUntil((async () => {
    const clients = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    const exact = clients.find((client) => client.url === target.href);
    if (exact) {
      await exact.focus();
      return;
    }
    await self.clients.openWindow(target.href);
  })());
});
