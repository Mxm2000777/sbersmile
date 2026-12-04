async function showAndroidDownload(): Promise<void> {
  const links = document.querySelectorAll<HTMLAnchorElement>('[data-download]');
  const statuses = document.querySelectorAll<HTMLElement>('[data-download-status]');
  if (!links.length) return;

  try {
    const response = await fetch(links[0].href, {
      method: 'HEAD',
      cache: 'no-store',
      signal: AbortSignal.timeout(6000),
    });
    const disposition = response.headers.get('Content-Disposition') ?? '';
    if (response.ok && disposition.toLowerCase().startsWith('attachment')) {
      for (const link of links) link.hidden = false;
      for (const status of statuses) status.hidden = true;
      return;
    }
  } catch {
    // Report unavailable builds and network failures in the same place.
  }

  for (const status of statuses) status.textContent = 'APK пока недоступен. Попробуйте позже.';
}

void showAndroidDownload();
