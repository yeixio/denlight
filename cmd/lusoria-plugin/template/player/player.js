// The player: Lusoria shows this page when someone plays an item, in a
// sandboxed frame. It gets the item and its file through lusoria-player.js.
import { connect } from './lusoria-player.js'

const lusoria = await connect()
document.documentElement.lang = lusoria.language
document.getElementById('title').textContent = lusoria.item.title

const file = await lusoria.file()
document.getElementById('about').textContent = `${file.byteLength} bytes, ${lusoria.item.pluginData.size} when scanned`

// Tell Lusoria the item was started.
await lusoria.progress(0)

document.getElementById('done').onclick = async () => {
  await lusoria.progress(0, true) // played to the end
  await lusoria.exit()
}
