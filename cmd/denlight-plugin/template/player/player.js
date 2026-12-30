// The player: Denlight shows this page when someone plays an item, in a
// sandboxed frame. It gets the item and its file through denlight-player.js.
import { connect } from './denlight-player.js'

const denlight = await connect()
document.documentElement.lang = denlight.language
document.getElementById('title').textContent = denlight.item.title

const file = await denlight.file()
document.getElementById('about').textContent = `${file.byteLength} bytes, ${denlight.item.pluginData.size} when scanned`

// Tell Denlight the item was started.
await denlight.progress(0)

document.getElementById('done').onclick = async () => {
  await denlight.progress(0, true) // played to the end
  await denlight.exit()
}
