import fs from 'node:fs'
import path from 'node:path'

const indexPath = path.resolve('dist', 'index.html')

if (!fs.existsSync(indexPath)) {
  console.error('[postbuild] dist/index.html not found')
  process.exit(1)
}

let html = fs.readFileSync(indexPath, 'utf8')
html = html.replaceAll('src="/assets/', 'src="/root/assets/')
html = html.replaceAll('href="/assets/', 'href="/root/assets/')

fs.writeFileSync(indexPath, html, 'utf8')
console.log('[postbuild] patched asset paths to /root/assets in dist/index.html')
