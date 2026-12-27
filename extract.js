// Fallback for when a playlist link can't go in playlists.txt.
// Open the playlist in the browser, scroll to the end so every song loads,
// paste this in the DevTools console, then save the clipboard as <name>.urls.
copy(
  [...document.querySelectorAll('a[href*="watch?v="]')]
    .map(a => new URL(a.href).searchParams.get('v'))
    .filter((id, i, ids) => id && ids.indexOf(id) === i)
    .map(id => `https://www.youtube.com/watch?v=${id}`)
    .join('\n')
)
