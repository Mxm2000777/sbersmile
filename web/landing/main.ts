async function showAndroidDownload(): Promise<void> {
  const download = document.querySelector<HTMLAnchorElement>('#download');
  const status = document.getElementById('download-status');
  if (!download || !status) return;

  try {
    const response = await fetch(download.href, { method: 'HEAD', cache: 'no-store' });
    const disposition = response.headers.get('Content-Disposition') ?? '';
    if (response.ok && disposition.toLowerCase().startsWith('attachment')) {
      download.hidden = false;
      status.hidden = true;
    }
  } catch {
    // Keep the release status visible if the server cannot be reached.
  }
}

void showAndroidDownload();
